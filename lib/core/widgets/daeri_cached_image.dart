import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../utils/daeri_cache.dart';

/// Offline-first, memory-light image widget backed by [DaeriCacheService].
///
/// - Handles both local file paths and `http(s)` URLs seamlessly.
/// - Serves remote images from local disk cache immediately (even offline).
/// - Applies `cacheWidth` / `cacheHeight` based on widget size & device pixel
///   ratio so decoded bitmaps use minimal RAM during scrolling.
class DaeriCachedImage extends StatefulWidget {
  const DaeriCachedImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.cacheService,
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final DaeriCacheService? cacheService;

  @override
  State<DaeriCachedImage> createState() => _DaeriCachedImageState();
}

class _DaeriCachedImageState extends State<DaeriCachedImage> {
  File? _resolvedFile;
  bool _failed = false;

  DaeriCacheService get _cache =>
      widget.cacheService ?? DaeriCacheService.instance;

  bool get _isRemote =>
      widget.source.startsWith('http://') ||
      widget.source.startsWith('https://');

  @override
  void initState() {
    super.initState();
    _loadSource();
  }

  @override
  void didUpdateWidget(covariant DaeriCachedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _resolvedFile = null;
      _failed = false;
      _loadSource();
    }
  }

  void _loadSource() {
    final src = widget.source.trim();
    if (src.isEmpty) {
      _failed = true;
      return;
    }
    if (!_isRemote) {
      final f = File(src);
      if (f.existsSync()) {
        _resolvedFile = f;
      } else {
        _failed = true;
      }
      return;
    }

    final syncHit = _cache.peekCachedImageSync(src);
    if (syncHit != null) {
      _resolvedFile = syncHit;
      return;
    }

    _cache.getOrFetchImage(src).then((file) {
      if (!mounted || widget.source.trim() != src) return;
      setState(() {
        _resolvedFile = file;
        _failed = file == null;
      });
    });
  }

  int? _scaledPixels(double? logical, double dpr) {
    if (logical == null || !logical.isFinite || logical <= 0) return null;
    return (logical * dpr).round().clamp(32, 1200);
  }

  Widget _fallback() =>
      widget.placeholder ??
      SizedBox(
        width: widget.width,
        height: widget.height,
      );

  @override
  Widget build(BuildContext context) {
    final file = _resolvedFile;
    if (_failed || file == null) {
      return _fallback();
    }
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final cw = _scaledPixels(widget.width, dpr);
    final ch = _scaledPixels(widget.height, dpr);
    return Image.file(
      file,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      cacheWidth: cw,
      cacheHeight: cw == null ? ch : null,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
