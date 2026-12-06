import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Pure-Flutter photo cropper supporting circular avatar crop and
/// multi-aspect rectangular crop (`1:1`, `4:3`, `3:4`, `16:9`) for daets.
/// Lets the user pan and pinch-to-zoom, then saves a crisp cropped PNG
/// into the app documents directory.
class ProfilePhotoCropper extends StatefulWidget {
  const ProfilePhotoCropper({
    super.key,
    required this.imagePath,
    this.isCircleGuide = true,
    this.allowAspectSelection = false,
    this.filePrefix = 'avatar',
  });

  final String imagePath;
  final bool isCircleGuide;
  final bool allowAspectSelection;
  final String filePrefix;

  static Future<String?> crop(BuildContext context, String imagePath) {
    return Navigator.of(context, rootNavigator: true).push<String?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ProfilePhotoCropper(imagePath: imagePath),
      ),
    );
  }

  static Future<String?> cropAttachment(BuildContext context, String imagePath) {
    return Navigator.of(context, rootNavigator: true).push<String?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ProfilePhotoCropper(
          imagePath: imagePath,
          isCircleGuide: false,
          allowAspectSelection: true,
          filePrefix: 'daet_crop',
        ),
      ),
    );
  }

  @override
  State<ProfilePhotoCropper> createState() => _ProfilePhotoCropperState();
}

class _ProfilePhotoCropperState extends State<ProfilePhotoCropper> {
  static const _aspectOptions = [
    ('1:1', 1.0),
    ('4:3', 4 / 3),
    ('3:4', 3 / 4),
    ('16:9', 16 / 9),
  ];

  final _repaintKey = GlobalKey();
  final _transformCtrl = TransformationController();
  Size? _imageSize;
  bool _isSaving = false;
  int _aspectIdx = 0;

  @override
  void initState() {
    super.initState();
    _loadImageDimensions();
  }

  @override
  void dispose() {
    _transformCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadImageDimensions() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    if (mounted) {
      setState(() {
        _imageSize = Size(
          frame.image.width.toDouble(),
          frame.image.height.toDouble(),
        );
      });
    }
    frame.image.dispose();
    codec.dispose();
  }

  Future<void> _saveCropped() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final boundary =
          _repaintKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        if (mounted) Navigator.of(context).pop(null);
        return;
      }

      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();

      if (byteData == null) {
        if (mounted) Navigator.of(context).pop(null);
        return;
      }

      final docsDir = await getApplicationDocumentsDirectory();
      final outPath = p.join(
        docsDir.path,
        '${widget.filePrefix}_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await File(outPath).writeAsBytes(byteData.buffer.asUint8List());

      if (mounted) {
        Navigator.of(context).pop(outPath);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxBox = math.min(screenWidth - 40, 330.0);
    final targetAspect = widget.allowAspectSelection
        ? _aspectOptions[_aspectIdx].$2
        : 1.0;

    final double cropW;
    final double cropH;
    if (targetAspect >= 1.0) {
      cropW = maxBox;
      cropH = maxBox / targetAspect;
    } else {
      cropH = maxBox;
      cropW = maxBox * targetAspect;
    }

    double imgW = cropW;
    double imgH = cropH;
    if (_imageSize != null && _imageSize!.width > 0 && _imageSize!.height > 0) {
      final imgAspect = _imageSize!.width / _imageSize!.height;
      if (imgAspect >= targetAspect) {
        imgH = cropH;
        imgW = cropH * imgAspect;
      } else {
        imgW = cropW;
        imgH = cropW / imgAspect;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.xmark),
          onPressed: () => Navigator.of(context).pop(null),
        ),
        title: const Text('crop photo'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveCropped,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                shape: const StadiumBorder(),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('done'),
            ),
          ),
        ],
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Center(
            child: SizedBox(
              width: cropW,
              height: cropH,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      widget.isCircleGuide ? 24 : 18,
                    ),
                    child: RepaintBoundary(
                      key: _repaintKey,
                      child: SizedBox(
                        width: cropW,
                        height: cropH,
                        child: InteractiveViewer(
                          transformationController: _transformCtrl,
                          constrained: false,
                          minScale: 1.0,
                          maxScale: 4.5,
                          boundaryMargin: EdgeInsets.zero,
                          child: SizedBox(
                            width: imgW,
                            height: imgH,
                            child: Image.file(
                              File(widget.imagePath),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: cropW,
                      height: cropH,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          widget.isCircleGuide ? 24 : 18,
                        ),
                        border: Border.all(
                          color: AppColors.dustyRose,
                          width: 2,
                        ),
                      ),
                      child: widget.isCircleGuide
                          ? Center(
                              child: Container(
                                width: cropW - 8,
                                height: cropH - 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withAlpha(200),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.allowAspectSelection) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_aspectOptions.length, (i) {
                final active = _aspectIdx == i;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(_aspectOptions[i].$1),
                    selected: active,
                    selectedColor: AppColors.dustyRose.withAlpha(140),
                    onSelected: (_) {
                      setState(() {
                        _aspectIdx = i;
                        _transformCtrl.value = Matrix4.identity();
                      });
                    },
                  ),
                );
              }),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'pinch to zoom & drag to adjust',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _transformCtrl.value = Matrix4.identity(),
            icon: const Icon(CupertinoIcons.refresh, size: 16),
            label: const Text('reset'),
          ),
        ],
      ),
    );
  }
}
