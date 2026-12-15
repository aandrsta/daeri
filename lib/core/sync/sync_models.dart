import '../utils/media_storage.dart';

/// Current operational state of the Google Drive sync engine.
enum SyncState {
  disconnected,
  idle,
  syncing,
  waitingForWifi,
  conflict,
  error,
}

/// Signed-in Google account summary shown in Settings and desktop sidebar.
class SyncAccountInfo {
  const SyncAccountInfo({
    required this.email,
    this.displayName,
  });

  final String email;
  final String? displayName;

  Map<String, dynamic> toJson() => {
        'email': email,
        if (displayName != null) 'displayName': displayName,
      };

  factory SyncAccountInfo.fromJson(Map<String, dynamic> json) =>
      SyncAccountInfo(
        email: (json['email'] as String?) ?? '',
        displayName: json['displayName'] as String?,
      );
}

/// Metadata for a content-addressed media asset already uploaded to Drive.
class RemoteMediaEntry {
  const RemoteMediaEntry({
    required this.fileId,
    required this.hash,
    required this.ext,
    required this.kind,
    required this.size,
  });

  final String fileId;
  final String hash;
  final String ext;
  final MediaKind kind;
  final int size;

  Map<String, dynamic> toJson() => {
        'fileId': fileId,
        'hash': hash,
        'ext': ext,
        'kind': kind.key,
        'size': size,
      };

  factory RemoteMediaEntry.fromJson(Map<String, dynamic> json) =>
      RemoteMediaEntry(
        fileId: (json['fileId'] as String?) ?? '',
        hash: (json['hash'] as String?) ?? '',
        ext: (json['ext'] as String?) ?? '.bin',
        kind: MediaKind.fromKey(json['kind'] as String?),
        size: (json['size'] as num?)?.toInt() ?? 0,
      );
}

/// Pointer stored as `sync_manifest.json` inside Google Drive `appDataFolder`.
class SyncManifest {
  const SyncManifest({
    required this.schemaVersion,
    required this.revision,
    required this.updatedAtMs,
    required this.deviceId,
    required this.deviceName,
    required this.dbFileId,
    required this.dbSha256,
    required this.prefsFileId,
    required this.prefsSha256,
    required this.originalPathToMediaKey,
    required this.media,
  });

  final int schemaVersion;
  final int revision;
  final int updatedAtMs;
  final String deviceId;
  final String deviceName;
  final String dbFileId;
  final String dbSha256;
  final String prefsFileId;
  final String prefsSha256;
  final Map<String, String> originalPathToMediaKey;
  final Map<String, RemoteMediaEntry> media;

  int get totalMediaBytes =>
      media.values.fold<int>(0, (sum, entry) => sum + entry.size);

  SyncManifest copyWith({
    int? schemaVersion,
    int? revision,
    int? updatedAtMs,
    String? deviceId,
    String? deviceName,
    String? dbFileId,
    String? dbSha256,
    String? prefsFileId,
    String? prefsSha256,
    Map<String, String>? originalPathToMediaKey,
    Map<String, RemoteMediaEntry>? media,
  }) =>
      SyncManifest(
        schemaVersion: schemaVersion ?? this.schemaVersion,
        revision: revision ?? this.revision,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
        deviceId: deviceId ?? this.deviceId,
        deviceName: deviceName ?? this.deviceName,
        dbFileId: dbFileId ?? this.dbFileId,
        dbSha256: dbSha256 ?? this.dbSha256,
        prefsFileId: prefsFileId ?? this.prefsFileId,
        prefsSha256: prefsSha256 ?? this.prefsSha256,
        originalPathToMediaKey:
            originalPathToMediaKey ?? this.originalPathToMediaKey,
        media: media ?? this.media,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'revision': revision,
        'updatedAtMs': updatedAtMs,
        'deviceId': deviceId,
        'deviceName': deviceName,
        'dbFileId': dbFileId,
        'dbSha256': dbSha256,
        'prefsFileId': prefsFileId,
        'prefsSha256': prefsSha256,
        'pathToMediaKey': originalPathToMediaKey,
        'media': media.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory SyncManifest.fromJson(Map<String, dynamic> json) {
    final rawPaths = json['pathToMediaKey'] as Map<String, dynamic>? ?? const {};
    final rawMedia = json['media'] as Map<String, dynamic>? ?? const {};
    return SyncManifest(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 21,
      revision: (json['revision'] as num?)?.toInt() ?? 0,
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      deviceId: (json['deviceId'] as String?) ?? '',
      deviceName: (json['deviceName'] as String?) ?? 'unknown device',
      dbFileId: (json['dbFileId'] as String?) ?? '',
      dbSha256: (json['dbSha256'] as String?) ?? '',
      prefsFileId: (json['prefsFileId'] as String?) ?? '',
      prefsSha256: (json['prefsSha256'] as String?) ?? '',
      originalPathToMediaKey:
          rawPaths.map((k, v) => MapEntry(k, v.toString())),
      media: rawMedia.map(
        (k, v) => MapEntry(
          k,
          RemoteMediaEntry.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
      ),
    );
  }
}

/// Item queued locally waiting for upload (e.g. deferred until Wi-Fi connects).
class PendingMediaUpload {
  const PendingMediaUpload({
    required this.shortHash,
    required this.localPath,
    required this.ext,
    required this.kind,
    required this.enqueuedAtMs,
  });

  final String shortHash;
  final String localPath;
  final String ext;
  final MediaKind kind;
  final int enqueuedAtMs;

  Map<String, dynamic> toJson() => {
        'shortHash': shortHash,
        'localPath': localPath,
        'ext': ext,
        'kind': kind.key,
        'enqueuedAtMs': enqueuedAtMs,
      };

  factory PendingMediaUpload.fromJson(Map<String, dynamic> json) =>
      PendingMediaUpload(
        shortHash: (json['shortHash'] as String?) ?? '',
        localPath: (json['localPath'] as String?) ?? '',
        ext: (json['ext'] as String?) ?? '.bin',
        kind: MediaKind.fromKey(json['kind'] as String?),
        enqueuedAtMs: (json['enqueuedAtMs'] as num?)?.toInt() ?? 0,
      );
}

/// Surfaced when both local and remote changed independently while offline.
class SyncConflictInfo {
  const SyncConflictInfo({
    required this.localRevision,
    required this.localDirtyAtMs,
    required this.remoteManifest,
  });

  final int localRevision;
  final int localDirtyAtMs;
  final SyncManifest remoteManifest;
}

/// Summary outcome of a single sync cycle.
class SyncCycleResult {
  const SyncCycleResult({
    required this.outcome,
    this.message = '',
    this.conflict,
    this.uploadedMediaCount = 0,
    this.downloadedMediaCount = 0,
    this.deferredMediaCount = 0,
  });

  final SyncOutcome outcome;
  final String message;
  final SyncConflictInfo? conflict;
  final int uploadedMediaCount;
  final int downloadedMediaCount;
  final int deferredMediaCount;
}

enum SyncOutcome {
  upToDate,
  pushed,
  pulled,
  conflict,
  skippedDisconnected,
  error,
}
