import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import 'media_storage.dart';
import 'platform_helper.dart';

/// Metadata for a single local media asset referenced inside a sync snapshot.
class SyncMediaRef {
  const SyncMediaRef({
    required this.hash,
    required this.shortHash,
    required this.extension,
    required this.kind,
    required this.sizeBytes,
    required this.localPath,
    this.remoteFileId,
  });

  final String hash;
  final String shortHash;
  final String extension;
  final MediaKind kind;
  final int sizeBytes;
  final String localPath;
  final String? remoteFileId;

  /// Canonical cross-platform filename (`<shortHash><ext>`).
  String get canonicalFileName => '$shortHash$extension';

  Map<String, dynamic> toManifestJson({String? fileId}) => {
        if (fileId != null || remoteFileId != null)
          'fileId': fileId ?? remoteFileId,
        'hash': hash,
        'ext': extension,
        'kind': kind.key,
        'size': sizeBytes,
      };
}

/// Complete portable snapshot of Daeri's SQLite DB, syncable SharedPreferences,
/// and content-addressed media references.
class SyncSnapshotBundle {
  const SyncSnapshotBundle({
    required this.schemaVersion,
    required this.createdAtMs,
    required this.dbBytes,
    required this.dbSha256,
    required this.prefsJsonBytes,
    required this.prefsSha256,
    required this.originalPathToMediaKey,
    required this.mediaRefs,
  });

  final int schemaVersion;
  final int createdAtMs;
  final Uint8List dbBytes;
  final String dbSha256;
  final Uint8List prefsJsonBytes;
  final String prefsSha256;

  /// Maps every referenced local path stored in `daeri.db` to its canonical
  /// `<shortHash><ext>` key so another OS can remap paths deterministically.
  final Map<String, String> originalPathToMediaKey;

  /// Deduplicated list of referenced local media files keyed by `shortHash`.
  final List<SyncMediaRef> mediaRefs;
}

/// Shared snapshot engine used by both manual `.zip` backups ([BackupService])
/// and Phase 4 Google Drive Auto-Sync.
class SyncSnapshotBuilder {
  SyncSnapshotBuilder._();

  static const int currentSchemaVersion = 20;
  static const String sqliteHeader = 'SQLite format 3\u0000';

  /// Key prefixes in `SharedPreferences` that belong strictly to the current
  /// device and must not overwrite another device during cloud sync/restore.
  static const List<String> _deviceLocalPrefPrefixes = [
    'desktop_window_',
    'sync_local_',
    'sync_oauth_',
  ];

  static bool isDeviceLocalPrefKey(String key) {
    for (final prefix in _deviceLocalPrefPrefixes) {
      if (key.startsWith(prefix)) return true;
    }
    return false;
  }

  static bool isValidSqliteBytes(List<int> bytes) {
    if (bytes.length < 16) return false;
    return utf8.decode(bytes.sublist(0, 16), allowMalformed: true) ==
        sqliteHeader;
  }

  static Uint8List gzipCompress(List<int> raw) =>
      Uint8List.fromList(gzip.encode(raw));

  static Uint8List gzipDecompress(List<int> compressed) =>
      Uint8List.fromList(gzip.decode(compressed));

  static String sha256Hex(List<int> bytes) => sha256.convert(bytes).toString();

  /// Flushes SQLite WAL (if active) and reads the consistent `daeri.db` bytes.
  static Future<Uint8List> checkpointAndReadDbBytes({
    Database? dbOverride,
    File? dbFileOverride,
  }) async {
    if (dbOverride != null) {
      try {
        await dbOverride.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      } catch (_) {}
    } else if (dbFileOverride == null) {
      final db = await DatabaseHelper().database;
      try {
        await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
      } catch (_) {}
    }

    final File dbFile;
    if (dbFileOverride != null) {
      dbFile = dbFileOverride;
    } else {
      final dbDir = await PlatformHelper.resolveDatabaseDirectory();
      dbFile = File(p.join(dbDir, 'daeri.db'));
    }
    if (!dbFile.existsSync()) {
      throw Exception('database file not found');
    }
    return dbFile.readAsBytes();
  }

  /// Dumps `SharedPreferences` losslessly, optionally skipping device-local keys.
  static Future<Map<String, Map<String, dynamic>>> exportPrefsMap({
    SharedPreferences? prefsOverride,
    bool includeDeviceLocal = false,
  }) async {
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    final prefsMap = <String, Map<String, dynamic>>{};
    final keys = prefs.getKeys().toList()..sort();
    for (final key in keys) {
      if (!includeDeviceLocal && isDeviceLocalPrefKey(key)) continue;
      final val = prefs.get(key);
      if (val is bool) {
        prefsMap[key] = {'t': 'bool', 'v': val};
      } else if (val is int) {
        prefsMap[key] = {'t': 'int', 'v': val};
      } else if (val is double) {
        prefsMap[key] = {'t': 'double', 'v': val};
      } else if (val is String) {
        prefsMap[key] = {'t': 'string', 'v': val};
      } else if (val is List<String>) {
        prefsMap[key] = {'t': 'stringList', 'v': val};
      }
    }
    return prefsMap;
  }

  /// Applies a dumped `SharedPreferences` map, preserving device-local keys
  /// (window bounds, OAuth tokens, per-device Wi-Fi sync toggles) by default.
  static Future<void> importPrefsMap(
    Map<String, dynamic> rawPrefs, {
    SharedPreferences? prefsOverride,
    bool preserveDeviceLocal = true,
  }) async {
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    if (preserveDeviceLocal) {
      final existingKeys = prefs.getKeys().toList();
      for (final key in existingKeys) {
        if (!isDeviceLocalPrefKey(key)) {
          await prefs.remove(key);
        }
      }
    } else {
      await prefs.clear();
    }

    for (final entry in rawPrefs.entries) {
      if (preserveDeviceLocal && isDeviceLocalPrefKey(entry.key)) continue;
      final item = entry.value;
      if (item is! Map<String, dynamic>) continue;
      final type = item['t'];
      final val = item['v'];
      if (type == 'bool' && val is bool) {
        await prefs.setBool(entry.key, val);
      } else if (type == 'int' && val is int) {
        await prefs.setInt(entry.key, val);
      } else if (type == 'double' && val is num) {
        await prefs.setDouble(entry.key, val.toDouble());
      } else if (type == 'string' && val is String) {
        await prefs.setString(entry.key, val);
      } else if (type == 'stringList' && val is List) {
        await prefs.setStringList(
          entry.key,
          val.map((e) => e.toString()).toList(),
        );
      }
    }
  }

  static void _addPathOrJsonList(Set<String> paths, String? raw) {
    if (raw == null || raw.isEmpty) return;
    if (raw.startsWith('[')) {
      try {
        final list = List<String>.from(jsonDecode(raw));
        for (final item in list) {
          if (item.isNotEmpty && !item.startsWith('http')) {
            paths.add(item);
          }
        }
      } catch (_) {}
      return;
    }
    if (!raw.startsWith('http')) {
      paths.add(raw);
    }
  }

  static ({String? value, bool changed}) _remapSingleOrJsonList(
    String? raw,
    Map<String, String> remap,
  ) {
    if (raw == null || raw.isEmpty) return (value: raw, changed: false);
    if (raw.startsWith('[')) {
      try {
        final list = List<String>.from(jsonDecode(raw));
        var changed = false;
        final mapped = list.map((path) {
          final next = remap[path];
          if (next != null && next != path) {
            changed = true;
            return next;
          }
          return path;
        }).toList();
        return (value: changed ? jsonEncode(mapped) : raw, changed: changed);
      } catch (_) {
        return (value: raw, changed: false);
      }
    }
    final next = remap[raw];
    if (next != null && next != raw) {
      return (value: next, changed: true);
    }
    return (value: raw, changed: false);
  }

  static Future<Set<String>> _tableColumns(Database db, String table) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    return {
      for (final row in info)
        if (row['name'] != null) row['name'].toString(),
    };
  }

  /// Collects every local file path referenced across all SQLite tables.
  static Future<Set<String>> collectReferencedMediaPaths(Database db) async {
    final paths = <String>{};

    Future<void> collectFromMediaTable(String table) async {
      final cols = await _tableColumns(db, table);
      final targetCols = [
        'image_path',
        'video_paths',
        'voice_note_path',
        'song_preview_url',
        'song_artwork_url',
      ].where(cols.contains).toList();
      if (targetCols.isEmpty) return;
      final rows = await db.query(table, columns: targetCols);
      for (final row in rows) {
        for (final col in targetCols) {
          _addPathOrJsonList(paths, row[col] as String?);
        }
      }
    }

    await collectFromMediaTable('entries');
    await collectFromMediaTable('entry_replies');

    final media = await db.query('media_entries', columns: ['cover_url']);
    for (final row in media) {
      _addPathOrJsonList(paths, row['cover_url'] as String?);
    }

    final settingsRows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['avatar_image_path'],
    );
    for (final row in settingsRows) {
      _addPathOrJsonList(paths, row['value'] as String?);
    }

    try {
      final rollcallRows = await db.query('rollcalls');
      for (final row in rollcallRows) {
        _addPathOrJsonList(paths, row['photo_path'] as String?);
        _addPathOrJsonList(paths, row['photo_paths'] as String?);
        _addPathOrJsonList(paths, row['selfie_path'] as String?);
      }
    } catch (_) {}

    try {
      final albumRows = await db.query(
        'daet_albums',
        columns: ['cover_image_path'],
      );
      for (final row in albumRows) {
        _addPathOrJsonList(paths, row['cover_image_path'] as String?);
      }
    } catch (_) {}

    return paths;
  }

  /// Rewrites all referenced local file paths inside [db] using [remap].
  /// Covers single paths and JSON path lists across entries, replies, media
  /// covers, profile avatar, weekly rollcalls, and scrapbook album covers.
  static Future<void> remapDbPaths(
    Database db,
    Map<String, String> remap,
  ) async {
    if (remap.isEmpty) return;

    Future<void> remapMediaTable(String table) async {
      final cols = await _tableColumns(db, table);
      final targetCols = [
        'image_path',
        'video_paths',
        'voice_note_path',
        'song_preview_url',
        'song_artwork_url',
      ].where(cols.contains).toList();
      if (targetCols.isEmpty) return;
      final rows = await db.query(table, columns: ['id', ...targetCols]);
      for (final row in rows) {
        final updates = <String, Object?>{};
        for (final col in targetCols) {
          final res = _remapSingleOrJsonList(row[col] as String?, remap);
          if (res.changed) updates[col] = res.value;
        }
        if (updates.isNotEmpty) {
          await db.update(
            table,
            updates,
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    }

    await remapMediaTable('entries');
    await remapMediaTable('entry_replies');

    final media = await db.query(
      'media_entries',
      columns: ['id', 'cover_url'],
    );
    for (final row in media) {
      final cover = _remapSingleOrJsonList(row['cover_url'] as String?, remap);
      if (cover.changed) {
        await db.update(
          'media_entries',
          {'cover_url': cover.value},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }

    final settingsRows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['avatar_image_path'],
    );
    for (final row in settingsRows) {
      final val = _remapSingleOrJsonList(row['value'] as String?, remap);
      if (val.changed) {
        await db.update(
          'settings',
          {'value': val.value},
          where: 'key = ?',
          whereArgs: ['avatar_image_path'],
        );
      }
    }

    try {
      final rollcalls = await db.query('rollcalls');
      for (final row in rollcalls) {
        final updates = <String, Object?>{};
        final photo = _remapSingleOrJsonList(
          row['photo_path'] as String?,
          remap,
        );
        if (photo.changed) updates['photo_path'] = photo.value;
        final photoList = _remapSingleOrJsonList(
          row['photo_paths'] as String?,
          remap,
        );
        if (photoList.changed) updates['photo_paths'] = photoList.value;
        final selfie = _remapSingleOrJsonList(
          row['selfie_path'] as String?,
          remap,
        );
        if (selfie.changed) updates['selfie_path'] = selfie.value;
        if (updates.isNotEmpty) {
          await db.update(
            'rollcalls',
            updates,
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    } catch (_) {}

    try {
      final albums = await db.query(
        'daet_albums',
        columns: ['id', 'cover_image_path'],
      );
      for (final row in albums) {
        final cover = _remapSingleOrJsonList(
          row['cover_image_path'] as String?,
          remap,
        );
        if (cover.changed) {
          await db.update(
            'daet_albums',
            {'cover_image_path': cover.value},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    } catch (_) {}
  }

  /// Builds a complete cloud-sync snapshot bundle with SHA-256 checksums and
  /// deduplicated content-addressed media references.
  static Future<SyncSnapshotBundle> buildSyncSnapshot({
    Database? dbOverride,
    File? dbFileOverride,
    SharedPreferences? prefsOverride,
  }) async {
    final db = dbOverride ?? await DatabaseHelper().database;
    final dbBytes = await checkpointAndReadDbBytes(
      dbOverride: db,
      dbFileOverride: dbFileOverride,
    );
    final dbHash = sha256Hex(dbBytes);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final prefsMap = await exportPrefsMap(
      prefsOverride: prefsOverride,
      includeDeviceLocal: false,
    );
    final prefsJsonBytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'version': 1,
          'schemaVersion': currentSchemaVersion,
          'createdAtMs': nowMs,
          'prefs': prefsMap,
        }),
      ),
    );
    final prefsHash = sha256Hex(prefsJsonBytes);

    final referencedPaths = await collectReferencedMediaPaths(db);
    final originalPathToMediaKey = <String, String>{};
    final mediaByShortHash = <String, SyncMediaRef>{};

    for (final origPath in referencedPaths) {
      final file = File(origPath);
      if (!file.existsSync()) continue;
      final fullHash = await MediaStorage.computeFileSha256(file);
      final short = MediaStorage.shortHash(fullHash);
      final rawExt = p.extension(origPath).toLowerCase();
      final ext = rawExt.isEmpty ? '.bin' : rawExt;
      final canonicalName = '$short$ext';
      originalPathToMediaKey[origPath] = canonicalName;

      if (!mediaByShortHash.containsKey(short)) {
        final stat = await file.stat();
        mediaByShortHash[short] = SyncMediaRef(
          hash: fullHash,
          shortHash: short,
          extension: ext,
          kind: MediaStorage.classifyExtension(ext),
          sizeBytes: stat.size,
          localPath: origPath,
        );
      }
    }

    return SyncSnapshotBundle(
      schemaVersion: currentSchemaVersion,
      createdAtMs: nowMs,
      dbBytes: dbBytes,
      dbSha256: dbHash,
      prefsJsonBytes: prefsJsonBytes,
      prefsSha256: prefsHash,
      originalPathToMediaKey: originalPathToMediaKey,
      mediaRefs: mediaByShortHash.values.toList(),
    );
  }

  /// Translates a snapshot's `originalPath -> canonicalFileName` map (from
  /// another device/OS) into `originalPath -> localCanonicalPath` for this OS.
  static Future<Map<String, String>> buildLocalRemapForMediaKeys(
    Map<String, String> originalPathToMediaKey, {
    Directory? baseDirOverride,
  }) async {
    final mediaDir = await MediaStorage.resolveMediaDirectory(
      baseDirOverride: baseDirOverride,
    );
    final remap = <String, String>{};
    for (final entry in originalPathToMediaKey.entries) {
      final fileName = p.basename(entry.value);
      if (fileName.isEmpty) continue;
      remap[entry.key] = p.join(mediaDir.path, fileName);
    }
    return remap;
  }
}
