import 'dart:convert';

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


