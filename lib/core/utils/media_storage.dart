import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

enum MediaKind {
  image('image'),
  video('video'),
  audio('audio'),
  other('other');

  const MediaKind(this.key);
  final String key;

  static MediaKind fromKey(String? raw) {
    for (final k in MediaKind.values) {
      if (k.key == raw) return k;
    }
    return MediaKind.other;
  }
}

class PersistedMediaResult {
  const PersistedMediaResult({
    required this.path,
    required this.sha256,
    required this.shortHash,
    required this.extension,
    required this.sizeBytes,
    required this.kind,
    required this.deduplicated,
  });

  final String path;
  final String sha256;
  final String shortHash;
  final String extension;
  final int sizeBytes;
  final MediaKind kind;
  final bool deduplicated;
}

/// Content-addressed local media storage (`<appDocs>/daeri_media/<hash>.<ext>`).
///
/// Guarantees deterministic filenames across Android & Windows and automatic
/// deduplication so identical photos/videos/voice notes are uploaded only once.
class MediaStorage {
  MediaStorage._();

  static const String mediaFolderName = 'daeri_media';

  static const Set<String> imageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.heic',
    '.bmp',
  };

  static const Set<String> videoExtensions = {
    '.mp4',
    '.mov',
    '.m4v',
    '.mkv',
    '.webm',
    '.3gp',
  };

  static const Set<String> audioExtensions = {
    '.m4a',
    '.aac',
    '.mp3',
    '.wav',
    '.ogg',
    '.opus',
    '.flac',
  };

  /// Returns `true` when [source] is an `http://` or `https://` URL rather
  /// than a local filesystem path.
  static bool isRemoteUrl(String? source) {
    if (source == null || source.isEmpty) return false;
    return source.startsWith('http://') || source.startsWith('https://');
  }

  static MediaKind classifyExtension(String ext) {
    final lower = ext.toLowerCase();
    if (imageExtensions.contains(lower)) return MediaKind.image;
    if (videoExtensions.contains(lower)) return MediaKind.video;
    if (audioExtensions.contains(lower)) return MediaKind.audio;
    return MediaKind.other;
  }

  static String mimeTypeForExtension(String ext) {
    return switch (ext.toLowerCase()) {
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.gif' => 'image/gif',
      '.heic' => 'image/heic',
      '.mp4' || '.m4v' => 'video/mp4',
      '.mov' => 'video/quicktime',
      '.webm' => 'video/webm',
      '.m4a' => 'audio/mp4',
      '.aac' => 'audio/aac',
      '.mp3' => 'audio/mpeg',
      '.wav' => 'audio/wav',
      '.ogg' => 'audio/ogg',
      '.opus' => 'audio/opus',
      '.flac' => 'audio/flac',
      _ => 'application/octet-stream',
    };
  }

  static String shortHash(String fullSha256) =>
      fullSha256.length >= 16 ? fullSha256.substring(0, 16) : fullSha256;

  /// Computes a streaming SHA-256 hex digest without loading the whole file
  /// into memory (safe for large videos).
  static Future<String> computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }

  /// Resolves (and creates if needed) the canonical `daeri_media` directory.
  static Future<Directory> resolveMediaDirectory({
    Directory? baseDirOverride,
  }) async {
    final base = baseDirOverride ?? await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(base.path, mediaFolderName));
    if (!folder.existsSync()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  /// Returns the canonical local path for a content-addressed media asset.
  static Future<String> targetPathForHash(
    String hash,
    String extension, {
    Directory? baseDirOverride,
  }) async {
    final folder = await resolveMediaDirectory(baseDirOverride: baseDirOverride);
    final normExt = _normalizeExt(extension);
    return p.join(folder.path, '${shortHash(hash)}$normExt');
  }

  /// Copies [sourcePath] into `<appDocs>/daeri_media/<sha256_16><ext>`.
  ///
  /// If a file with the same content hash already exists in `daeri_media`,
  /// skips copying and returns the existing path (`deduplicated: true`).
  static Future<PersistedMediaResult> persistFile(
    String sourcePath, {
    Directory? baseDirOverride,
  }) async {
    final source = File(sourcePath);
    if (!source.existsSync()) {
      throw FileSystemException('source media file not found', sourcePath);
    }
    final fullHash = await computeFileSha256(source);
    final short = shortHash(fullHash);
    final ext = _normalizeExt(p.extension(sourcePath));
    final folder = await resolveMediaDirectory(baseDirOverride: baseDirOverride);
    final destPath = p.join(folder.path, '$short$ext');
    final destFile = File(destPath);

    final alreadyExists = destFile.existsSync();
    if (!alreadyExists) {
      await source.copy(destPath);
    }
    final stat = await destFile.stat();

    return PersistedMediaResult(
      path: destPath,
      sha256: fullHash,
      shortHash: short,
      extension: ext,
      sizeBytes: stat.size,
      kind: classifyExtension(ext),
      deduplicated: alreadyExists,
    );
  }

  static String _normalizeExt(String raw) {
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty) return '.bin';
    return trimmed.startsWith('.') ? trimmed : '.$trimmed';
  }
}
