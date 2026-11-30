import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Pure-Flutter square/circular profile photo cropper.
/// Lets the user pan and pinch-to-zoom, then saves a crisp cropped PNG
/// into the app documents directory.
class ProfilePhotoCropper extends StatefulWidget {
  const ProfilePhotoCropper({super.key, required this.imagePath});

  final String imagePath;

  static Future<String?> crop(BuildContext context, String imagePath) {
    return Navigator.of(context, rootNavigator: true).push<String?>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ProfilePhotoCropper(imagePath: imagePath),
      ),
    );
  }

  @override
  State<ProfilePhotoCropper> createState() => _ProfilePhotoCropperState();
}

class _ProfilePhotoCropperState extends State<ProfilePhotoCropper> {
  final _repaintKey = GlobalKey();
  final _transformCtrl = TransformationController();
  Size? _imageSize;
  bool _isSaving = false;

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
        'avatar_${DateTime.now().millisecondsSinceEpoch}.png',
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
    final cropSize = math.min(screenWidth - 40, 320.0);

    double imgW = cropSize;
    double imgH = cropSize;
    if (_imageSize != null && _imageSize!.width > 0 && _imageSize!.height > 0) {
      final aspect = _imageSize!.width / _imageSize!.height;
      if (aspect >= 1) {
        imgH = cropSize;
        imgW = cropSize * aspect;
      } else {
        imgW = cropSize;
        imgH = cropSize / aspect;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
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
              width: cropSize,
              height: cropSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: RepaintBoundary(
                      key: _repaintKey,
                      child: Container(
                        width: cropSize,
                        height: cropSize,
                        color: Colors.black,
                        child: InteractiveViewer(
                          transformationController: _transformCtrl,
                          constrained: false,
                          minScale: 0.8,
                          maxScale: 4.5,
                          boundaryMargin: EdgeInsets.all(cropSize * 0.5),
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
                  // Circular avatar guide overlay
                  IgnorePointer(
                    child: Container(
                      width: cropSize,
                      height: cropSize,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.dustyRose,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: cropSize - 8,
                          height: cropSize - 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withAlpha(200),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'pinch to zoom & drag to adjust',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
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
