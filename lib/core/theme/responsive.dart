import 'package:material_ui/material_ui.dart';

/// Scales the entire viewport proportionally against a reference logical width
/// so UI elements keep rational proportions regardless of OS Screen Zoom
/// (Display Size), while clamping [MediaQueryData.textScaler] to a safe range
/// so OS Font Size adjustments stay legible without breaking layouts.
class ResponsiveViewport extends StatelessWidget {
  const ResponsiveViewport({
    super.key,
    required this.child,
    this.designWidth = kDesignWidth,
    this.minScale = kMinViewportScale,
    this.maxScale = kMaxViewportScale,
    this.minTextScale = kMinTextScale,
    this.maxTextScale = kMaxTextScale,
  });

  /// Reference logical width (standard modern portrait phone).
  static const double kDesignWidth = 390.0;

  /// Lower bound for viewport scaling (guards ultra-narrow/max-zoom screens).
  static const double kMinViewportScale = 0.72;

  /// Upper bound for viewport scaling (guards tablets/foldables from giant UI).
  static const double kMaxViewportScale = 1.20;

  /// Safe lower/upper bounds for system font size scaling.
  static const double kMinTextScale = 0.85;
  static const double kMaxTextScale = 1.15;

  final Widget child;
  final double designWidth;
  final double minScale;
  final double maxScale;
  final double minTextScale;
  final double maxTextScale;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    if (media == null || media.size.width <= 0 || media.size.height <= 0) {
      return child;
    }

    final scale = (media.size.width / designWidth).clamp(minScale, maxScale);
    final clampedTextScaler = media.textScaler.clamp(
      minScaleFactor: minTextScale,
      maxScaleFactor: maxTextScale,
    );

    if ((scale - 1.0).abs() < 0.005) {
      return MediaQuery(
        data: media.copyWith(textScaler: clampedTextScaler),
        child: child,
      );
    }

    final scaledWidth = media.size.width / scale;
    final scaledHeight = media.size.height / scale;

    final scaledMedia = media.copyWith(
      size: Size(scaledWidth, scaledHeight),
      devicePixelRatio: media.devicePixelRatio * scale,
      padding: media.padding / scale,
      viewPadding: media.viewPadding / scale,
      viewInsets: media.viewInsets / scale,
      systemGestureInsets: media.systemGestureInsets / scale,
      textScaler: clampedTextScaler,
    );

    return FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: scaledWidth,
        height: scaledHeight,
        child: MediaQuery(
          data: scaledMedia,
          child: child,
        ),
      ),
    );
  }
}

extension ResponsiveContext on BuildContext {
  /// Effective clamped text scale factor (e.g. 0.85 .. 1.15).
  double get textScale => MediaQuery.textScalerOf(this).scale(1.0);

  /// Shrinks a GridView `childAspectRatio` proportionally when system text
  /// scale is above 1.0 so cards grow taller and avoid vertical text overflow.
  double adaptiveAspectRatio(double baseRatio) {
    final scale = textScale;
    if (scale <= 1.0) return baseRatio;
    return baseRatio / scale;
  }

  /// Scales a vertical dimension (e.g. bar height, tile height) when system
  /// text scale is above 1.0 so text inside has breathing room.
  double textScaledHeight(double baseHeight) {
    final scale = textScale;
    if (scale <= 1.0) return baseHeight;
    return baseHeight * scale;
  }
}
