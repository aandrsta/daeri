import 'dart:convert';

import '../utils/time_formatter.dart';

export 'badge_models.dart';
export 'codex_models.dart';
export 'expense_models.dart';
export 'plant_models.dart';
export 'rpg_models.dart';

List<String> _parseImagePaths(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  if (raw.startsWith('[')) {
    try {
      return List<String>.from(jsonDecode(raw));
    } catch (_) {
      return const [];
    }
  }
  return [raw];
}

/// Structured place attachment shared by Daets, Replies, and Compose drafts.
class LocationAttachment {
  final String name;
  final String? address;
  final double? lat;
  final double? lng;

  const LocationAttachment({
    required this.name,
    this.address,
    this.lat,
    this.lng,
  });

  bool get hasCoordinates => lat != null && lng != null;

  String get shortLabel {
    final cleanName = name.trim();
    final cleanAddr = address?.trim() ?? '';
    if (cleanAddr.isEmpty) return cleanName;
    if (cleanAddr.toLowerCase().startsWith(cleanName.toLowerCase())) {
      return cleanName;
    }
    final firstPart = cleanAddr.split(',').first.trim();
    if (firstPart.isEmpty ||
        firstPart.toLowerCase() == cleanName.toLowerCase()) {
      return cleanName;
    }
    return '$cleanName · $firstPart';
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'address': address,
    'lat': lat,
    'lng': lng,
  };

  factory LocationAttachment.fromJson(Map<String, dynamic> json) =>
      LocationAttachment(
        name: (json['name'] ?? '').toString().trim(),
        address: (json['address'] as String?)?.trim().isEmpty == true
            ? null
            : json['address'] as String?,
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
      );

  String toJsonString() => jsonEncode(toJson());

  static LocationAttachment? tryFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final loc = LocationAttachment.fromJson(decoded);
        return loc.name.isEmpty ? null : loc;
      }
    } catch (_) {}
    return null;
  }

  static LocationAttachment? fromFields({
    String? name,
    String? address,
    double? lat,
    double? lng,
  }) {
    final clean = name?.trim() ?? '';
    if (clean.isEmpty) return null;
    return LocationAttachment(
      name: clean,
      address: address?.trim().isEmpty == true ? null : address?.trim(),
      lat: lat,
      lng: lng,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationAttachment &&
          name == other.name &&
          address == other.address &&
          lat == other.lat &&
          lng == other.lng;

  @override
  int get hashCode => Object.hash(name, address, lat, lng);
}

enum ScrapbookPaperTheme {
  cream('cream', 'cream paper'),
  blushGrid('blush_grid', 'blush grid'),
  lavenderDot('lavender_dot', 'lavender dot'),
  sageLined('sage_lined', 'sage lined');

  const ScrapbookPaperTheme(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static ScrapbookPaperTheme fromKey(String? raw) {
    for (final t in ScrapbookPaperTheme.values) {
      if (t.storageKey == raw) return t;
    }
    return ScrapbookPaperTheme.cream;
  }
}

class EntryReply {
  final String id;
  final String entryId;
  final String body;
  final List<String> imagePaths;
  final List<String> videoPaths;
  final String? voiceNotePath;
  final int? voiceNoteDurationMs;
  final String? songTitle;
  final String? songArtist;
  final String? songArtworkUrl;
  final String? songPreviewUrl;
  final int songStartMs;
  final int? songEndMs;
  final String? locationName;
  final String? locationAddress;
  final double? locationLat;
  final double? locationLng;
  final String? weatherId;
  final DateTime createdAt;

  LocationAttachment? get location => LocationAttachment.fromFields(
    name: locationName,
    address: locationAddress,
    lat: locationLat,
    lng: locationLng,
  );

  const EntryReply({
    required this.id,
    required this.entryId,
    required this.body,
    this.imagePaths = const [],
    this.videoPaths = const [],
    this.voiceNotePath,
    this.voiceNoteDurationMs,
    this.songTitle,
    this.songArtist,
    this.songArtworkUrl,
    this.songPreviewUrl,
    this.songStartMs = 0,
    this.songEndMs,
    this.locationName,
    this.locationAddress,
    this.locationLat,
    this.locationLng,
    this.weatherId,
    required this.createdAt,
  });

  factory EntryReply.fromMap(Map<String, dynamic> map) => EntryReply(
    id: map['id'] as String,
    entryId: map['entry_id'] as String,
    body: map['body'] as String,
    imagePaths: _parseImagePaths(map['image_path'] as String?),
    videoPaths: _parseImagePaths(map['video_paths'] as String?),
    voiceNotePath: map['voice_note_path'] as String?,
    voiceNoteDurationMs: map['voice_note_duration_ms'] as int?,
    songTitle: map['song_title'] as String?,
    songArtist: map['song_artist'] as String?,
    songArtworkUrl: map['song_artwork_url'] as String?,
    songPreviewUrl: map['song_preview_url'] as String?,
    songStartMs: (map['song_start_ms'] as int?) ?? 0,
    songEndMs: map['song_end_ms'] as int?,
    locationName: map['location_name'] as String?,
    locationAddress: map['location_address'] as String?,
    locationLat: (map['location_lat'] as num?)?.toDouble(),
    locationLng: (map['location_lng'] as num?)?.toDouble(),
    weatherId: map['weather_id'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'entry_id': entryId,
    'body': body,
    'image_path': imagePaths.isEmpty ? null : jsonEncode(imagePaths),
    'video_paths': videoPaths.isEmpty ? null : jsonEncode(videoPaths),
    'voice_note_path': voiceNotePath,
    'voice_note_duration_ms': voiceNoteDurationMs,
    'song_title': songTitle,
    'song_artist': songArtist,
    'song_artwork_url': songArtworkUrl,
    'song_preview_url': songPreviewUrl,
    'song_start_ms': songStartMs,
    'song_end_ms': songEndMs,
    'location_name': locationName,
    'location_address': locationAddress,
    'location_lat': locationLat,
    'location_lng': locationLng,
    'weather_id': weatherId,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

class EntryModel {
  final String id;
  final String body;
  final String? moodId;
  final List<String> imagePaths;
  final List<String> videoPaths;
  final List<String> tags;
  final String? quotedEntryId;
  final bool isLiked;
  final bool isRetweeted;
  final bool isSaved;
  final bool isPinned;
  final int retweetCount;
  final DateTime? echoedAt;
  final String? voiceNotePath;
  final int? voiceNoteDurationMs;
  final String? songTitle;
  final String? songArtist;
  final String? songArtworkUrl;
  final String? songPreviewUrl;
  final int songStartMs;
  final int? songEndMs;
  final DateTime? unlockAt;
  final String? locationName;
  final String? locationAddress;
  final double? locationLat;
  final double? locationLng;
  final String? weatherId;
  final DateTime createdAt;
  final DateTime updatedAt;

  LocationAttachment? get location => LocationAttachment.fromFields(
    name: locationName,
    address: locationAddress,
    lat: locationLat,
    lng: locationLng,
  );

  bool get isTimeCapsule => unlockAt != null;

  bool isLockedCapsuleAt(DateTime now) =>
      unlockAt != null && now.isBefore(unlockAt!);

  bool get isLockedCapsule => isLockedCapsuleAt(DateTime.now());

  const EntryModel({
    required this.id,
    required this.body,
    this.moodId,
    this.imagePaths = const [],
    this.videoPaths = const [],
    this.tags = const [],
    this.quotedEntryId,
    this.isLiked = false,
    this.isRetweeted = false,
    this.isSaved = false,
    this.isPinned = false,
    this.retweetCount = 0,
    this.echoedAt,
    this.voiceNotePath,
    this.voiceNoteDurationMs,
    this.songTitle,
    this.songArtist,
    this.songArtworkUrl,
    this.songPreviewUrl,
    this.songStartMs = 0,
    this.songEndMs,
    this.unlockAt,
    this.locationName,
    this.locationAddress,
    this.locationLat,
    this.locationLng,
    this.weatherId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EntryModel.fromMap(Map<String, dynamic> map) => EntryModel(
    id: map['id'] as String,
    body: map['body'] as String,
    moodId: map['mood_id'] as String?,
    imagePaths: _parseImagePaths(map['image_path'] as String?),
    videoPaths: _parseImagePaths(map['video_paths'] as String?),
    tags: map['tags'] != null
        ? List<String>.from(jsonDecode(map['tags'] as String))
        : [],
    quotedEntryId: map['quoted_entry_id'] as String?,
    isLiked: (map['is_liked'] as int? ?? 0) == 1,
    isRetweeted: (map['is_retweeted'] as int? ?? 0) == 1,
    isSaved: (map['is_saved'] as int? ?? 0) == 1,
    isPinned: (map['is_pinned'] as int? ?? 0) == 1,
    retweetCount: map['retweet_count'] as int? ?? 0,
    echoedAt: map['echoed_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['echoed_at'] as int)
        : null,
    voiceNotePath: map['voice_note_path'] as String?,
    voiceNoteDurationMs: map['voice_note_duration_ms'] as int?,
    songTitle: map['song_title'] as String?,
    songArtist: map['song_artist'] as String?,
    songArtworkUrl: map['song_artwork_url'] as String?,
    songPreviewUrl: map['song_preview_url'] as String?,
    songStartMs: (map['song_start_ms'] as int?) ?? 0,
    songEndMs: map['song_end_ms'] as int?,
    unlockAt: map['unlock_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['unlock_at'] as int)
        : null,
    locationName: map['location_name'] as String?,
    locationAddress: map['location_address'] as String?,
    locationLat: (map['location_lat'] as num?)?.toDouble(),
    locationLng: (map['location_lng'] as num?)?.toDouble(),
    weatherId: map['weather_id'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'body': body,
    'mood_id': moodId,
    'image_path': imagePaths.isEmpty ? null : jsonEncode(imagePaths),
    'video_paths': videoPaths.isEmpty ? null : jsonEncode(videoPaths),
    'tags': jsonEncode(tags),
    'quoted_entry_id': quotedEntryId,
    'is_liked': isLiked ? 1 : 0,
    'is_retweeted': isRetweeted ? 1 : 0,
    'is_saved': isSaved ? 1 : 0,
    'is_pinned': isPinned ? 1 : 0,
    'retweet_count': retweetCount,
    'echoed_at': echoedAt?.millisecondsSinceEpoch,
    'voice_note_path': voiceNotePath,
    'voice_note_duration_ms': voiceNoteDurationMs,
    'song_title': songTitle,
    'song_artist': songArtist,
    'song_artwork_url': songArtworkUrl,
    'song_preview_url': songPreviewUrl,
    'song_start_ms': songStartMs,
    'song_end_ms': songEndMs,
    'unlock_at': unlockAt?.millisecondsSinceEpoch,
    'location_name': locationName,
    'location_address': locationAddress,
    'location_lat': locationLat,
    'location_lng': locationLng,
    'weather_id': weatherId,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  EntryModel copyWith({
    String? body,
    String? moodId,
    List<String>? imagePaths,
    List<String>? videoPaths,
    List<String>? tags,
    String? quotedEntryId,
    bool? isLiked,
    bool? isRetweeted,
    bool? isSaved,
    bool? isPinned,
    int? retweetCount,
    DateTime? echoedAt,
    bool clearEchoedAt = false,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int? songStartMs,
    int? songEndMs,
    DateTime? unlockAt,
    String? locationName,
    String? locationAddress,
    double? locationLat,
    double? locationLng,
    bool clearLocation = false,
    String? weatherId,
    bool clearWeatherId = false,
  }) => EntryModel(
    id: id,
    body: body ?? this.body,
    moodId: moodId ?? this.moodId,
    imagePaths: imagePaths ?? this.imagePaths,
    videoPaths: videoPaths ?? this.videoPaths,
    tags: tags ?? this.tags,
    quotedEntryId: quotedEntryId ?? this.quotedEntryId,
    isLiked: isLiked ?? this.isLiked,
    isRetweeted: isRetweeted ?? this.isRetweeted,
    isSaved: isSaved ?? this.isSaved,
    isPinned: isPinned ?? this.isPinned,
    retweetCount: retweetCount ?? this.retweetCount,
    echoedAt: clearEchoedAt ? null : (echoedAt ?? this.echoedAt),
    voiceNotePath: voiceNotePath ?? this.voiceNotePath,
    voiceNoteDurationMs: voiceNoteDurationMs ?? this.voiceNoteDurationMs,
    songTitle: songTitle ?? this.songTitle,
    songArtist: songArtist ?? this.songArtist,
    songArtworkUrl: songArtworkUrl ?? this.songArtworkUrl,
    songPreviewUrl: songPreviewUrl ?? this.songPreviewUrl,
    songStartMs: songStartMs ?? this.songStartMs,
    songEndMs: songEndMs ?? this.songEndMs,
    unlockAt: unlockAt ?? this.unlockAt,
    locationName: clearLocation ? null : (locationName ?? this.locationName),
    locationAddress:
        clearLocation ? null : (locationAddress ?? this.locationAddress),
    locationLat: clearLocation ? null : (locationLat ?? this.locationLat),
    locationLng: clearLocation ? null : (locationLng ?? this.locationLng),
    weatherId: clearWeatherId ? null : (weatherId ?? this.weatherId),
    createdAt: createdAt,
    updatedAt: DateTime.now(),
  );
}

class MoodLog {
  final String id;
  final DateTime date;
  final String emotion;
  final int energy;
  final int anxiety;
  final int motivation;
  final List<String> activities;
  final String? note;
  final DateTime createdAt;

  const MoodLog({
    required this.id,
    required this.date,
    required this.emotion,
    this.energy = 50,
    this.anxiety = 50,
    this.motivation = 50,
    this.activities = const [],
    this.note,
    required this.createdAt,
  });

  factory MoodLog.fromMap(Map<String, dynamic> map) => MoodLog(
    id: map['id'] as String,
    date: DateTime.parse(map['date'] as String),
    emotion: map['emotion'] as String,
    energy: map['energy'] as int,
    anxiety: map['anxiety'] as int,
    motivation: map['motivation'] as int,
    activities: _parseImagePaths(map['activities'] as String?),
    note: map['note'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'date':
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    'emotion': emotion,
    'energy': energy,
    'anxiety': anxiety,
    'motivation': motivation,
    'activities': jsonEncode(activities),
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

class HealthTag {
  final String id;
  final String name;
  final int color;
  final DateTime createdAt;

  const HealthTag({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
  });

  factory HealthTag.fromMap(Map<String, dynamic> map) => HealthTag(
    id: map['id'] as String,
    name: map['name'] as String,
    color: map['color'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'color': color,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

List<int> _parseScheduledDays(String? raw) {
  if (raw == null || raw.isEmpty) return const [1, 2, 3, 4, 5, 6, 7];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final days = decoded
        .map((e) => e is int ? e : int.tryParse('$e') ?? 0)
        .where((d) => d >= 1 && d <= 7)
        .toList();
    return days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days;
  } catch (_) {
    return const [1, 2, 3, 4, 5, 6, 7];
  }
}

class HabitModel {
  final String id;
  final String name;
  final String icon;
  final int color;
  final String frequency;
  final String category;
  final List<String> tags;
  final int targetCount;
  final String? unit;
  final List<int> scheduledDays; // 1=Mon .. 7=Sun
  final bool isActive;
  final DateTime createdAt;

  const HabitModel({
    required this.id,
    required this.name,
    this.icon = '✨',
    required this.color,
    this.frequency = 'daily',
    this.category = 'general',
    this.tags = const [],
    this.targetCount = 1,
    this.unit,
    this.scheduledDays = const [1, 2, 3, 4, 5, 6, 7],
    this.isActive = true,
    required this.createdAt,
  });

  bool isScheduledOn(DateTime date) => scheduledDays.contains(date.weekday);

  factory HabitModel.fromMap(Map<String, dynamic> map) => HabitModel(
    id: map['id'] as String,
    name: map['name'] as String,
    icon: map['icon'] as String,
    color: map['color'] as int,
    frequency: map['frequency'] as String,
    category: map['category'] as String,
    tags: _parseImagePaths(map['tags'] as String?),
    targetCount: (map['target_count'] as int? ?? 1).clamp(1, 999),
    unit: map['unit'] as String?,
    scheduledDays: _parseScheduledDays(map['scheduled_days'] as String?),
    isActive: (map['is_active'] as int) == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'frequency': frequency,
    'category': category,
    'tags': jsonEncode(tags),
    'target_count': targetCount,
    'unit': unit,
    'scheduled_days': jsonEncode(scheduledDays),
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  HabitModel copyWith({
    String? name,
    String? icon,
    int? color,
    String? frequency,
    String? category,
    List<String>? tags,
    int? targetCount,
    String? unit,
    bool clearUnit = false,
    List<int>? scheduledDays,
    bool? isActive,
  }) => HabitModel(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    frequency: frequency ?? this.frequency,
    category: category ?? this.category,
    tags: tags ?? this.tags,
    targetCount: targetCount ?? this.targetCount,
    unit: clearUnit ? null : (unit ?? this.unit),
    scheduledDays: scheduledDays ?? this.scheduledDays,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );
}

class MediaEntry {
  final String id;
  final int? anilistId;
  final String title;
  final String type; // 'anime' | 'manga'
  final String status;
  final double? rating;
  final String? review;
  final int progress;
  final int? total;
  final String? coverUrl;
  final List<String> tags;
  final bool isRewatch;
  final int rewatchCount;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MediaEntry({
    required this.id,
    this.anilistId,
    required this.title,
    this.type = 'anime',
    this.status = 'plan_to_watch',
    this.rating,
    this.review,
    this.progress = 0,
    this.total,
    this.coverUrl,
    this.tags = const [],
    this.isRewatch = false,
    this.rewatchCount = 0,
    this.startedAt,
    this.finishedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MediaEntry.fromMap(Map<String, dynamic> map) => MediaEntry(
    id: map['id'] as String,
    anilistId: map['anilist_id'] as int?,
    title: map['title'] as String,
    type: map['type'] as String,
    status: map['status'] as String,
    rating: map['rating'] != null ? (map['rating'] as num).toDouble() : null,
    review: map['review'] as String?,
    progress: map['progress'] as int,
    total: map['total'] as int?,
    coverUrl: map['cover_url'] as String?,
    tags: map['tags'] != null
        ? List<String>.from(jsonDecode(map['tags'] as String))
        : [],
    isRewatch: (map['is_rewatch'] as int) == 1,
    rewatchCount: map['rewatch_count'] as int,
    startedAt: map['started_at'] != null
        ? DateTime.parse(map['started_at'] as String)
        : null,
    finishedAt: map['finished_at'] != null
        ? DateTime.parse(map['finished_at'] as String)
        : null,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'anilist_id': anilistId,
    'title': title,
    'type': type,
    'status': status,
    'rating': rating,
    'review': review,
    'progress': progress,
    'total': total,
    'cover_url': coverUrl,
    'tags': jsonEncode(tags),
    'is_rewatch': isRewatch ? 1 : 0,
    'rewatch_count': rewatchCount,
    'started_at': startedAt?.toIso8601String().split('T').first,
    'finished_at': finishedAt?.toIso8601String().split('T').first,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };
}

class TodoSubtask {
  final String id;
  final String title;
  final bool isDone;

  const TodoSubtask({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  factory TodoSubtask.fromMap(Map<String, dynamic> map) => TodoSubtask(
    id: map['id'] as String? ?? '',
    title: map['title'] as String? ?? '',
    isDone: (map['is_done'] == true) || (map['is_done'] == 1),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'is_done': isDone,
  };

  TodoSubtask copyWith({String? title, bool? isDone}) => TodoSubtask(
    id: id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
  );
}

List<TodoSubtask> _parseSubtasks(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TodoSubtask.fromMap)
        .toList();
  } catch (_) {
    return const [];
  }
}

int? parseHmToMinutes(String? hm) {
  if (hm == null || hm.isEmpty) return null;
  final parts = hm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
    return null;
  }
  return h * 60 + m;
}

class TodoModel {
  final String id;
  final String title;
  final String? notes;
  final bool isDone;
  final int priority; // 0 = normal, 1 = important
  final String? dueDate; // YYYY-MM-DD
  final String? dueTime; // HH:mm
  final int? reminderMinutesBefore; // null = off, 0, 10, 30, 60, 1440
  final List<String> tags;
  final List<TodoSubtask> subtasks;
  final String? recurrence; // null | 'daily' | 'weekly' | 'monthly'
  final DateTime createdAt;
  final DateTime? completedAt;

  const TodoModel({
    required this.id,
    required this.title,
    this.notes,
    this.isDone = false,
    this.priority = 0,
    this.dueDate,
    this.dueTime,
    this.reminderMinutesBefore,
    this.tags = const [],
    this.subtasks = const [],
    this.recurrence,
    required this.createdAt,
    this.completedAt,
  });

  int? get dueTimeMinutes => parseHmToMinutes(dueTime);

  factory TodoModel.fromMap(Map<String, dynamic> map) => TodoModel(
    id: map['id'] as String,
    title: map['title'] as String,
    notes: map['notes'] as String?,
    isDone: (map['is_done'] as int? ?? 0) == 1,
    priority: map['priority'] as int? ?? 0,
    dueDate: map['due_date'] as String?,
    dueTime: map['due_time'] as String?,
    reminderMinutesBefore: map['reminder_minutes_before'] as int?,
    tags: _parseImagePaths(map['tags'] as String?),
    subtasks: _parseSubtasks(map['subtasks'] as String?),
    recurrence: map['recurrence'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    completedAt: map['completed_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int)
        : null,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'is_done': isDone ? 1 : 0,
    'priority': priority,
    'due_date': dueDate,
    'due_time': dueTime,
    'reminder_minutes_before': reminderMinutesBefore,
    'tags': jsonEncode(tags),
    'subtasks': jsonEncode(subtasks.map((s) => s.toMap()).toList()),
    'recurrence': recurrence,
    'created_at': createdAt.millisecondsSinceEpoch,
    'completed_at': completedAt?.millisecondsSinceEpoch,
  };

  TodoModel copyWith({
    String? title,
    String? notes,
    bool clearNotes = false,
    bool? isDone,
    int? priority,
    String? dueDate,
    bool clearDueDate = false,
    String? dueTime,
    bool clearDueTime = false,
    int? reminderMinutesBefore,
    bool clearReminderMinutesBefore = false,
    List<String>? tags,
    List<TodoSubtask>? subtasks,
    String? recurrence,
    bool clearRecurrence = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) => TodoModel(
    id: id,
    title: title ?? this.title,
    notes: clearNotes ? null : (notes ?? this.notes),
    isDone: isDone ?? this.isDone,
    priority: priority ?? this.priority,
    dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
    dueTime: clearDueTime ? null : (dueTime ?? this.dueTime),
    reminderMinutesBefore: clearReminderMinutesBefore
        ? null
        : (reminderMinutesBefore ?? this.reminderMinutesBefore),
    tags: tags ?? this.tags,
    subtasks: subtasks ?? this.subtasks,
    recurrence: clearRecurrence ? null : (recurrence ?? this.recurrence),
    createdAt: createdAt,
    completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
  );
}

class CycleLog {
  final String id;
  final String startDate; // YYYY-MM-DD
  final String? endDate; // YYYY-MM-DD
  final String? flow; // light | medium | heavy | spotting
  final List<String> symptoms;
  final String? notes;
  final DateTime createdAt;

  const CycleLog({
    required this.id,
    required this.startDate,
    this.endDate,
    this.flow,
    this.symptoms = const [],
    this.notes,
    required this.createdAt,
  });

  factory CycleLog.fromMap(Map<String, dynamic> map) => CycleLog(
    id: map['id'] as String,
    startDate: map['start_date'] as String,
    endDate: map['end_date'] as String?,
    flow: map['flow'] as String?,
    symptoms: map['symptoms'] != null
        ? List<String>.from(jsonDecode(map['symptoms'] as String))
        : [],
    notes: map['notes'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'start_date': startDate,
    'end_date': endDate,
    'flow': flow,
    'symptoms': jsonEncode(symptoms),
    'notes': notes,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

/// Themed Daet Scrapbook Album persisted in SQLite (`daet_albums`).
class DaetAlbum {
  final String id;
  final String title;
  final String? description;
  final String? coverImagePath;
  final int color;
  final String paperTheme;
  final DateTime createdAt;

  ScrapbookPaperTheme get theme => ScrapbookPaperTheme.fromKey(paperTheme);

  const DaetAlbum({
    required this.id,
    required this.title,
    this.description,
    this.coverImagePath,
    required this.color,
    this.paperTheme = 'cream',
    required this.createdAt,
  });

  DaetAlbum copyWith({
    String? title,
    String? description,
    bool clearDescription = false,
    String? coverImagePath,
    bool clearCoverImage = false,
    int? color,
    String? paperTheme,
  }) => DaetAlbum(
    id: id,
    title: title ?? this.title,
    description: clearDescription ? null : (description ?? this.description),
    coverImagePath:
        clearCoverImage ? null : (coverImagePath ?? this.coverImagePath),
    color: color ?? this.color,
    paperTheme: paperTheme ?? this.paperTheme,
    createdAt: createdAt,
  );

  factory DaetAlbum.fromMap(Map<String, dynamic> map) => DaetAlbum(
    id: map['id'] as String,
    title: map['title'] as String,
    description: map['description'] as String?,
    coverImagePath: map['cover_image_path'] as String?,
    color: map['color'] as int? ?? 0xFFF3B5C8,
    paperTheme: (map['paper_theme'] as String?) ?? 'cream',
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      map['created_at'] as int? ?? 0,
    ),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'cover_image_path': coverImagePath,
    'color': color,
    'paper_theme': paperTheme,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

/// Unified chronological item inside a Scrapbook Album or Place Pinboard.
class ScrapbookItem {
  const ScrapbookItem.entry(this.entry)
    : reply = null,
      parentEntry = null;

  const ScrapbookItem.reply(this.reply, {this.parentEntry}) : entry = null;

  final EntryModel? entry;
  final EntryReply? reply;
  final EntryModel? parentEntry;

  bool get isReply => reply != null;
  String get id => isReply ? reply!.id : entry!.id;
  String get parentEntryId => isReply ? reply!.entryId : entry!.id;
  String get body => isReply ? reply!.body : entry!.body;
  String? get moodId => isReply ? null : entry!.moodId;
  List<String> get imagePaths =>
      isReply ? reply!.imagePaths : entry!.imagePaths;
  List<String> get videoPaths =>
      isReply ? reply!.videoPaths : entry!.videoPaths;
  String? get voiceNotePath =>
      isReply ? reply!.voiceNotePath : entry!.voiceNotePath;
  String? get songTitle => isReply ? reply!.songTitle : entry!.songTitle;
  String? get songArtist => isReply ? reply!.songArtist : entry!.songArtist;
  String? get songArtworkUrl =>
      isReply ? reply!.songArtworkUrl : entry!.songArtworkUrl;
  String? get songPreviewUrl =>
      isReply ? reply!.songPreviewUrl : entry!.songPreviewUrl;
  int get songStartMs => isReply ? reply!.songStartMs : entry!.songStartMs;
  int? get songEndMs => isReply ? reply!.songEndMs : entry!.songEndMs;
  LocationAttachment? get location =>
      isReply ? reply!.location : entry!.location;
  String? get weatherId => isReply ? reply!.weatherId : entry!.weatherId;
  DateTime get createdAt => isReply ? reply!.createdAt : entry!.createdAt;
}

/// Aggregated memories grouped by a single visited place for Memory Pinboard.
class PlaceMemoryGroup {
  const PlaceMemoryGroup({
    required this.key,
    required this.location,
    required this.items,
    required this.photoPaths,
    required this.lastVisitedAt,
  });

  final String key;
  final LocationAttachment location;
  final List<ScrapbookItem> items;
  final List<String> photoPaths;
  final DateTime lastVisitedAt;

  int get memoryCount => items.length;
}

/// Single playable soundtrack item extracted from a Daet or Reply for Daeri Mixtape.
class MixtapeTrack {
  const MixtapeTrack({
    required this.id,
    required this.entryId,
    required this.isReply,
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
    this.startMs = 0,
    this.endMs,
    required this.body,
    this.moodId,
    this.locationName,
    this.weatherId,
    required this.createdAt,
  });

  final String id;
  final String entryId;
  final bool isReply;
  final String title;
  final String artist;
  final String? artworkUrl;
  final String? previewUrl;
  final int startMs;
  final int? endMs;
  final String body;
  final String? moodId;
  final String? locationName;
  final String? weatherId;
  final DateTime createdAt;

  bool get hasPlayablePreview => previewUrl != null && previewUrl!.isNotEmpty;
}

/// Scheduled calendar event persisted in SQLite (`plan_events`).
class PlanEventModel {
  final String id;
  final String title;
  final String? notes;
  final String? location;
  final String startDate; // YYYY-MM-DD
  final String? endDate; // YYYY-MM-DD (optional multi-day)
  final String? startTime; // HH:mm
  final String? endTime; // HH:mm
  final bool isAllDay;
  final int color;
  final List<String> tags;
  final String? recurrence; // null | 'daily' | 'weekly' | 'monthly' | 'yearly'
  final int? reminderMinutesBefore; // null | 0 | 10 | 30 | 60 | 1440
  final DateTime createdAt;

  const PlanEventModel({
    required this.id,
    required this.title,
    this.notes,
    this.location,
    required this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.isAllDay = true,
    required this.color,
    this.tags = const [],
    this.recurrence,
    this.reminderMinutesBefore,
    required this.createdAt,
  });

  int? get startMinutes => isAllDay ? null : parseHmToMinutes(startTime);

  int? get endMinutes {
    if (isAllDay) return null;
    final s = startMinutes;
    if (s == null) return null;
    final e = parseHmToMinutes(endTime);
    if (e == null || e <= s) {
      return (s + 60).clamp(s + 15, 24 * 60);
    }
    return e;
  }

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  bool occursOn(DateTime day) {
    final start = DateTime.tryParse(startDate);
    if (start == null) return false;
    final d = DateTime(day.year, day.month, day.day);
    final s = DateTime(start.year, start.month, start.day);
    if (d.isBefore(s)) return false;

    final endParsed = endDate != null ? DateTime.tryParse(endDate!) : null;
    final e = endParsed != null
        ? DateTime(endParsed.year, endParsed.month, endParsed.day)
        : s;
    final spanDays = e.isBefore(s) ? 0 : e.difference(s).inDays.clamp(0, 60);

    if (recurrence == null || recurrence!.isEmpty) {
      return !d.isAfter(s.add(Duration(days: spanDays)));
    }

    switch (recurrence) {
      case 'daily':
        return true;
      case 'weekly':
        final diff = d.difference(s).inDays;
        return (diff % 7) <= spanDays;
      case 'monthly':
        for (final monthOffset in [0, -1]) {
          final targetMonthDate = DateTime(d.year, d.month + monthOffset, 1);
          final clampedDay = s.day.clamp(
            1,
            _daysInMonth(targetMonthDate.year, targetMonthDate.month),
          );
          final occStart = DateTime(
            targetMonthDate.year,
            targetMonthDate.month,
            clampedDay,
          );
          if (occStart.isBefore(s)) continue;
          final occEnd = occStart.add(Duration(days: spanDays));
          if (!d.isBefore(occStart) && !d.isAfter(occEnd)) return true;
        }
        return false;
      case 'yearly':
        for (final yearOffset in [0, -1]) {
          final yr = d.year + yearOffset;
          final clampedDay = s.day.clamp(1, _daysInMonth(yr, s.month));
          final occStart = DateTime(yr, s.month, clampedDay);
          if (occStart.isBefore(s)) continue;
          final occEnd = occStart.add(Duration(days: spanDays));
          if (!d.isBefore(occStart) && !d.isAfter(occEnd)) return true;
        }
        return false;
      default:
        return !d.isAfter(s.add(Duration(days: spanDays)));
    }
  }

  /// Returns the next occurrence start [DateTime] whose reminder time
  /// (`occurrence - reminderMinutesBefore`) is strictly after [now], or null.
  DateTime? nextOccurrenceAfter(DateTime now) {
    final start = DateTime.tryParse(startDate);
    if (start == null) return null;
    final sMinutes = isAllDay ? (9 * 60) : (startMinutes ?? (9 * 60));
    final hour = sMinutes ~/ 60;
    final minute = sMinutes % 60;
    final offset = Duration(minutes: reminderMinutesBefore ?? 0);

    DateTime atDay(DateTime day) =>
        DateTime(day.year, day.month, day.day, hour, minute);

    final first = atDay(start);
    if (first.subtract(offset).isAfter(now)) return first;
    if (recurrence == null || recurrence!.isEmpty) return null;

    var cursor = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);

    switch (recurrence) {
      case 'daily':
        if (today.isAfter(cursor)) cursor = today;
        for (var i = 0; i < 4; i++) {
          final cand = atDay(cursor.add(Duration(days: i)));
          if (cand.subtract(offset).isAfter(now)) return cand;
        }
        return null;
      case 'weekly':
        if (today.isAfter(cursor)) {
          final weeksAhead = today.difference(cursor).inDays ~/ 7;
          cursor = cursor.add(Duration(days: weeksAhead * 7));
        }
        for (var i = 0; i < 4; i++) {
          final cand = atDay(cursor.add(Duration(days: i * 7)));
          if (cand.subtract(offset).isAfter(now)) return cand;
        }
        return null;
      case 'monthly':
        var y = now.year;
        var m = now.month;
        if (DateTime(y, m, 1).isBefore(DateTime(start.year, start.month, 1))) {
          y = start.year;
          m = start.month;
        }
        for (var i = 0; i < 14; i++) {
          final target = DateTime(y, m + i, 1);
          final d = start.day.clamp(1, _daysInMonth(target.year, target.month));
          final cand = DateTime(target.year, target.month, d, hour, minute);
          if (!cand.isBefore(first) && cand.subtract(offset).isAfter(now)) {
            return cand;
          }
        }
        return null;
      case 'yearly':
        var y = now.year < start.year ? start.year : now.year;
        for (var i = 0; i < 4; i++) {
          final yr = y + i;
          final d = start.day.clamp(1, _daysInMonth(yr, start.month));
          final cand = DateTime(yr, start.month, d, hour, minute);
          if (!cand.isBefore(first) && cand.subtract(offset).isAfter(now)) {
            return cand;
          }
        }
        return null;
      default:
        return null;
    }
  }

  factory PlanEventModel.fromMap(Map<String, dynamic> map) => PlanEventModel(
    id: map['id'] as String,
    title: map['title'] as String,
    notes: map['notes'] as String?,
    location: map['location'] as String?,
    startDate: map['start_date'] as String,
    endDate: map['end_date'] as String?,
    startTime: map['start_time'] as String?,
    endTime: map['end_time'] as String?,
    isAllDay: (map['is_all_day'] as int? ?? 1) == 1,
    color: map['color'] as int? ?? 0xFFF2C4CE,
    tags: _parseImagePaths(map['tags'] as String?),
    recurrence: map['recurrence'] as String?,
    reminderMinutesBefore: map['reminder_minutes_before'] as int?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      map['created_at'] as int? ?? 0,
    ),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'location': location,
    'start_date': startDate,
    'end_date': endDate,
    'start_time': startTime,
    'end_time': endTime,
    'is_all_day': isAllDay ? 1 : 0,
    'color': color,
    'tags': jsonEncode(tags),
    'recurrence': recurrence,
    'reminder_minutes_before': reminderMinutesBefore,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  PlanEventModel copyWith({
    String? title,
    String? notes,
    bool clearNotes = false,
    String? location,
    bool clearLocation = false,
    String? startDate,
    String? endDate,
    bool clearEndDate = false,
    String? startTime,
    bool clearStartTime = false,
    String? endTime,
    bool clearEndTime = false,
    bool? isAllDay,
    int? color,
    List<String>? tags,
    String? recurrence,
    bool clearRecurrence = false,
    int? reminderMinutesBefore,
    bool clearReminderMinutesBefore = false,
  }) => PlanEventModel(
    id: id,
    title: title ?? this.title,
    notes: clearNotes ? null : (notes ?? this.notes),
    location: clearLocation ? null : (location ?? this.location),
    startDate: startDate ?? this.startDate,
    endDate: clearEndDate ? null : (endDate ?? this.endDate),
    startTime: clearStartTime ? null : (startTime ?? this.startTime),
    endTime: clearEndTime ? null : (endTime ?? this.endTime),
    isAllDay: isAllDay ?? this.isAllDay,
    color: color ?? this.color,
    tags: tags ?? this.tags,
    recurrence: clearRecurrence ? null : (recurrence ?? this.recurrence),
    reminderMinutesBefore: clearReminderMinutesBefore
        ? null
        : (reminderMinutesBefore ?? this.reminderMinutesBefore),
    createdAt: createdAt,
  );
}

/// Maximum number of photos allowed in a single weekly Rollcall.
const int kRollcallMaxPhotos = 10;

/// Weekly photo Rollcall (up to [kRollcallMaxPhotos] photos) persisted in SQLite (`rollcalls`).
class RollcallModel {
  final String id;
  final String weekKey; // Monday YYYY-MM-DD (unique per week, stored in `date_key`)
  final List<String> photoPaths; // 1..10 ordered photo paths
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
    final parsedMulti = _parseImagePaths(map['photo_paths'] as String?);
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

    final rawDateKey = map['date_key'] as String;
    final parsedDate = DateTime.tryParse(rawDateKey);
    final normalizedWeekKey =
        parsedDate != null ? formatWeekKey(parsedDate) : rawDateKey;

    return RollcallModel(
      id: map['id'] as String,
      weekKey: normalizedWeekKey,
      photoPaths: photos,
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
