import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';

/// Mobile platform flags and native wrappers for saving media, sharing files,
/// and opening local files.
class PlatformHelper {
  PlatformHelper._();

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;
  static bool get isIOS => !kIsWeb && Platform.isIOS;
  static bool get isMobile => isAndroid || isIOS;

  /// Saves an image to the device gallery.
  static Future<bool> saveImageToDevice(
    String sourcePath, {
    String album = 'Daeri',
    String? suggestedFileName,
  }) async {
    await Gal.putImage(sourcePath, album: album);
    return true;
  }

  /// Saves a video to the device gallery.
  static Future<bool> saveVideoToDevice(
    String sourcePath, {
    String? suggestedFileName,
  }) async {
    await Gal.putVideo(sourcePath);
    return true;
  }

  /// Shares a local file via the native share sheet.
  static Future<bool> shareOrSaveFile(
    String sourcePath, {
    String? text,
    String? dialogTitle,
    String? suggestedFileName,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(sourcePath)],
        text: text,
      ),
    );
    return true;
  }

  /// Shares plain text via the native share sheet.
  static Future<void> shareOrCopyText(
    BuildContext context, {
    required String text,
    String? subject,
  }) async {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }

  /// Opens a local file with the system handler (e.g. Android APK installer).
  static Future<void> openFile(String path) async {
    await OpenFile.open(path);
  }
}
