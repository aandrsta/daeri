import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/attachment_photo_edit.dart';
import '../utils/attachment_photo_renderer.dart';

class AttachmentPhotoCanvas extends StatefulWidget {
  const AttachmentPhotoCanvas({
    super.key,
    required this.edit,
    required this.selected,
    required this.onSelect,
    required this.crop,
    required this.onCrop,
    required this.onEditText,
  });
  final AttachmentPhotoEdit edit;
  final PhotoLayer? selected;
  final ValueChanged<PhotoLayer?> onSelect;
  final VoidCallback onEditText;
  final Rect? crop;
  final ValueChanged<Rect> onCrop;
  @override
  State<AttachmentPhotoCanvas> createState() => _AttachmentPhotoCanvasState();
}

class _AttachmentPhotoCanvasState extends State<AttachmentPhotoCanvas> {
  late Rect start;
  late Offset anchor, center;
  late double width, angle;
  PhotoLayer? moving;
  PhotoLayer? hit(Offset point, double scale) {
    for (final layer in widget.edit.layers.reversed) {
      if (AttachmentPhotoRenderer.area(layer)
          .inflate(6 * scale)
          .contains(layer.local(point))) {
        return layer;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final crop = widget.crop ?? widget.edit.crop;
    return LayoutBuilder(
      builder: (context, limits) {
        final size = applyBoxFit(
          BoxFit.contain,
          crop.size,
          limits.biggest,
        ).destination;
        final unit = crop.width / size.width;
        Offset source(Offset p) => crop.topLeft + p * unit;
        return Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              if (widget.crop != null) {
                return;
              }
              final layer = hit(source(d.localPosition), unit);
              if (layer != null &&
                  layer == widget.selected &&
                  layer.photo == null) {
                widget.onEditText();
              } else {
                widget.onSelect(layer);
              }
            },
            onScaleStart: (d) {
              start = crop;
              anchor = source(d.localFocalPoint);
              if (widget.crop != null) {
                return;
              }
              moving =
                  hit(anchor, unit) ??
                  (d.pointerCount > 1 ? widget.selected : null);
              final layer = moving;
              if (layer != null) {
                center = layer.center;
                width = layer.width;
                angle = layer.angle;
                widget.onSelect(layer);
              }
            },
            onScaleUpdate: (d) {
              if (widget.crop != null) {
                widget.onCrop(
                  widget.edit.zoom(
                    start,
                    anchor,
                    d.localFocalPoint / size.width,
                    d.scale,
                  ),
                );
                return;
              }
              final layer = moving;
              if (layer == null) {
                return;
              }
              final point = center + source(d.localFocalPoint) - anchor;
              final limit = layer.photo == null
                  ? crop.shortestSide / 4
                  : crop.longestSide * 2;
              setState(() {
                layer.center = Offset(
                  point.dx.clamp(crop.left, crop.right).toDouble(),
                  point.dy.clamp(crop.top, crop.bottom).toDouble(),
                );
                layer.width = (width * d.scale)
                    .clamp(
                      math.min(width, crop.shortestSide / 35),
                      math.max(limit, width),
                    )
                    .toDouble();
                layer.angle = angle + d.rotation;
              });
            },
            child: CustomPaint(
              size: size,
              painter: _PhotoPainter(
                widget.edit,
                crop,
                widget.selected,
                widget.crop != null,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PhotoPainter extends CustomPainter {
  _PhotoPainter(this.edit, this.crop, this.selected, this.cropping);
  final AttachmentPhotoEdit edit;
  final Rect crop;
  final PhotoLayer? selected;
  final bool cropping;
  @override
  void paint(Canvas canvas, Size size) {
    AttachmentPhotoRenderer.paint(
      canvas,
      size,
      edit,
      crop,
      selected: cropping ? null : selected,
    );
    if (cropping) {
      final guide = Paint()
        ..color = Colors.white70
        ..strokeWidth = 1;
      for (final i in [1, 2]) {
        final x = size.width * i / 3, y = size.height * i / 3;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), guide);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), guide);
      }
    }
  }

  @override
  bool shouldRepaint(_PhotoPainter oldDelegate) => true;
}
