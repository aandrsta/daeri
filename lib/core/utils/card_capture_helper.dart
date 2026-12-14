import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../widgets/daeri_toast.dart';
import 'platform_helper.dart';

/// Shared local PNG capture, gallery save, and system share helper for
/// Polaroid Cards, 4-Cut Photobooth Strips, Media Tickets, and Scrapbook Collages.
class CardCaptureHelper {
  CardCaptureHelper._();

  static Future<File?> captureToPngFile(
    GlobalKey repaintKey, {
    required String prefix,
    double pixelRatio = 2.6,
    bool persistToMediaDir = false,
  }) async {
    final boundary =
        repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;

    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (byteData == null) return null;

    final Directory targetDir;
    if (persistToMediaDir) {
      final docs = await getApplicationDocumentsDirectory();
      targetDir = Directory(p.join(docs.path, 'daeri_media'));
      if (!targetDir.existsSync()) {
        await targetDir.create(recursive: true);
      }
    } else {
      targetDir = await getTemporaryDirectory();
    }

    final file = File(
      p.join(
        targetDir.path,
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}.png',
      ),
    );
    await file.writeAsBytes(byteData.buffer.asUint8List(), flush: true);
    return file;
  }

  static Future<bool> saveToGallery(
    BuildContext context,
    GlobalKey repaintKey, {
    required String prefix,
  }) async {
    try {
      final file = await captureToPngFile(repaintKey, prefix: prefix);
      if (file == null) return false;
      final saved = await PlatformHelper.saveImageToDevice(
        file.path,
        album: 'Daeri',
      );
      if (!saved) return false;
      if (context.mounted) {
        DaeriToast.show(
          context,
          message: PlatformHelper.isDesktop ? 'image saved' : 'saved to gallery',
        );
      }
      return true;
    } catch (_) {
      if (context.mounted) {
        DaeriToast.show(
          context,
          message: 'could not save image to gallery',
          type: DaeriToastType.error,
        );
      }
      return false;
    }
  }

  static Future<bool> shareImage(
    BuildContext context,
    GlobalKey repaintKey, {
    required String prefix,
    String? text,
  }) async {
    try {
      final file = await captureToPngFile(repaintKey, prefix: prefix);
      if (file == null) return false;
      final shared = await PlatformHelper.shareOrSaveFile(
        file.path,
        text: text,
        dialogTitle: 'save image',
      );
      if (shared && PlatformHelper.isDesktop && context.mounted) {
        DaeriToast.show(context, message: 'image saved');
      }
      return shared;
    } catch (_) {
      if (context.mounted) {
        DaeriToast.show(
          context,
          message: 'could not share image',
          type: DaeriToastType.error,
        );
      }
      return false;
    }
  }
}
