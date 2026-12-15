import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../utils/media_storage.dart';
import '../utils/platform_helper.dart';
import '../utils/sync_snapshot_builder.dart';
import '../utils/video_compressor.dart';
import 'drive_sync_client.dart';
import 'google_auth_service.dart';
import 'sync_models.dart';

typedef UnmeteredNetworkChecker = Future<bool> Function();
typedef LocalReloadCallback = Future<void> Function();

/// Core Smart Snapshot + Incremental Media sync engine backed by Google Drive
/// `appDataFolder`.
///
/// - DB (`.db.gz`) and syncable `SharedPreferences` sync immediately even over
///   mobile data.
/// - Referenced photos, voice notes, and videos are content-addressed by
///   SHA-256 and uploaded once; uploads/downloads respect `wifiOnly`,
///   `mediaQuality` (`balanced` vs `original` for videos), and `videoOnDemand`.
class SyncEngine {
  SyncEngine({
    required this._auth,
    required this._drive,
    UnmeteredNetworkChecker? isUnmeteredNetwork,
    this._mediaBaseDirOverride,
    this._dbFileOverride,
    this._dbOverride,
    this._prefsOverride,
  }) : _isUnmeteredNetwork =
            isUnmeteredNetwork ?? _defaultUnmeteredNetworkCheck;

  static const _kDeviceId = 'sync_local_device_id';
  static const _kLastRevision = 'sync_local_last_revision';
  static const _kLastDbSha256 = 'sync_local_last_db_sha256';
  static const _kLastPrefsSha256 = 'sync_local_last_prefs_sha256';
  static const _kDirty = 'sync_local_dirty';
  static const _kDirtyAtMs = 'sync_local_dirty_at_ms';
  static const _kLastSyncedMs = 'sync_local_last_synced_ms';
  static const _kUploadQueue = 'sync_local_upload_queue';
  static const _kCachedManifest = 'sync_local_cached_manifest';

  static const int _keepRevisionCount = 3;

  final SyncAuthProvider _auth;
  final CloudDriveClient _drive;
  final UnmeteredNetworkChecker _isUnmeteredNetwork;
  final Directory? _mediaBaseDirOverride;
  final File? _dbFileOverride;
  final Database? _dbOverride;
  final SharedPreferences? _prefsOverride;

  bool _running = false;

  Future<SharedPreferences> _prefs() async =>
      _prefsOverride ?? await SharedPreferences.getInstance();

  static Future<bool> _defaultUnmeteredNetworkCheck() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.contains(ConnectivityResult.wifi) ||
          results.contains(ConnectivityResult.ethernet)) {
        return true;
      }
      if (PlatformHelper.isDesktop &&
          !results.contains(ConnectivityResult.none)) {
        return true;
      }
      return false;
    } catch (_) {
      return PlatformHelper.isDesktop;
    }
  }

  Future<String> getOrCreateDeviceId() async {
    final prefs = await _prefs();
    final existing = prefs.getString(_kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final prefix = PlatformHelper.isWindows
        ? 'win'
        : PlatformHelper.isAndroid
            ? 'and'
            : 'dev';
    final fresh = '$prefix-${const Uuid().v4().substring(0, 8)}';
    await prefs.setString(_kDeviceId, fresh);
    return fresh;
  }

  String get deviceDisplayName {
    if (PlatformHelper.isWindows) return 'windows desktop';
    if (PlatformHelper.isAndroid) return 'android phone';
    if (PlatformHelper.isIOS) return 'iphone';
    return 'daeri device';
  }

  Future<int> getLastRevision() async =>
      (await _prefs()).getInt(_kLastRevision) ?? 0;

  Future<bool> isLocalDirty() async =>
      (await _prefs()).getBool(_kDirty) ?? false;

  Future<int?> getLastSyncedAtMs() async {
    final v = (await _prefs()).getInt(_kLastSyncedMs);
    return (v != null && v > 0) ? v : null;
  }

  Future<void> markLocalDirty() async {
    final prefs = await _prefs();
    await prefs.setBool(_kDirty, true);
    await prefs.setInt(_kDirtyAtMs, DateTime.now().millisecondsSinceEpoch);
  }

  Future<List<PendingMediaUpload>> loadUploadQueue() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_kUploadQueue);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .whereType<Map>()
          .map((e) => PendingMediaUpload.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveUploadQueue(List<PendingMediaUpload> items) async {
    final prefs = await _prefs();
    await prefs.setString(
      _kUploadQueue,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<SyncManifest?> loadCachedManifest() async {
    final prefs = await _prefs();
    final raw = prefs.getString(_kCachedManifest);
    if (raw == null || raw.isEmpty) return null;
    try {
      return SyncManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheManifest(SyncManifest manifest) async {
    final prefs = await _prefs();
    await prefs.setString(_kCachedManifest, jsonEncode(manifest.toJson()));
  }

  /// Counts remote media files referenced in the cached manifest that are not
  /// yet present locally (excluding on-demand videos when [videoOnDemand] is on).
  Future<int> countMissingLocalMedia({required bool videoOnDemand}) async {
    final manifest = await loadCachedManifest();
    if (manifest == null) return 0;
    final mediaDir = await MediaStorage.resolveMediaDirectory(
      baseDirOverride: _mediaBaseDirOverride,
    );
    var missing = 0;
    for (final entry in manifest.media.entries) {
      if (videoOnDemand && entry.value.kind == MediaKind.video) continue;
      final file = File(p.join(mediaDir.path, '${entry.key}${entry.value.ext}'));
      if (!file.existsSync()) missing++;
    }
    return missing;
  }

  /// Main sync entrypoint. Safe against concurrent re-entrancy.
  Future<SyncCycleResult> syncNow({
    required SyncMediaQuality mediaQuality,
    required bool wifiOnly,
    required bool videoOnDemand,
    bool forceMedia = false,
    LocalReloadCallback? onLocalDataReplaced,
  }) async {
    if (!_auth.isSignedIn) {
      return const SyncCycleResult(
        outcome: SyncOutcome.skippedDisconnected,
        message: 'google account not connected',
      );
    }
    if (_running) {
      return const SyncCycleResult(
        outcome: SyncOutcome.upToDate,
        message: 'sync already in progress',
      );
    }
    _running = true;
    try {
      final prefs = await _prefs();
      final localRev = prefs.getInt(_kLastRevision) ?? 0;
      var localDirty = prefs.getBool(_kDirty) ?? false;
      final localDirtyAtMs = prefs.getInt(_kDirtyAtMs) ?? 0;

      // Verify whether `localDirty` reflects a real DB/prefs mutation or was
      // merely triggered by a read-only provider reload (e.g. `loadEntries()`).
      if (localDirty) {
        final lastDbSha = prefs.getString(_kLastDbSha256);
        final lastPrefsSha = prefs.getString(_kLastPrefsSha256);
        if (lastDbSha != null && lastPrefsSha != null) {
          try {
            final currentHashes = await _computeCurrentContentHashes(prefs);
            if (currentHashes.dbSha256 == lastDbSha &&
                currentHashes.prefsSha256 == lastPrefsSha) {
              localDirty = false;
              await prefs.setBool(_kDirty, false);
            }
          } catch (_) {}
        }
      }

      final remotePair = await _drive.fetchManifest();
      final remote = remotePair?.manifest;
      final remoteManifestId = remotePair?.fileId;

      if (remote != null) {
        await _cacheManifest(remote);
      }

      // ── Case C: Conflict (both sides changed independently while offline) ─
      if (remote != null && remote.revision > localRev && localDirty) {
        return SyncCycleResult(
          outcome: SyncOutcome.conflict,
          message: 'changes detected on both devices',
          conflict: SyncConflictInfo(
            localRevision: localRev,
            localDirtyAtMs: localDirtyAtMs,
            remoteManifest: remote,
          ),
        );
      }

      // ── Case A: Pull remote snapshot (remote newer & local clean) ─────────
      if (remote != null && remote.revision > localRev && !localDirty) {
        return await _pullRemote(
          remote: remote,
          wifiOnly: wifiOnly,
          videoOnDemand: videoOnDemand,
          forceMedia: forceMedia,
          onLocalDataReplaced: onLocalDataReplaced,
        );
      }

      // ── Case B: Push local snapshot (initial upload or local changes) ─────
      if (remote == null || localDirty) {
        return await _pushLocal(
          existingRemote: remote,
          existingManifestFileId: remoteManifestId,
          targetRevision: (remote?.revision ?? 0) + 1,
          mediaQuality: mediaQuality,
          wifiOnly: wifiOnly,
          forceMedia: forceMedia,
        );
      }

      // ── Already on latest DB revision — flush any pending media transfers ─
      final mediaStats = await _flushPendingMedia(
        manifest: remote,
        manifestFileId: remoteManifestId,
        mediaQuality: mediaQuality,
        wifiOnly: wifiOnly,
        videoOnDemand: videoOnDemand,
        forceMedia: forceMedia,
      );
      await prefs.setInt(
        _kLastSyncedMs,
        DateTime.now().millisecondsSinceEpoch,
      );

      return SyncCycleResult(
        outcome: SyncOutcome.upToDate,
        message: mediaStats.deferred > 0
            ? 'text synced · ${mediaStats.deferred} media waiting for wi-fi'
            : 'everything up to date',
        uploadedMediaCount: mediaStats.uploaded,
        downloadedMediaCount: mediaStats.downloaded,
        deferredMediaCount: mediaStats.deferred,
      );
    } catch (e) {
      return SyncCycleResult(
        outcome: SyncOutcome.error,
        message: 'sync failed: ${e.toString().toLowerCase()}',
      );
    } finally {
      _running = false;
    }
  }

  /// Resolves a detected conflict by keeping this device's data as the new
  /// authoritative cloud revision (`remote.revision + 1`).
  Future<SyncCycleResult> resolveConflictKeepLocal({
    required SyncConflictInfo conflict,
    required SyncMediaQuality mediaQuality,
    required bool wifiOnly,
    bool forceMedia = false,
  }) async {
    if (_running) {
      return const SyncCycleResult(outcome: SyncOutcome.upToDate);
    }
    _running = true;
    try {
      final remotePair = await _drive.fetchManifest();
      return await _pushLocal(
        existingRemote: remotePair?.manifest ?? conflict.remoteManifest,
        existingManifestFileId: remotePair?.fileId,
        targetRevision:
            (remotePair?.manifest.revision ?? conflict.remoteManifest.revision) +
                1,
        mediaQuality: mediaQuality,
        wifiOnly: wifiOnly,
        forceMedia: forceMedia,
      );
    } catch (e) {
      return SyncCycleResult(
        outcome: SyncOutcome.error,
        message: 'conflict push failed: ${e.toString().toLowerCase()}',
      );
    } finally {
      _running = false;
    }
  }

  /// Resolves a detected conflict by saving a local safety DB copy and pulling
  /// the cloud revision.
  Future<SyncCycleResult> resolveConflictUseCloud({
    required SyncConflictInfo conflict,
    required bool wifiOnly,
    required bool videoOnDemand,
    bool forceMedia = false,
    LocalReloadCallback? onLocalDataReplaced,
  }) async {
    if (_running) {
      return const SyncCycleResult(outcome: SyncOutcome.upToDate);
    }
    _running = true;
    try {
      final remotePair = await _drive.fetchManifest();
      final remote = remotePair?.manifest ?? conflict.remoteManifest;
      return await _pullRemote(
        remote: remote,
        wifiOnly: wifiOnly,
        videoOnDemand: videoOnDemand,
        forceMedia: forceMedia,
        onLocalDataReplaced: onLocalDataReplaced,
      );
    } catch (e) {
      return SyncCycleResult(
        outcome: SyncOutcome.error,
        message: 'conflict pull failed: ${e.toString().toLowerCase()}',
      );
    } finally {
      _running = false;
    }
  }

  /// Downloads a single media file on demand (e.g. a video deferred by
  /// `syncVideoOnDemand`) into `daeri_media/` when the user taps play.
  Future<bool> ensureMediaFileDownloaded(String localPath) async {
    final target = File(localPath);
    if (target.existsSync()) return true;
    if (!_auth.isSignedIn) return false;

    final manifest = await loadCachedManifest() ??
        (await _drive.fetchManifest())?.manifest;
    if (manifest == null) return false;

    final shortHash = p.basenameWithoutExtension(localPath);
    final entry = manifest.media[shortHash];
    if (entry == null || entry.fileId.isEmpty) return false;

    await _drive.downloadToFile(entry.fileId, target);
    return target.existsSync();
  }

  // ── Internal Push / Pull / Media Queue ────────────────────────────────────

  Future<SyncCycleResult> _pushLocal({
    required SyncManifest? existingRemote,
    required String? existingManifestFileId,
    required int targetRevision,
    required SyncMediaQuality mediaQuality,
    required bool wifiOnly,
    required bool forceMedia,
  }) async {
    final prefs = await _prefs();
    final deviceId = await getOrCreateDeviceId();

    final bundle = await SyncSnapshotBuilder.buildSyncSnapshot(
      dbOverride: _dbOverride,
      dbFileOverride: _dbFileOverride,
      prefsOverride: prefs,
    );

    final compressedDb = SyncSnapshotBuilder.gzipCompress(bundle.dbBytes);
    final dbFileId = await _drive.uploadBytes(
      name: 'db_rev_$targetRevision.db.gz',
      bytes: compressedDb,
      mimeType: 'application/gzip',
      appProperties: {
        'daeriType': 'db',
        'revision': '$targetRevision',
      },
    );

    final prefsFileId = await _drive.uploadBytes(
      name: 'prefs_rev_$targetRevision.json',
      bytes: bundle.prefsJsonBytes,
      mimeType: 'application/json',
      appProperties: {
        'daeriType': 'prefs',
        'revision': '$targetRevision',
      },
    );

    // Preserve all already-uploaded media entries and enqueue any new local media.
    final mergedMedia = Map<String, RemoteMediaEntry>.from(
      existingRemote?.media ?? const {},
    );
    final queue = List<PendingMediaUpload>.from(await loadUploadQueue());
    final queuedHashes = queue.map((q) => q.shortHash).toSet();

    for (final ref in bundle.mediaRefs) {
      if (!mergedMedia.containsKey(ref.shortHash) &&
          !queuedHashes.contains(ref.shortHash)) {
        queue.add(
          PendingMediaUpload(
            shortHash: ref.shortHash,
            localPath: ref.localPath,
            ext: ref.extension,
            kind: ref.kind,
            enqueuedAtMs: bundle.createdAtMs,
          ),
        );
        queuedHashes.add(ref.shortHash);
      }
    }
    await _saveUploadQueue(queue);

    var manifest = SyncManifest(
      schemaVersion: bundle.schemaVersion,
      revision: targetRevision,
      updatedAtMs: bundle.createdAtMs,
      deviceId: deviceId,
      deviceName: deviceDisplayName,
      dbFileId: dbFileId,
      dbSha256: bundle.dbSha256,
      prefsFileId: prefsFileId,
      prefsSha256: bundle.prefsSha256,
      originalPathToMediaKey: bundle.originalPathToMediaKey,
      media: mergedMedia,
    );

    final manifestFileId = await _drive.uploadManifest(
      manifest,
      existingFileId: existingManifestFileId,
    );
    await _cacheManifest(manifest);
    await prefs.setInt(_kLastRevision, targetRevision);
    await prefs.setString(_kLastDbSha256, bundle.dbSha256);
    await prefs.setString(_kLastPrefsSha256, bundle.prefsSha256);
    await prefs.setBool(_kDirty, false);
    await prefs.setInt(_kLastSyncedMs, DateTime.now().millisecondsSinceEpoch);

    // Flush queued media uploads if network rules allow.
    final mediaStats = await _flushUploadQueue(
      manifest: manifest,
      manifestFileId: manifestFileId,
      mediaQuality: mediaQuality,
      wifiOnly: wifiOnly,
      forceMedia: forceMedia,
    );

    await _pruneOldRevisions();

    return SyncCycleResult(
      outcome: SyncOutcome.pushed,
      message: mediaStats.deferred > 0
          ? 'synced rev $targetRevision · ${mediaStats.deferred} media waiting for wi-fi'
          : 'synced to google drive',
      uploadedMediaCount: mediaStats.uploaded,
      deferredMediaCount: mediaStats.deferred,
    );
  }

  Future<SyncCycleResult> _pullRemote({
    required SyncManifest remote,
    required bool wifiOnly,
    required bool videoOnDemand,
    required bool forceMedia,
    LocalReloadCallback? onLocalDataReplaced,
  }) async {
    final prefs = await _prefs();

    final compressedDb = await _drive.downloadBytes(remote.dbFileId);
    final rawDb = SyncSnapshotBuilder.gzipDecompress(compressedDb);
    if (!SyncSnapshotBuilder.isValidSqliteBytes(rawDb)) {
      throw StateError('downloaded cloud database failed integrity check');
    }

    final prefsBytes = await _drive.downloadBytes(remote.prefsFileId);
    final decodedPrefs =
        jsonDecode(utf8.decode(prefsBytes)) as Map<String, dynamic>;
    final rawPrefs = decodedPrefs['prefs'] as Map<String, dynamic>? ?? const {};

    // Determine DB target file & save automatic safety backup before replacing.
    final File dbFile;
    if (_dbFileOverride != null) {
      dbFile = _dbFileOverride;
    } else {
      final dbDir = await PlatformHelper.resolveDatabaseDirectory();
      dbFile = File(p.join(dbDir, 'daeri.db'));
    }

    if (_dbOverride == null) {
      await DatabaseHelper().close();
    }

    if (dbFile.existsSync()) {
      final safetyFile = File(
        p.join(dbFile.parent.path, 'daeri_before_sync.db'),
      );
      try {
        await dbFile.copy(safetyFile.path);
      } catch (_) {}
    }

    // Remove any leftover SQLite WAL/SHM journal files so SQLite never replays
    // stale local frames over the freshly downloaded cloud database.
    for (final suffix in const ['-wal', '-shm']) {
      final walFile = File('${dbFile.path}$suffix');
      if (walFile.existsSync()) {
        try {
          await walFile.delete();
        } catch (_) {}
      }
    }

    await dbFile.writeAsBytes(rawDb, flush: true);

    // Remap incoming OS paths to this device's canonical daeri_media directory.
    final remap = await SyncSnapshotBuilder.buildLocalRemapForMediaKeys(
      remote.originalPathToMediaKey,
      baseDirOverride: _mediaBaseDirOverride,
    );
    if (remap.isNotEmpty) {
      final Database dbToRemap;
      final bool closeTempDb;
      if (_dbFileOverride != null) {
        dbToRemap = await openDatabase(dbFile.path);
        closeTempDb = true;
      } else {
        dbToRemap = await DatabaseHelper().database;
        closeTempDb = false;
      }
      try {
        await SyncSnapshotBuilder.remapDbPaths(dbToRemap, remap);
      } finally {
        if (closeTempDb) {
          await dbToRemap.close();
        }
      }
    }

    // Apply syncable SharedPreferences while preserving all device-local keys.
    await SyncSnapshotBuilder.importPrefsMap(
      rawPrefs,
      prefsOverride: prefs,
      preserveDeviceLocal: true,
    );

    await _cacheManifest(remote);
    await prefs.setInt(_kLastRevision, remote.revision);
    await prefs.setBool(_kDirty, false);
    await prefs.setInt(_kLastSyncedMs, DateTime.now().millisecondsSinceEpoch);

    // Download missing media (photos & voice notes eager; videos respect on-demand).
    final dlStats = await _downloadMissingMedia(
      manifest: remote,
      wifiOnly: wifiOnly,
      videoOnDemand: videoOnDemand,
      forceMedia: forceMedia,
    );

    if (onLocalDataReplaced != null) {
      await onLocalDataReplaced();
    }

    // Record the clean baseline hash AFTER providers reload so any automatic
    // post-pull normalization never triggers a false local conflict later.
    try {
      final postPullHashes = await _computeCurrentContentHashes(prefs);
      await prefs.setString(_kLastDbSha256, postPullHashes.dbSha256);
      await prefs.setString(_kLastPrefsSha256, postPullHashes.prefsSha256);
      await prefs.setBool(_kDirty, false);
    } catch (_) {}

    return SyncCycleResult(
      outcome: SyncOutcome.pulled,
      message: dlStats.deferred > 0
          ? 'updated from cloud · ${dlStats.deferred} media waiting for wi-fi'
          : 'updated from google drive',
      downloadedMediaCount: dlStats.downloaded,
      deferredMediaCount: dlStats.deferred,
    );
  }

  Future<({int uploaded, int downloaded, int deferred})> _flushPendingMedia({
    required SyncManifest manifest,
    required String? manifestFileId,
    required SyncMediaQuality mediaQuality,
    required bool wifiOnly,
    required bool videoOnDemand,
    required bool forceMedia,
  }) async {
    final up = await _flushUploadQueue(
      manifest: manifest,
      manifestFileId: manifestFileId,
      mediaQuality: mediaQuality,
      wifiOnly: wifiOnly,
      forceMedia: forceMedia,
    );
    final dl = await _downloadMissingMedia(
      manifest: up.updatedManifest,
      wifiOnly: wifiOnly,
      videoOnDemand: videoOnDemand,
      forceMedia: forceMedia,
    );
    return (
      uploaded: up.uploaded,
      downloaded: dl.downloaded,
      deferred: up.deferred + dl.deferred,
    );
  }

  Future<({int uploaded, int deferred, SyncManifest updatedManifest})>
      _flushUploadQueue({
    required SyncManifest manifest,
    required String? manifestFileId,
    required SyncMediaQuality mediaQuality,
    required bool wifiOnly,
    required bool forceMedia,
  }) async {
    final queue = await loadUploadQueue();
    if (queue.isEmpty) {
      return (uploaded: 0, deferred: 0, updatedManifest: manifest);
    }

    final allowMediaNow =
        forceMedia || !wifiOnly || await _isUnmeteredNetwork();
    if (!allowMediaNow) {
      return (
        uploaded: 0,
        deferred: queue.length,
        updatedManifest: manifest,
      );
    }

    final remaining = <PendingMediaUpload>[];
    final nextMedia = Map<String, RemoteMediaEntry>.from(manifest.media);
    var uploaded = 0;

    for (final item in queue) {
      if (nextMedia.containsKey(item.shortHash)) {
        continue; // Already uploaded by this or another device
      }
      final localFile = File(item.localPath);
      if (!localFile.existsSync()) {
        continue; // Source deleted locally
      }
      PreparedUploadMedia? prepared;
      try {
        prepared = await VideoCompressor.prepareForUpload(
          item.localPath,
          quality: mediaQuality,
        );
        final uploadFile = File(prepared.path);
        final fileId = await _drive.uploadFileResumable(
          name: 'media_${item.shortHash}${item.ext}',
          file: uploadFile,
          mimeType: MediaStorage.mimeTypeForExtension(item.ext),
          appProperties: {
            'daeriType': 'media',
            'hash': item.shortHash,
          },
        );
        nextMedia[item.shortHash] = RemoteMediaEntry(
          fileId: fileId,
          hash: prepared.sha256,
          ext: item.ext,
          kind: item.kind,
          size: prepared.sizeBytes,
        );
        uploaded++;
      } catch (_) {
        remaining.add(item);
      } finally {
        if (prepared != null && prepared.isTemporaryFile) {
          try {
            await File(prepared.path).delete();
          } catch (_) {}
        }
      }
    }

    await _saveUploadQueue(remaining);

    var updatedManifest = manifest;
    if (uploaded > 0) {
      updatedManifest = manifest.copyWith(media: nextMedia);
      await _drive.uploadManifest(
        updatedManifest,
        existingFileId: manifestFileId,
      );
      await _cacheManifest(updatedManifest);
    }

    return (
      uploaded: uploaded,
      deferred: remaining.length,
      updatedManifest: updatedManifest,
    );
  }

  Future<({int downloaded, int deferred})> _downloadMissingMedia({
    required SyncManifest manifest,
    required bool wifiOnly,
    required bool videoOnDemand,
    required bool forceMedia,
  }) async {
    final mediaDir = await MediaStorage.resolveMediaDirectory(
      baseDirOverride: _mediaBaseDirOverride,
    );
    final missing = <MapEntry<String, RemoteMediaEntry>>[];
    for (final entry in manifest.media.entries) {
      if (videoOnDemand && entry.value.kind == MediaKind.video) continue;
      final dest = File(p.join(mediaDir.path, '${entry.key}${entry.value.ext}'));
      if (!dest.existsSync() && entry.value.fileId.isNotEmpty) {
        missing.add(entry);
      }
    }
    if (missing.isEmpty) return (downloaded: 0, deferred: 0);

    final allowMediaNow =
        forceMedia || !wifiOnly || await _isUnmeteredNetwork();
    if (!allowMediaNow) {
      return (downloaded: 0, deferred: missing.length);
    }

    var downloaded = 0;
    var deferred = 0;
    for (final entry in missing) {
      final dest = File(p.join(mediaDir.path, '${entry.key}${entry.value.ext}'));
      try {
        await _drive.downloadToFile(entry.value.fileId, dest);
        downloaded++;
      } catch (_) {
        deferred++;
      }
    }
    return (downloaded: downloaded, deferred: deferred);
  }

  Future<({String dbSha256, String prefsSha256})> _computeCurrentContentHashes(
    SharedPreferences prefs,
  ) async {
    final dbBytes = await SyncSnapshotBuilder.checkpointAndReadDbBytes(
      dbOverride: _dbOverride,
      dbFileOverride: _dbFileOverride,
    );
    final prefsMap = await SyncSnapshotBuilder.exportPrefsMap(
      prefsOverride: prefs,
      includeDeviceLocal: false,
    );
    final prefsBytes = utf8.encode(jsonEncode({'prefs': prefsMap}));
    return (
      dbSha256: SyncSnapshotBuilder.sha256Hex(dbBytes),
      prefsSha256: SyncSnapshotBuilder.sha256Hex(prefsBytes),
    );
  }

  /// Keeps only the [_keepRevisionCount] most recent DB & prefs snapshots in
  /// `appDataFolder` so Drive quota stays tidy while preserving rollback safety.
  Future<void> _pruneOldRevisions() async {
    try {
      final files = await _drive.listAppDataFiles();
      final dbFiles = files
          .where((f) => f.appProperties['daeriType'] == 'db')
          .toList()
        ..sort(
          (a, b) => (int.tryParse(b.appProperties['revision'] ?? '0') ?? 0)
              .compareTo(int.tryParse(a.appProperties['revision'] ?? '0') ?? 0),
        );
      final prefsFiles = files
          .where((f) => f.appProperties['daeriType'] == 'prefs')
          .toList()
        ..sort(
          (a, b) => (int.tryParse(b.appProperties['revision'] ?? '0') ?? 0)
              .compareTo(int.tryParse(a.appProperties['revision'] ?? '0') ?? 0),
        );

      for (final old in dbFiles.skip(_keepRevisionCount)) {
        await _drive.deleteFile(old.id);
      }
      for (final old in prefsFiles.skip(_keepRevisionCount)) {
        await _drive.deleteFile(old.id);
      }
    } catch (_) {}
  }
}
