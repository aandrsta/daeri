import 'dart:convert';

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

class EntryReply {
  final String id;
  final String entryId;
  final String body;
  final List<String> imagePaths;
  final DateTime createdAt;

  const EntryReply({
    required this.id,
    required this.entryId,
    required this.body,
    this.imagePaths = const [],
    required this.createdAt,
  });

  factory EntryReply.fromMap(Map<String, dynamic> map) => EntryReply(
    id: map['id'] as String,
    entryId: map['entry_id'] as String,
    body: map['body'] as String,
    imagePaths: _parseImagePaths(map['image_path'] as String?),
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'entry_id': entryId,
    'body': body,
    'image_path': imagePaths.isEmpty ? null : jsonEncode(imagePaths),
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

class EntryModel {
  final String id;
  final String body;
  final String? moodId;
  final List<String> imagePaths;
  final List<String> tags;
  final String? quotedEntryId;
  final bool isLiked;
  final bool isRetweeted;
  final bool isSaved;
  final int retweetCount;
  final DateTime? echoedAt;
  final String? voiceNotePath;
  final int? voiceNoteDurationMs;
  final DateTime createdAt;
  final DateTime updatedAt;

  const EntryModel({
    required this.id,
    required this.body,
    this.moodId,
    this.imagePaths = const [],
    this.tags = const [],
    this.quotedEntryId,
    this.isLiked = false,
    this.isRetweeted = false,
    this.isSaved = false,
    this.retweetCount = 0,
    this.echoedAt,
    this.voiceNotePath,
    this.voiceNoteDurationMs,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EntryModel.fromMap(Map<String, dynamic> map) => EntryModel(
    id: map['id'] as String,
    body: map['body'] as String,
    moodId: map['mood_id'] as String?,
    imagePaths: _parseImagePaths(map['image_path'] as String?),
    tags: map['tags'] != null
        ? List<String>.from(jsonDecode(map['tags'] as String))
        : [],
    quotedEntryId: map['quoted_entry_id'] as String?,
    isLiked: (map['is_liked'] as int? ?? 0) == 1,
    isRetweeted: (map['is_retweeted'] as int? ?? 0) == 1,
    isSaved: (map['is_saved'] as int? ?? 0) == 1,
    retweetCount: map['retweet_count'] as int? ?? 0,
    echoedAt: map['echoed_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['echoed_at'] as int)
        : null,
    voiceNotePath: map['voice_note_path'] as String?,
    voiceNoteDurationMs: map['voice_note_duration_ms'] as int?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'body': body,
    'mood_id': moodId,
    'image_path': imagePaths.isEmpty ? null : jsonEncode(imagePaths),
    'tags': jsonEncode(tags),
    'quoted_entry_id': quotedEntryId,
    'is_liked': isLiked ? 1 : 0,
    'is_retweeted': isRetweeted ? 1 : 0,
    'is_saved': isSaved ? 1 : 0,
    'retweet_count': retweetCount,
    'echoed_at': echoedAt?.millisecondsSinceEpoch,
    'voice_note_path': voiceNotePath,
    'voice_note_duration_ms': voiceNoteDurationMs,
    'created_at': createdAt.millisecondsSinceEpoch,
    'updated_at': updatedAt.millisecondsSinceEpoch,
  };

  EntryModel copyWith({
    String? body,
    String? moodId,
    List<String>? imagePaths,
    List<String>? tags,
    String? quotedEntryId,
    bool? isLiked,
    bool? isRetweeted,
    bool? isSaved,
    int? retweetCount,
    DateTime? echoedAt,
    bool clearEchoedAt = false,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
  }) => EntryModel(
    id: id,
    body: body ?? this.body,
    moodId: moodId ?? this.moodId,
    imagePaths: imagePaths ?? this.imagePaths,
    tags: tags ?? this.tags,
    quotedEntryId: quotedEntryId ?? this.quotedEntryId,
    isLiked: isLiked ?? this.isLiked,
    isRetweeted: isRetweeted ?? this.isRetweeted,
    isSaved: isSaved ?? this.isSaved,
    retweetCount: retweetCount ?? this.retweetCount,
    echoedAt: clearEchoedAt ? null : (echoedAt ?? this.echoedAt),
    voiceNotePath: voiceNotePath ?? this.voiceNotePath,
    voiceNoteDurationMs: voiceNoteDurationMs ?? this.voiceNoteDurationMs,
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
  final String? note;
  final DateTime createdAt;

  const MoodLog({
    required this.id,
    required this.date,
    required this.emotion,
    this.energy = 50,
    this.anxiety = 50,
    this.motivation = 50,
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
    'note': note,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

class HabitModel {
  final String id;
  final String name;
  final String icon;
  final int color;
  final String frequency;
  final String category;
  final bool isActive;
  final DateTime createdAt;

  const HabitModel({
    required this.id,
    required this.name,
    this.icon = '✨',
    required this.color,
    this.frequency = 'daily',
    this.category = 'general',
    this.isActive = true,
    required this.createdAt,
  });

  factory HabitModel.fromMap(Map<String, dynamic> map) => HabitModel(
    id: map['id'] as String,
    name: map['name'] as String,
    icon: map['icon'] as String,
    color: map['color'] as int,
    frequency: map['frequency'] as String,
    category: map['category'] as String,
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
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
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
