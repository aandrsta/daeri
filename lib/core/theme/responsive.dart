import 'package:material_ui/material_ui.dart';

/// Keeps the app's layout and typography strictly proportional and independent
/// of the OS Font Size setting (`TextScaler.noScaling`).
///
/// When the device's logical width is narrower than [minLogicalWidth] (for
/// example when Android Screen Zoom / Display Size is enlarged or on compact
/// phones), the entire viewport scales down proportionally so the app always
/// renders on at least [minLogicalWidth] logical pixels without clipping or
/// overflowing. On wider screens (`>= minLogicalWidth`), the app renders at
/// crisp 1:1 scale and uses the extra space naturally.
class ResponsiveViewport extends StatelessWidget {
  const ResponsiveViewport({
    super.key,
    required this.child,
    this.minLogicalWidth = kMinLogicalWidth,
    this.minScale = kMinViewportScale,
  });

  /// Minimum logical canvas width guaranteed to every screen.
  /// Matches standard modern Android logical width (412 dp).
  static const double kMinLogicalWidth = 412.0;

  /// Lower bound for viewport down-scaling on ultra-narrow viewports.
  static const double kMinViewportScale = 0.65;

  final Widget child;
  final double minLogicalWidth;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    if (media == null || media.size.width <= 0 || media.size.height <= 0) {
      return child;
    }

    // Never follow OS system font scaling — Daeri uses its own proportional
    // typography so dense pixel/card layouts never break.
    const lockedTextScaler = TextScaler.noScaling;

    if (media.size.width >= minLogicalWidth) {
      return MediaQuery(
        data: media.copyWith(textScaler: lockedTextScaler),
        child: child,
      );
    }

    final scale = (media.size.width / minLogicalWidth).clamp(minScale, 1.0);
    final scaledWidth = media.size.width / scale;
    final scaledHeight = media.size.height / scale;

    final scaledMedia = media.copyWith(
      size: Size(scaledWidth, scaledHeight),
      devicePixelRatio: media.devicePixelRatio * scale,
      padding: media.padding / scale,
      viewPadding: media.viewPadding / scale,
      viewInsets: media.viewInsets / scale,
      systemGestureInsets: media.systemGestureInsets / scale,
      textScaler: lockedTextScaler,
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
  /// Effective text scale factor (locked to 1.0 inside [ResponsiveViewport]).
  double get textScale => MediaQuery.textScalerOf(this).scale(1.0);

  /// Returns an aspect ratio that stays stable at 1.0x and adapts gracefully
  /// if ever rendered outside [ResponsiveViewport] with larger text scaling.
  double adaptiveAspectRatio(double baseRatio) {
    final scale = textScale;
    if (scale <= 1.0) return baseRatio;
    return baseRatio / scale;
  }

  /// Returns a vertical size that stays at [baseHeight] at 1.0x and expands if
  /// ever rendered outside [ResponsiveViewport] with larger text scaling.
  double textScaledHeight(double baseHeight) {
    final scale = textScale;
    if (scale <= 1.0) return baseHeight;
    return baseHeight * scale;
  }
}
