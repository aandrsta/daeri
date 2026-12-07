import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

typedef CacheDirResolver = Future<Directory> Function();
typedef ByteFetcher = Future<List<int>?> Function(String url);

/// Lightweight, offline-first disk + memory cache for remote images and JSON
/// API responses (AniList / Jikan / iTunes / OpenLibrary).
///
/// - Zero extra package bloat (uses existing `dio` + `path_provider`).
/// - Deduplicates concurrent downloads for the same URL.
/// - Auto-evicts oldest cached images when disk usage exceeds [maxImageCacheBytes]
///   or [maxImageFiles] so storage and memory remain light.
class DaeriCacheService {
  DaeriCacheService._internal([
    this._rootDirResolver,
    this._byteFetcherOverride,
  ]);

  /// Creates an isolated instance for unit tests.
  factory DaeriCacheService.forTest({
    required CacheDirResolver rootDirResolver,
    ByteFetcher? byteFetcher,
  }) =>
      DaeriCacheService._internal(rootDirResolver, byteFetcher);

  static final DaeriCacheService instance = DaeriCacheService._internal();

  static const int maxImageCacheBytes = 30 * 1024 * 1024; // 30 MB
  static const int maxImageFiles = 250;
  static const int _maxMemoryImageEntries = 120;
  static const int _maxMemoryJsonEntries = 64;

  final CacheDirResolver? _rootDirResolver;
  final ByteFetcher? _byteFetcherOverride;

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.bytes,
    ),
  );

  // Small in-memory LRU maps (insertion-ordered) for instant zero-I/O hits
  final Map<String, File> _memoryImages = {};
  final Map<String, Future<File?>> _inFlightImages = {};
  final Map<String, _CachedJsonEntry> _memoryJson = {};

  Directory? _imgDir;
  Directory? _apiDir;
  int _writesSincePrune = 0;

  Future<Directory> _resolveRoot() async {
    if (_rootDirResolver != null) return _rootDirResolver();
    return getTemporaryDirectory();
  }

  Future<Directory> _getImageDir() async {
    if (_imgDir != null && _imgDir!.existsSync()) return _imgDir!;
    final root = await _resolveRoot();
    final dir = Directory(p.join(root.path, 'daeri_img_cache'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    _imgDir = dir;
    return dir;
  }

  Future<Directory> _getApiDir() async {
    if (_apiDir != null && _apiDir!.existsSync()) return _apiDir!;
    final root = await _resolveRoot();
    final dir = Directory(p.join(root.path, 'daeri_api_cache'));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    _apiDir = dir;
    return dir;
  }

  /// Fast deterministic 64-bit FNV-1a hex hash (no external crypto package).
  static String hashKey(String input) {
    const int fnvOffset = 0xcbf29ce484222325;
    const int fnvPrime = 0x100000001b3;
    var hash = fnvOffset;
    final bytes = utf8.encode(input);
    for (final b in bytes) {
      hash ^= b;
      hash = (hash * fnvPrime) & 0x7fffffffffffffff;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static String _extensionForUrl(String url) {
    final uri = Uri.tryParse(url);
    final ext = uri != null ? p.extension(uri.path).toLowerCase() : '';
    if (ext == '.png' || ext == '.webp' || ext == '.gif' || ext == '.jpeg') {
      return ext;
    }
    return '.jpg';
  }

  /// Synchronous memory hit check to avoid widget flicker on rebuild/scroll.
  File? peekCachedImageSync(String url) {
    final cached = _memoryImages[url];
    if (cached != null && cached.existsSync()) return cached;
    return null;
  }

  void _rememberImage(String url, File file) {
    _memoryImages.remove(url);
    _memoryImages[url] = file;
    if (_memoryImages.length > _maxMemoryImageEntries) {
      _memoryImages.remove(_memoryImages.keys.first);
    }
  }

  /// Offline-first image fetch:
  /// 1. Memory LRU hit -> instant.
  /// 2. Disk hit -> instant (works 100% offline).
  /// 3. Network download -> write to disk & cache in memory.
  Future<File?> getOrFetchImage(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;

    final mem = peekCachedImageSync(trimmed);
    if (mem != null) return mem;

    final existingInFlight = _inFlightImages[trimmed];
    if (existingInFlight != null) return existingInFlight;

    final future = _resolveImage(trimmed);
    _inFlightImages[trimmed] = future;
    try {
      return await future;
    } finally {
      _inFlightImages.remove(trimmed);
    }
  }

  Future<File?> _resolveImage(String url) async {
    try {
      final dir = await _getImageDir();
      final name = '${hashKey(url)}${_extensionForUrl(url)}';
      final file = File(p.join(dir.path, name));

      if (file.existsSync() && await file.length() > 0) {
        _rememberImage(url, file);
        return file;
      }

      final bytes = await _downloadBytes(url);
      if (bytes == null || bytes.isEmpty) return null;

      final tmp = File('${file.path}.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(file.path);

      _rememberImage(url, file);
      _writesSincePrune += 1;
      if (_writesSincePrune >= 12) {
        _writesSincePrune = 0;
        // Prune asynchronously without blocking UI
        _pruneImageCache(dir);
      }
      return file;
    } catch (_) {
      return null;
    }
  }

  Future<List<int>?> _downloadBytes(String url) async {
    if (_byteFetcherOverride != null) {
      return _byteFetcherOverride(url);
    }
    try {
      final resp = await _dio.get<List<int>>(url);
      if (resp.statusCode == 200 && resp.data != null && resp.data!.isNotEmpty) {
        return resp.data;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _pruneImageCache(Directory dir) async {
    try {
      if (!dir.existsSync()) return;
      final files = <({File file, int size, DateTime modified})>[];
      var totalBytes = 0;
      await for (final entity in dir.list()) {
        if (entity is! File || entity.path.endsWith('.tmp')) continue;
        final stat = await entity.stat();
        files.add((file: entity, size: stat.size, modified: stat.modified));
        totalBytes += stat.size;
      }
      if (totalBytes <= maxImageCacheBytes && files.length <= maxImageFiles) {
        return;
      }
      // Evict oldest files first until below 80% budget
      files.sort((a, b) => a.modified.compareTo(b.modified));
      final targetBytes = (maxImageCacheBytes * 0.8).round();
      final targetCount = (maxImageFiles * 0.8).round();
      var remaining = files.length;
      for (final f in files) {
        if (totalBytes <= targetBytes && remaining <= targetCount) break;
        try {
          await f.file.delete();
          totalBytes -= f.size;
          remaining -= 1;
        } catch (_) {}
      }
    } catch (_) {}
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Offline-First JSON API Cache (Memory + Disk with TTL & Stale Fallback)
  // ───────────────────────────────────────────────────────────────────────────

  Future<dynamic> getJson(
    String key, {
    Duration ttl = const Duration(hours: 24),
    bool allowStale = false,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final mem = _memoryJson[key];
    if (mem != null) {
      final fresh = now - mem.savedAtMs <= ttl.inMilliseconds;
      if (fresh || allowStale) return mem.data;
    }

    try {
      final dir = await _getApiDir();
      final file = File(p.join(dir.path, '${hashKey(key)}.json'));
      if (!file.existsSync()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      final savedAtMs = (decoded['savedAt'] as num?)?.toInt() ?? 0;
      final data = decoded['data'];
      final fresh = now - savedAtMs <= ttl.inMilliseconds;
      if (fresh || allowStale) {
        _rememberJson(key, _CachedJsonEntry(savedAtMs: savedAtMs, data: data));
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<void> putJson(String key, dynamic data) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    _rememberJson(key, _CachedJsonEntry(savedAtMs: now, data: data));
    try {
      final dir = await _getApiDir();
      final file = File(p.join(dir.path, '${hashKey(key)}.json'));
      await file.writeAsString(
        jsonEncode({'savedAt': now, 'data': data}),
        flush: true,
      );
    } catch (_) {}
  }

  void _rememberJson(String key, _CachedJsonEntry entry) {
    _memoryJson.remove(key);
    _memoryJson[key] = entry;
    if (_memoryJson.length > _maxMemoryJsonEntries) {
      _memoryJson.remove(_memoryJson.keys.first);
    }
  }

  /// Clears all cached images and API responses (useful in settings or tests).
  Future<void> clearAll() async {
    _memoryImages.clear();
    _memoryJson.clear();
    try {
      final imgDir = await _getImageDir();
      if (imgDir.existsSync()) await imgDir.delete(recursive: true);
    } catch (_) {}
    try {
      final apiDir = await _getApiDir();
      if (apiDir.existsSync()) await apiDir.delete(recursive: true);
    } catch (_) {}
    _imgDir = null;
    _apiDir = null;
  }
}

class _CachedJsonEntry {
  const _CachedJsonEntry({required this.savedAtMs, required this.data});
  final int savedAtMs;
  final dynamic data;
}
