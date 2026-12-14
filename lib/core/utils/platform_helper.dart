import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../widgets/daeri_toast.dart';

/// Platform capability flags and cross-platform wrappers for native actions
/// (database directory, saving images/videos, sharing files/text, opening files).
class PlatformHelper {
  PlatformHelper._();

  static bool get isWindows => !kIsWeb && Platform.isWindows;
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isIOS => !kIsWeb && Platform.isIOS;
  static bool get isMobile => isAndroid || isIOS;
  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  /// Returns the directory containing `daeri.db`.
  ///
  /// Uses Android/iOS's standard SQLite directory on mobile, and a persistent
  /// per-user application support directory on desktop so the DB never lands
  /// inside a temporary or executable working folder.
  static Future<String> resolveDatabaseDirectory() async {
    if (!isDesktop) {
      return getDatabasesPath();
    }
    final supportDir = await getApplicationSupportDirectory();
    final dbDir = Directory(p.join(supportDir.path, 'database'));
    if (!dbDir.existsSync()) {
      await dbDir.create(recursive: true);
    }
    return dbDir.path;
  }

  /// Opens a desktop save-file dialog and writes [sourcePath] to the user's
  /// chosen location (streamed when supported so large videos/ZIPs stay lean).
  static Future<bool> _saveViaDialog(
    String sourcePath, {
    required String dialogTitle,
    String? suggestedFileName,
    String mimeType = 'application/octet-stream',
  }) async {
    final file = File(sourcePath);
    if (!file.existsSync()) return false;
    final fileName = suggestedFileName ?? p.basename(sourcePath);

    final Uri? savedUri;
    if (FilePicker.supportsSaveFileFromStream) {
      savedUri = await FilePicker.saveFileFromStream(
        fileName: fileName,
        data: file.openRead().map(Uint8List.fromList),
        mimeType: mimeType,
        dialogTitle: dialogTitle,
      );
    } else {
      final bytes = await file.readAsBytes();
      savedUri = await FilePicker.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
        dialogTitle: dialogTitle,
      );
    }
    return savedUri != null;
  }

  /// Saves an image to the device gallery on mobile or opens a save-file dialog
  /// on desktop. Returns `true` when saved, `false` when cancelled.
  static Future<bool> saveImageToDevice(
    String sourcePath, {
    String album = 'Daeri',
    String? suggestedFileName,
  }) async {
    if (isMobile) {
      await Gal.putImage(sourcePath, album: album);
      return true;
    }
    return _saveViaDialog(
      sourcePath,
      dialogTitle: 'save image',
      suggestedFileName: suggestedFileName,
      mimeType: 'image/*',
    );
  }

  /// Saves a video to the device gallery on mobile or opens a save-file dialog
  /// on desktop. Returns `true` when saved, `false` when cancelled.
  static Future<bool> saveVideoToDevice(
    String sourcePath, {
    String? suggestedFileName,
  }) async {
    if (isMobile) {
      await Gal.putVideo(sourcePath);
      return true;
    }
    return _saveViaDialog(
      sourcePath,
      dialogTitle: 'save video',
      suggestedFileName: suggestedFileName,
      mimeType: 'video/*',
    );
  }

  /// Shares a file via native share sheet on mobile, or lets the user save a
  /// copy via save-file dialog on desktop. Returns `true` when completed.
  static Future<bool> shareOrSaveFile(
    String sourcePath, {
    String? text,
    String? dialogTitle,
    String? suggestedFileName,
  }) async {
    if (isMobile) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(sourcePath)],
          text: text,
        ),
      );
      return true;
    }
    return _saveViaDialog(
      sourcePath,
      dialogTitle: dialogTitle ?? 'save file',
      suggestedFileName: suggestedFileName,
    );
  }

  /// Shares plain text via native share sheet on mobile, or copies it to the
  /// clipboard with toast feedback on desktop.
  static Future<void> shareOrCopyText(
    BuildContext context, {
    required String text,
    String? subject,
  }) async {
    if (isMobile) {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: subject),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      DaeriToast.show(context, message: 'copied to clipboard');
    }
  }

  /// Opens a local file (or reveals it in Windows Explorer on failure).
  static Future<void> openFile(String path) async {
    final result = await OpenFile.open(path);
    if (result.type != ResultType.done && isWindows) {
      await Process.run('explorer', ['/select,', path]);
    }
  }
}
