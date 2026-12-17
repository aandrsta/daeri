import 'dart:convert';

import 'model_parsers.dart';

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
  final DateTime? editedAt;
  final DateTime createdAt;

  LocationAttachment? get location => LocationAttachment.fromFields(
    name: locationName,
    address: locationAddress,
    lat: locationLat,
    lng: locationLng,
  );

  bool get isEdited => editedAt != null;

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
    this.editedAt,
    required this.createdAt,
  });

  factory EntryReply.fromMap(Map<String, dynamic> map) => EntryReply(
    id: map['id'] as String,
    entryId: map['entry_id'] as String,
    body: map['body'] as String,
    imagePaths: parseJsonStringList(map['image_path'] as String?),
    videoPaths: parseJsonStringList(map['video_paths'] as String?),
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
    editedAt: map['edited_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['edited_at'] as int)
        : null,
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
    'edited_at': editedAt?.millisecondsSinceEpoch,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  EntryReply copyWith({
    String? body,
    List<String>? imagePaths,
    List<String>? videoPaths,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    bool clearVoiceNote = false,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int? songStartMs,
    int? songEndMs,
    bool clearSong = false,
    String? locationName,
    String? locationAddress,
    double? locationLat,
    double? locationLng,
    bool clearLocation = false,
    String? weatherId,
    bool clearWeatherId = false,
    DateTime? editedAt,
  }) => EntryReply(
    id: id,
    entryId: entryId,
    body: body ?? this.body,
    imagePaths: imagePaths ?? this.imagePaths,
    videoPaths: videoPaths ?? this.videoPaths,
    voiceNotePath: clearVoiceNote
        ? null
        : (voiceNotePath ?? this.voiceNotePath),
    voiceNoteDurationMs: clearVoiceNote
        ? null
        : (voiceNoteDurationMs ?? this.voiceNoteDurationMs),
    songTitle: clearSong ? null : (songTitle ?? this.songTitle),
    songArtist: clearSong ? null : (songArtist ?? this.songArtist),
    songArtworkUrl: clearSong ? null : (songArtworkUrl ?? this.songArtworkUrl),
    songPreviewUrl: clearSong ? null : (songPreviewUrl ?? this.songPreviewUrl),
    songStartMs: clearSong ? 0 : (songStartMs ?? this.songStartMs),
    songEndMs: clearSong ? null : (songEndMs ?? this.songEndMs),
    locationName: clearLocation ? null : (locationName ?? this.locationName),
    locationAddress: clearLocation
        ? null
        : (locationAddress ?? this.locationAddress),
    locationLat: clearLocation ? null : (locationLat ?? this.locationLat),
    locationLng: clearLocation ? null : (locationLng ?? this.locationLng),
    weatherId: clearWeatherId ? null : (weatherId ?? this.weatherId),
    editedAt: editedAt ?? this.editedAt,
    createdAt: createdAt,
  );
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
  final DateTime? editedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  LocationAttachment? get location => LocationAttachment.fromFields(
    name: locationName,
    address: locationAddress,
    lat: locationLat,
    lng: locationLng,
  );

  bool get isEdited => editedAt != null;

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
    this.editedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EntryModel.fromMap(Map<String, dynamic> map) => EntryModel(
    id: map['id'] as String,
    body: map['body'] as String,
    moodId: map['mood_id'] as String?,
    imagePaths: parseJsonStringList(map['image_path'] as String?),
    videoPaths: parseJsonStringList(map['video_paths'] as String?),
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
    editedAt: map['edited_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['edited_at'] as int)
        : null,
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
    'edited_at': editedAt?.millisecondsSinceEpoch,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  EntryModel copyWith({
    String? body,
    String? moodId,
    bool clearMoodId = false,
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
    bool clearVoiceNote = false,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int? songStartMs,
    int? songEndMs,
    bool clearSong = false,
    DateTime? unlockAt,
    bool clearUnlockAt = false,
    String? locationName,
    String? locationAddress,
    double? locationLat,
    double? locationLng,
    bool clearLocation = false,
    String? weatherId,
    bool clearWeatherId = false,
    DateTime? editedAt,
    bool clearEditedAt = false,
    DateTime? updatedAt,
  }) => EntryModel(
    id: id,
    body: body ?? this.body,
    moodId: clearMoodId ? null : (moodId ?? this.moodId),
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
    voiceNotePath:
        clearVoiceNote ? null : (voiceNotePath ?? this.voiceNotePath),
    voiceNoteDurationMs: clearVoiceNote
        ? null
        : (voiceNoteDurationMs ?? this.voiceNoteDurationMs),
    songTitle: clearSong ? null : (songTitle ?? this.songTitle),
    songArtist: clearSong ? null : (songArtist ?? this.songArtist),
    songArtworkUrl: clearSong ? null : (songArtworkUrl ?? this.songArtworkUrl),
    songPreviewUrl: clearSong ? null : (songPreviewUrl ?? this.songPreviewUrl),
    songStartMs: clearSong ? 0 : (songStartMs ?? this.songStartMs),
    songEndMs: clearSong ? null : (songEndMs ?? this.songEndMs),
    unlockAt: clearUnlockAt ? null : (unlockAt ?? this.unlockAt),
    locationName: clearLocation ? null : (locationName ?? this.locationName),
    locationAddress:
        clearLocation ? null : (locationAddress ?? this.locationAddress),
    locationLat: clearLocation ? null : (locationLat ?? this.locationLat),
    locationLng: clearLocation ? null : (locationLng ?? this.locationLng),
    weatherId: clearWeatherId ? null : (weatherId ?? this.weatherId),
    editedAt: clearEditedAt ? null : (editedAt ?? this.editedAt),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}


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

