import 'dart:convert';

import '../utils/time_formatter.dart';
import 'model_parsers.dart';

/// Maximum number of photos allowed in a single weekly Rollcall.
const int kRollcallMaxPhotos = 10;

/// Weekly photo Rollcall (up to [kRollcallMaxPhotos] photos) persisted in SQLite (`rollcalls`).
class RollcallModel {
  final String id;
  final String weekKey; // Monday YYYY-MM-DD (unique per week, stored in `date_key`)
  final List<String> photoPaths; // 1..10 ordered photo paths
  final Map<String, DateTime> photoDates;
  final String prompt;
  final String? caption;
  final String? moodId;
  final String? locationName;
  final DateTime capturedAt;
  final String? linkedEntryId;
  final DateTime createdAt;

  const RollcallModel({
    required this.id,
    required this.weekKey,
    required this.photoPaths,
    this.photoDates = const {},
    required this.prompt,
    this.caption,
    this.moodId,
    this.locationName,
    required this.capturedAt,
    this.linkedEntryId,
    required this.createdAt,
  });

  String get coverPhotoPath => photoPaths.isNotEmpty ? photoPaths.first : '';
  int get photoCount => photoPaths.length;
  bool get hasPhotos => photoPaths.isNotEmpty;

  DateTime get weekStart =>
      DateTime.tryParse(weekKey) ?? startOfWeek(capturedAt);
  DateTime get weekEnd => weekStart.add(const Duration(days: 6));

  String get weekRangeLabel => formatWeekRange(weekStart, includeYear: true);
  String get shortWeekRangeLabel =>
      formatWeekRange(weekStart, includeYear: false);

  bool containsDate(DateTime date) => formatWeekKey(date) == weekKey;

  factory RollcallModel.fromMap(Map<String, dynamic> map) {
    final parsedMulti = parseJsonStringList(map['photo_paths'] as String?);
    final legacySingle = map['photo_path'] as String?;
    final legacySelfie = map['selfie_path'] as String?;

    final photos = <String>[];
    void addPath(String? path) {
      if (path == null) return;
      final trimmed = path.trim();
      if (trimmed.isEmpty || photos.contains(trimmed)) return;
      if (photos.length < kRollcallMaxPhotos) photos.add(trimmed);
    }

    if (parsedMulti.isNotEmpty) {
      for (final path in parsedMulti) {
        addPath(path);
      }
    } else {
      addPath(legacySingle);
      addPath(legacySelfie);
    }

    // Keep dates positional so backup path remapping preserves the pairing.
    final dates = parseJsonStringList(map['photo_dates'] as String?);
    final rawDateKey = map['date_key'] as String;
    final parsedDate = DateTime.tryParse(rawDateKey);
    final normalizedWeekKey =
        parsedDate != null ? formatWeekKey(parsedDate) : rawDateKey;

    return RollcallModel(
      id: map['id'] as String,
      weekKey: normalizedWeekKey,
      photoPaths: photos,
      photoDates: {
        for (var i = 0; i < photos.length && i < dates.length; i++)
          photos[i]: ?DateTime.tryParse(dates[i]),
      },
      prompt: map['prompt'] as String? ?? 'highlights from this week',
      caption: map['caption'] as String?,
      moodId: map['mood_id'] as String?,
      locationName: map['location_name'] as String?,
      capturedAt: DateTime.fromMillisecondsSinceEpoch(
        map['captured_at'] as int? ?? 0,
      ),
      linkedEntryId: map['linked_entry_id'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        map['created_at'] as int? ?? 0,
      ),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'date_key': weekKey,
    'photo_path': coverPhotoPath,
    'photo_paths': jsonEncode(photoPaths.take(kRollcallMaxPhotos).toList()),
    'photo_dates': jsonEncode([
      for (final path in photoPaths.take(kRollcallMaxPhotos))
        photoDates[path]?.toUtc().toIso8601String() ?? 'unknown',
    ]),
    'selfie_path': null,
    'prompt': prompt,
    'caption': caption,
    'mood_id': moodId,
    'location_name': locationName,
    'scheduled_at': null,
    'captured_at': capturedAt.millisecondsSinceEpoch,
    'linked_entry_id': linkedEntryId,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  RollcallModel copyWith({
    String? weekKey,
    List<String>? photoPaths,
    String? prompt,
    String? caption,
    bool clearCaption = false,
    String? moodId,
    bool clearMoodId = false,
    String? locationName,
    bool clearLocationName = false,
    DateTime? capturedAt,
    String? linkedEntryId,
    bool clearLinkedEntryId = false,
  }) => RollcallModel(
    id: id,
    weekKey: weekKey ?? this.weekKey,
    photoPaths: photoPaths ?? this.photoPaths,
    photoDates: photoDates,
    prompt: prompt ?? this.prompt,
    caption: clearCaption ? null : (caption ?? this.caption),
    moodId: clearMoodId ? null : (moodId ?? this.moodId),
    locationName: clearLocationName
        ? null
        : (locationName ?? this.locationName),
    capturedAt: capturedAt ?? this.capturedAt,
    linkedEntryId: clearLinkedEntryId
        ? null
        : (linkedEntryId ?? this.linkedEntryId),
    createdAt: createdAt,
  );
}

