import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'media_storage.dart';
import 'platform_helper.dart';

/// User-selectable media quality policy for Google Drive cloud sync.
///
/// Photos and voice notes are always uploaded as-is from Daeri's local storage
/// (never double-compressed). Only videos respect [balanced] vs [original].
enum SyncMediaQuality {
  balanced('balanced', 'balanced'),
  original('original', 'original');

  const SyncMediaQuality(this.key, this.label);

  final String key;
  final String label;

  static SyncMediaQuality fromKey(String? raw) {
    for (final q in SyncMediaQuality.values) {
      if (q.key == raw) return q;
    }
    return SyncMediaQuality.balanced;
  }
}

class PreparedUploadMedia {
  const PreparedUploadMedia({
    required this.path,
    required this.sha256,
    required this.shortHash,
    required this.extension,
    required this.sizeBytes,
    required this.kind,
    required this.wasCompressed,
    this.isTemporaryFile = false,
  });

  final String path;
  final String sha256;
  final String shortHash;
  final String extension;
  final int sizeBytes;
  final MediaKind kind;
  final bool wasCompressed;
  final bool isTemporaryFile;
}

typedef VideoTranscoder = Future<File?> Function(File input, File output);

/// Prepares local media files before cloud upload.
///
/// - **Photos:** never recompressed (already picked at balanced quality).
/// - **Voice notes:** never recompressed (`.m4a`/AAC is already compact).
/// - **Videos:** in [SyncMediaQuality.balanced] mode, attempts lightweight
///   720p/1080p H.264 compression and falls back safely to the original file
///   whenever an encoder is unavailable or compression does not save space.
class VideoCompressor {
  VideoCompressor._();

  /// Optional platform-specific transcoder hook (e.g. Android MediaCodec).
  static VideoTranscoder? platformTranscoder;

  static Future<PreparedUploadMedia> prepareForUpload(
    String sourcePath, {
    required SyncMediaQuality quality,
    VideoTranscoder? transcoderOverride,
    Directory? tempDirOverride,
  }) async {
    final source = File(sourcePath);
    if (!source.existsSync()) {
      throw FileSystemException('media file not found', sourcePath);
    }

    final rawExt = p.extension(sourcePath).toLowerCase();
    final ext = rawExt.isEmpty ? '.bin' : rawExt;
    final kind = MediaStorage.classifyExtension(ext);
    final origSize = await source.length();

    // Photos, voice notes, and original-mode videos pass straight through.
    if (kind != MediaKind.video || quality == SyncMediaQuality.original) {
      final hash = await MediaStorage.computeFileSha256(source);
      return PreparedUploadMedia(
        path: sourcePath,
        sha256: hash,
        shortHash: MediaStorage.shortHash(hash),
        extension: ext,
        sizeBytes: origSize,
        kind: kind,
        wasCompressed: false,
      );
    }

    // Balanced video mode: attempt transcode into a temp `.mp4` file.
    try {
      final tmpDir = tempDirOverride ?? await getTemporaryDirectory();
      final outPath = p.join(
        tmpDir.path,
        'daeri_vid_opt_${DateTime.now().millisecondsSinceEpoch}.mp4',
      );
      final outFile = File(outPath);
      final transcoder = transcoderOverride ??
          platformTranscoder ??
          (PlatformHelper.isDesktop ? _desktopFfmpegTranscode : null);

      if (transcoder != null) {
        final produced = await transcoder(source, outFile);
        if (produced != null && produced.existsSync()) {
          final compressedSize = await produced.length();
          if (compressedSize > 0 && compressedSize < origSize) {
            final hash = await MediaStorage.computeFileSha256(produced);
            return PreparedUploadMedia(
              path: produced.path,
              sha256: hash,
              shortHash: MediaStorage.shortHash(hash),
              extension: '.mp4',
              sizeBytes: compressedSize,
              kind: MediaKind.video,
              wasCompressed: true,
              isTemporaryFile: true,
            );
          }
          // Compression did not save space — discard temp output.
          try {
            await produced.delete();
          } catch (_) {}
        }
      }
    } catch (_) {
      // Never block sync if transcoding fails; fall back to original file.
    }

    final hash = await MediaStorage.computeFileSha256(source);
    return PreparedUploadMedia(
      path: sourcePath,
      sha256: hash,
      shortHash: MediaStorage.shortHash(hash),
      extension: ext,
      sizeBytes: origSize,
      kind: MediaKind.video,
      wasCompressed: false,
    );
  }

  /// Best-effort desktop video optimization using `ffmpeg` if present on PATH.
  static Future<File?> _desktopFfmpegTranscode(File input, File output) async {
    try {
      final result = await Process.run('ffmpeg', [
        '-y',
        '-i',
        input.path,
        '-vf',
        "scale='min(1280,iw)':-2",
        '-c:v',
        'libx264',
        '-crf',
        '26',
        '-preset',
        'fast',
        '-c:a',
        'aac',
        '-b:a',
        '128k',
        '-movflags',
        '+faststart',
        output.path,
      ]);
      if (result.exitCode == 0 && output.existsSync()) {
        return output;
      }
    } catch (_) {}
    return null;
  }
}
