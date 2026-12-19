import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

const photoCropAspects = [
  ('1:1', 1.0),
  ('4:3', 4 / 3),
  ('3:4', 3 / 4),
  ('16:9', 16 / 9),
];

/// All geometry uses the decoded source's pixel space, independent of the viewport.
class AttachmentPhotoEdit {
  AttachmentPhotoEdit(this.source)
    : crop =
          Offset.zero & Size(source.width.toDouble(), source.height.toDouble());

  final ui.Image source;
  final layers = <PhotoLayer>[];
  Rect crop;
  Rect get bounds =>
      Offset.zero & Size(source.width.toDouble(), source.height.toDouble());
  bool get changed => crop != bounds || layers.isNotEmpty;

  Rect fit(double aspect) {
    final width = math.min(bounds.width, bounds.height * aspect);
    return Rect.fromCenter(
      center: bounds.center,
      width: width,
      height: width / aspect,
    );
  }

  Rect zoom(Rect start, Offset anchor, Offset focal, double scale) {
    final maxWidth = fit(start.width / start.height).width;
    final width = (start.width / scale)
        .clamp(maxWidth / 10, maxWidth)
        .toDouble();
    final size = start.size * (width / start.width);
    final origin = anchor - focal * width;
    return Offset(
          origin.dx
              .clamp(0.0, math.max(0.0, bounds.width - size.width))
              .toDouble(),
          origin.dy
              .clamp(0.0, math.max(0.0, bounds.height - size.height))
              .toDouble(),
        ) &
        size;
  }

  void dispose() {
    source.dispose();
    for (final layer in layers) {
      layer.photo?.dispose();
    }
  }
}

class PhotoLayer {
  PhotoLayer({
    required this.center,
    required this.width,
    this.photo,
    this.text = '',
    this.color = Colors.white,
  });
  final ui.Image? photo;
  String text;
  Color color;
  Offset center;
  double width;
  double angle = 0;

  Offset local(Offset point) {
    final delta = point - center;
    return Offset(
      delta.dx * math.cos(angle) + delta.dy * math.sin(angle),
      delta.dy * math.cos(angle) - delta.dx * math.sin(angle),
    );
  }
}
