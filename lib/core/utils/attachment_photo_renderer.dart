import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/attachment_photo_edit.dart';
import 'media_storage.dart';

class AttachmentPhotoRenderer {
  static Future<ui.Image> decode(String path, {int maxSide = 3072}) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        if (math.max(w, h) <= maxSide) {
          return const ui.TargetImageSize();
        }
        return w > h
            ? ui.TargetImageSize(width: maxSide)
            : ui.TargetImageSize(height: maxSide);
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  static TextPainter _label(PhotoLayer layer) => TextPainter(
    text: TextSpan(
      text: layer.text,
      style: TextStyle(
        color: layer.color,
        fontSize: layer.width,
        fontWeight: FontWeight.bold,
        shadows: const [Shadow(color: Colors.black87, blurRadius: 3)],
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: layer.width * 18);

  static Rect area(PhotoLayer layer) {
    final photo = layer.photo;
    if (photo != null) {
      return Rect.fromCenter(
        center: Offset.zero,
        width: layer.width,
        height: layer.width * photo.height / photo.width,
      );
    }
    final label = _label(layer);
    final area = Rect.fromCenter(
      center: Offset.zero,
      width: label.width,
      height: label.height,
    );
    label.dispose();
    return area;
  }

  static void paint(
    Canvas canvas,
    Size size,
    AttachmentPhotoEdit edit,
    Rect crop, {
    PhotoLayer? selected,
  }) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / crop.width, size.height / crop.height);
    canvas.translate(-crop.left, -crop.top);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    canvas.drawImage(edit.source, Offset.zero, paint);
    for (final layer in edit.layers) {
      canvas.save();
      canvas.translate(layer.center.dx, layer.center.dy);
      canvas.rotate(layer.angle);
      final photo = layer.photo;
      final rect = area(layer);
      if (photo != null) {
        canvas.drawImageRect(
          photo,
          Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
          rect,
          paint,
        );
      } else {
        final label = _label(layer);
        label.paint(canvas, rect.topLeft);
        label.dispose();
      }
      if (layer == selected) {
        final unit = crop.width / size.width;
        final border = Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.black54
          ..strokeWidth = 3 * unit;
        canvas.drawRect(rect.inflate(4 * unit), border);
        canvas.drawRect(
          rect.inflate(4 * unit),
          border
            ..color = Colors.white
            ..strokeWidth = unit,
        );
      }
      canvas.restore();
    }
    canvas.restore();
  }

  static Future<ui.Image> render(AttachmentPhotoEdit edit) async {
    final recorder = ui.PictureRecorder();
    final w = math.max(1, edit.crop.width.round());
    final h = math.max(1, edit.crop.height.round());
    paint(Canvas(recorder), Size(w.toDouble(), h.toDouble()), edit, edit.crop);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(w, h);
    } finally {
      picture.dispose();
    }
  }

  static Future<String> save(
    AttachmentPhotoEdit edit, {
    Directory? baseDirOverride,
  }) async {
    final output = await render(edit);
    try {
      final bytes = await output.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('encoding failed');
      }
      final dir = await (baseDirOverride ?? await getTemporaryDirectory())
          .createTemp('daeri_edit_');
      final file = File(p.join(dir.path, 'photo.png'));
      try {
        await file.writeAsBytes(bytes.buffer.asUint8List());
        return (await MediaStorage.persistFile(
          file.path,
          baseDirOverride: baseDirOverride,
        )).path;
      } finally {
        try {
          if (await file.exists()) {
            await file.delete();
          }
          await dir.delete();
        } on FileSystemException catch (e) {
          debugPrint('photo temp cleanup: $e');
        }
      }
    } finally {
      output.dispose();
    }
  }
}
