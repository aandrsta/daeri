import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../utils/daeri_cache.dart';

const _uuid = Uuid();
class MediaProvider extends ChangeNotifier {
  MediaProvider({this.inMemoryOnly = false, List<MediaEntry>? initialItems}) {
    if (initialItems != null) {
      _items = List<MediaEntry>.from(initialItems)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
  }

  final bool inMemoryOnly;
  final _db = DatabaseHelper();
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/json'},
    ),
  );

  List<MediaEntry> _items = [];
  bool _isLoading = false;
  String? _lastSearchError;
  final Map<String, Map<String, dynamic>> _detailsCache = {};

  List<MediaEntry> get items => _items;
  bool get isLoading => _isLoading;
  String? get lastSearchError => _lastSearchError;

  List<MediaEntry> byType(String type) =>
      _items.where((m) => m.type == type).toList();

  Future<void> loadMedia() async {
    if (inMemoryOnly) return;
    _isLoading = true;
    notifyListeners();
    final rows = await _db.getMediaEntries();
    _items = rows.map(MediaEntry.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<MediaEntry> addMedia({
    required String title,
    required String type,
    String status = 'plan_to_watch',
    double? rating,
    String? review,
    int progress = 0,
    int? total,
    String? coverUrl,
    int? anilistId,
    List<String> tags = const [],
    bool isRewatch = false,
    int rewatchCount = 0,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) async {
    final now = DateTime.now();
    final entry = MediaEntry(
      id: _uuid.v4(),
      anilistId: anilistId,
      title: title,
      type: type,
      status: status,
      rating: rating,
      review: review,
      progress: progress,
      total: total,
      coverUrl: coverUrl,
      tags: tags,
      isRewatch: isRewatch,
      rewatchCount: rewatchCount,
      startedAt: startedAt ?? (status == 'watching' ? now : null),
      finishedAt: finishedAt ?? (status == 'completed' ? now : null),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertMediaEntry(entry.toMap());
    _items.insert(0, entry);
    notifyListeners();
    return entry;
  }

  Future<void> updateMedia(MediaEntry updated) async {
    final now = DateTime.now();
    final next = MediaEntry(
      id: updated.id,
      anilistId: updated.anilistId,
      title: updated.title,
      type: updated.type,
      status: updated.status,
      rating: updated.rating,
      review: updated.review,
      progress: updated.progress,
      total: updated.total,
      coverUrl: updated.coverUrl,
      tags: updated.tags,
      isRewatch: updated.isRewatch,
      rewatchCount: updated.rewatchCount,
      startedAt: updated.startedAt,
      finishedAt: updated.status == 'completed'
          ? (updated.finishedAt ?? now)
          : updated.finishedAt,
      createdAt: updated.createdAt,
      updatedAt: now,
    );
    if (!inMemoryOnly) {
      await _db.updateMediaEntry(next.id, next.toMap());
    }
    final idx = _items.indexWhere((m) => m.id == next.id);
    if (idx != -1) {
      _items[idx] = next;
      _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    }
  }

  Future<void> stepProgress(String id, int delta) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final current = _items[idx];
    var nextProg = (current.progress + delta).clamp(0, 99999);
    if (current.total != null && current.total! > 0) {
      nextProg = nextProg.clamp(0, current.total!);
    }
    var nextStatus = current.status;
    if (current.total != null &&
        current.total! > 0 &&
        nextProg >= current.total!) {
      nextStatus = 'completed';
    } else if (nextProg > 0 && current.status == 'plan_to_watch') {
      nextStatus = 'watching';
    }
    await updateMedia(
      MediaEntry(
        id: current.id,
        anilistId: current.anilistId,
        title: current.title,
        type: current.type,
        status: nextStatus,
        rating: current.rating,
        review: current.review,
        progress: nextProg,
        total: current.total,
        coverUrl: current.coverUrl,
        tags: current.tags,
        isRewatch: current.isRewatch,
        rewatchCount: current.rewatchCount,
        startedAt: current.startedAt,
        finishedAt: current.finishedAt,
        createdAt: current.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> incrementRewatch(String id) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final c = _items[idx];
    await updateMedia(
      MediaEntry(
        id: c.id,
        anilistId: c.anilistId,
        title: c.title,
        type: c.type,
        status: c.status,
        rating: c.rating,
        review: c.review,
        progress: c.progress,
        total: c.total,
        coverUrl: c.coverUrl,
        tags: c.tags,
        isRewatch: true,
        rewatchCount: c.rewatchCount + 1,
        startedAt: c.startedAt,
        finishedAt: c.finishedAt,
        createdAt: c.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteMedia(String id) async {
    await _db.deleteMediaEntry(id);
    _items.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  List<Map<String, dynamic>>? _decodeCachedList(dynamic raw) {
    if (raw is! List) return null;
    final list = raw.whereType<Map<String, dynamic>>().toList();
    return list.isEmpty ? null : list;
  }

  /// Fetch popular/trending Anime or Manga from AniList (with Jikan & offline cache fallback)
  Future<List<Map<String, dynamic>>> fetchPopularAniList(
    String mediaType,
  ) async {
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    final cacheKey = 'media_popular:$gqlType';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 12),
      ),
    );
    if (cached != null) return cached;

    const gql = '''
      query (\$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(type: \$type, sort: TRENDING_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
        return parsed;
      }
    } catch (_) {
      // Fallback to Jikan below
    }
    final jikan = await _fetchJikan(mediaType: gqlType);
    if (jikan.isNotEmpty) {
      await DaeriCacheService.instance.putJson(cacheKey, jikan);
      return jikan;
    }
    final stale = _decodeCachedList(
      await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
    );
    if (stale != null) {
      _lastSearchError = null;
      return stale;
    }
    return [];
  }

  /// Search AniList public GraphQL API for Anime or Manga metadata
  /// Falls back to Jikan (MyAnimeList) API & offline cache if network fails.
  Future<List<Map<String, dynamic>>> searchAniList(
    String query,
    String mediaType,
  ) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    final cacheKey = 'media_search:$gqlType:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    const gql = '''
      query (\$search: String, \$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(search: \$search, type: \$type, sort: POPULARITY_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'search': q, 'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
        return parsed;
      }
    } catch (_) {
      // Fallback to Jikan below
    }
    final jikan = await _fetchJikan(query: q, mediaType: gqlType);
    if (jikan.isNotEmpty) {
      await DaeriCacheService.instance.putJson(cacheKey, jikan);
      return jikan;
    }
    final stale = _decodeCachedList(
      await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
    );
    if (stale != null) {
      _lastSearchError = null;
      return stale;
    }
    return [];
  }

  List<Map<String, dynamic>> _parseAniListResponse(
    dynamic rawData,
    String gqlType,
  ) {
    final data = rawData is String ? jsonDecode(rawData) : rawData;
    final list = data?['data']?['Page']?['media'] as List<dynamic>? ?? [];
    return list
        .map<Map<String, dynamic>>((item) {
          final titleMap = item['title'] as Map<String, dynamic>? ?? {};
          final coverMap = item['coverImage'] as Map<String, dynamic>? ?? {};
          final total = gqlType == 'MANGA'
              ? item['chapters'] as int?
              : item['episodes'] as int?;
          final english = (titleMap['english'] ?? '').toString().trim();
          final romaji = (titleMap['romaji'] ?? '').toString().trim();
          final native = (titleMap['native'] ?? '').toString().trim();
          final title = english.isNotEmpty
              ? english
              : (romaji.isNotEmpty ? romaji : native);
          final genres = (item['genres'] as List<dynamic>? ?? [])
              .map((g) => g.toString())
              .take(5)
              .toList();
          final rawDesc = (item['description'] ?? '').toString();
          final cleanDesc = rawDesc
              .replaceAll(RegExp(r'<[^>]*>'), '')
              .replaceAll(RegExp(r'\n{3,}'), '\n\n')
              .trim();
          final avgScore = item['averageScore'];
          final score = avgScore is num ? (avgScore / 10.0) : null;
          return {
            'id': item['id'] as int?,
            'title': title,
            'total': total,
            'coverUrl': (coverMap['large'] ?? coverMap['medium'] ?? '')
                .toString(),
            'description': cleanDesc,
            'genres': genres,
            'year': item['seasonYear'] as int?,
            'score': score,
          };
        })
        .where((m) => (m['title'] as String).isNotEmpty)
        .toList();
  }

  Future<List<Map<String, dynamic>>> _fetchJikan({
    String? query,
    required String mediaType,
  }) async {
    final isManga = mediaType == 'MANGA';
    final path = query == null
        ? (isManga ? 'top/manga' : 'top/anime')
        : (isManga ? 'manga' : 'anime');
    try {
      final resp = await _dio.get(
        'https://api.jikan.moe/v4/$path',
        queryParameters: {'q': ?query, 'limit': 10},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['data'] as List<dynamic>? ?? [];
      return list
          .map<Map<String, dynamic>>((item) {
            final images = item['images'] as Map<String, dynamic>? ?? {};
            final jpg = images['jpg'] as Map<String, dynamic>? ?? {};
            final coverUrl = (jpg['large_image_url'] ?? jpg['image_url'] ?? '')
                .toString();
            final title = (item['title_english'] ?? item['title'] ?? '')
                .toString()
                .trim();
            final total = isManga
                ? item['chapters'] as int?
                : item['episodes'] as int?;
            final genres = (item['genres'] as List<dynamic>? ?? [])
                .map((g) => (g['name'] ?? '').toString())
                .where((s) => s.isNotEmpty)
                .take(5)
                .toList();
            final score = item['score'] is num
                ? (item['score'] as num).toDouble()
                : null;
            return {
              'id': item['mal_id'] as int?,
              'title': title,
              'total': total,
              'coverUrl': coverUrl,
              'description': (item['synopsis'] ?? '').toString().trim(),
              'genres': genres,
              'year': item['year'] as int?,
              'score': score,
            };
          })
          .where((m) => (m['title'] as String).isNotEmpty)
          .toList();
    } catch (_) {
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search iTunes public API for Film metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchMovies(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final cacheKey = 'media_movie:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    try {
      final resp = await _dio.get(
        'https://itunes.apple.com/search',
        queryParameters: {
          'term': q,
          'media': 'movie',
          'entity': 'movie',
          'limit': 8,
        },
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['results'] as List<dynamic>? ?? [];
      final parsed = list.map<Map<String, dynamic>>((item) {
        final rawArt = (item['artworkUrl100'] ?? '').toString();
        final coverUrl = rawArt.replaceAll('100x100bb', '600x600bb');
        final millis = item['trackTimeMillis'] as int?;
        final mins = millis != null ? (millis / 60000).round() : null;
        final releaseRaw = (item['releaseDate'] ?? '').toString();
        final year = releaseRaw.length >= 4
            ? int.tryParse(releaseRaw.substring(0, 4))
            : null;
        final genre = (item['primaryGenreName'] ?? '').toString().trim();
        final desc = (item['longDescription'] ?? item['shortDescription'] ?? '')
            .toString()
            .trim();
        final director = (item['artistName'] ?? '').toString().trim();
        return {
          'id': null,
          'title': (item['trackName'] ?? '').toString(),
          'total': mins,
          'coverUrl': coverUrl,
          'description': desc,
          'genres': genre.isNotEmpty ? [genre] : <String>[],
          'year': year,
          'creator': director,
        };
      }).toList();
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
      }
      return parsed;
    } catch (_) {
      final stale = _decodeCachedList(
        await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
      );
      if (stale != null) return stale;
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search Open Library public API for Book metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchBooks(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final cacheKey = 'media_book:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    try {
      final resp = await _dio.get(
        'https://openlibrary.org/search.json',
        queryParameters: {'q': q, 'limit': 8},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['docs'] as List<dynamic>? ?? [];
      final parsed = list.map<Map<String, dynamic>>((item) {
        final coverId = item['cover_i'];
        final coverUrl = coverId != null
            ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
            : '';
        final pages = item['number_of_pages_median'] as int?;
        final authors = (item['author_name'] as List<dynamic>? ?? [])
            .map((a) => a.toString())
            .take(2)
            .join(', ');
        final subjects = (item['subject'] as List<dynamic>? ?? [])
            .map((s) => s.toString())
            .take(4)
            .toList();
        return {
          'id': null,
          'title': (item['title'] ?? '').toString(),
          'total': pages,
          'coverUrl': coverUrl,
          'description': '',
          'genres': subjects,
          'year': item['first_publish_year'] as int?,
          'creator': authors,
        };
      }).toList();
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
      }
      return parsed;
    } catch (_) {
      final stale = _decodeCachedList(
        await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
      );
      if (stale != null) return stale;
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Fetch rich metadata (synopsis, genres, year, score, creator) for detail page
  Future<Map<String, dynamic>?> fetchMediaDetails({
    int? id,
    required String title,
    required String type,
  }) async {
    final cacheKey = 'media_detail:$type:${id ?? title.toLowerCase()}';
    if (_detailsCache.containsKey(cacheKey)) {
      return _detailsCache[cacheKey];
    }
    final diskCached = await DaeriCacheService.instance.getJson(
      cacheKey,
      ttl: const Duration(days: 7),
    );
    if (diskCached is Map<String, dynamic>) {
      _detailsCache[cacheKey] = diskCached;
      return diskCached;
    }

    Map<String, dynamic>? result;
    if (type == 'anime' || type == 'manga') {
      final gqlType = type.toUpperCase();
      if (id != null) {
        const gql = '''
          query (\$id: Int, \$type: MediaType) {
            Media(id: \$id, type: \$type) {
              id
              title { romaji english native }
              episodes
              chapters
              seasonYear
              averageScore
              genres
              description(asHtml: false)
              coverImage { large medium }
            }
          }
        ''';
        try {
          final resp = await _dio.post(
            'https://graphql.anilist.co',
            data: {
              'query': gql,
              'variables': {'id': id, 'type': gqlType},
            },
            options: Options(headers: {'Content-Type': 'application/json'}),
          );
          final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
          final item = data?['data']?['Media'] as Map<String, dynamic>?;
          if (item != null) {
            final parsed = _parseAniListResponse({
              'data': {
                'Page': {
                  'media': [item],
                },
              },
            }, gqlType);
            if (parsed.isNotEmpty) result = parsed.first;
          }
        } catch (_) {}
      }
      if (result == null && title.trim().isNotEmpty) {
        final list = await searchAniList(title, type);
        if (list.isNotEmpty) result = list.first;
      }
    } else if (type == 'film') {
      final list = await searchMovies(title);
      if (list.isNotEmpty) result = list.first;
    } else {
      final list = await searchBooks(title);
      if (list.isNotEmpty) result = list.first;
    }

    if (result != null) {
      _detailsCache[cacheKey] = result;
      await DaeriCacheService.instance.putJson(cacheKey, result);
      return result;
    }
    final stale = await DaeriCacheService.instance.getJson(
      cacheKey,
      allowStale: true,
    );
    if (stale is Map<String, dynamic>) {
      _detailsCache[cacheKey] = stale;
      return stale;
    }
    return null;
  }
}

