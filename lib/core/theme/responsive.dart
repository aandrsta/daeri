import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';

/// User-selectable proportional UI scale presets.
///
/// Defaults to [cozy] (`92%`) so cards, text, buttons, and icons feel balanced
/// and crisp on modern phones without feeling oversized.
enum UiScalePreset {
  compact('compact', 'compact', 0.85),
  cozy('cozy', 'cozy', 0.92),
  standard('standard', 'standard', 1.0);

  const UiScalePreset(this.key, this.label, this.factor);

  final String key;
  final String label;
  final double factor;

  int get percent => (factor * 100).round();

  static UiScalePreset fromKey(String? raw) {
    for (final preset in UiScalePreset.values) {
      if (preset.key == raw) return preset;
    }
    return UiScalePreset.cozy;
  }
}

/// Keeps the app's layout and typography strictly proportional and independent
/// of the OS Font Size setting (`TextScaler.noScaling`).
///
/// Applies the chosen [scaleFactor] (e.g. `0.85`, `0.92`, `1.0`) across the
/// entire viewport and guarantees at least [minLogicalWidth] logical pixels on
/// narrow or zoomed screens without clipping or overflowing.
class ResponsiveViewport extends StatelessWidget {
  const ResponsiveViewport({
    super.key,
    required this.child,
    this.minLogicalWidth = kMinLogicalWidth,
    this.minScale = kMinViewportScale,
    this.scaleFactor = 1.0,
  });

  /// Minimum logical canvas width guaranteed to every screen.
  /// Matches standard modern Android logical width (412 dp).
  static const double kMinLogicalWidth = 412.0;

  /// Breakpoint where desktop adaptive layout (left sidebar/rail) activates.
  static const double kDesktopBreakpoint = 720.0;

  /// Breakpoint where the left desktop sidebar expands to show text labels.
  static const double kExpandedSidebarBreakpoint = 1040.0;

  /// Comfortable max width for centered feed & detail pages on wide monitors.
  static const double kDesktopContentMaxWidth = 860.0;

  /// Wider max width for visual/canvas pages (scrapbook albums, places).
  static const double kDesktopWideCanvasMaxWidth = 1120.0;

  /// Lower bound for viewport down-scaling on ultra-narrow viewports.
  static const double kMinViewportScale = 0.65;

  final Widget child;
  final double minLogicalWidth;
  final double minScale;
  final double scaleFactor;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    if (media == null || media.size.width <= 0 || media.size.height <= 0) {
      return child;
    }

    // Never follow OS system font scaling — Daeri uses its own proportional
    // typography so dense pixel/card layouts never break.
    const lockedTextScaler = TextScaler.noScaling;

    // On desktop-width viewports (>= 720dp), render at native 1:1 pixel ratio
    // so crisp fonts and pixel art never suffer fractional FittedBox blur.
    if (media.size.width >= kDesktopBreakpoint) {
      return MediaQuery(
        data: media.copyWith(textScaler: lockedTextScaler),
        child: child,
      );
    }

    final userScale = scaleFactor.clamp(minScale, 1.0);
    final widthScale = media.size.width < minLogicalWidth
        ? (media.size.width / minLogicalWidth)
        : 1.0;
    final effectiveScale =
        (widthScale < userScale ? widthScale : userScale).clamp(minScale, 1.0);

    if (effectiveScale >= 0.999) {
      return MediaQuery(
        data: media.copyWith(textScaler: lockedTextScaler),
        child: child,
      );
    }

    final scaledWidth = media.size.width / effectiveScale;
    final scaledHeight = media.size.height / effectiveScale;

    final scaledMedia = media.copyWith(
      size: Size(scaledWidth, scaledHeight),
      devicePixelRatio: media.devicePixelRatio * effectiveScale,
      padding: media.padding / effectiveScale,
      viewPadding: media.viewPadding / effectiveScale,
      viewInsets: media.viewInsets / effectiveScale,
      systemGestureInsets: media.systemGestureInsets / effectiveScale,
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

  /// True when the viewport is wide enough for the desktop adaptive layout.
  bool get isDesktopLayout =>
      MediaQuery.sizeOf(this).width >= ResponsiveViewport.kDesktopBreakpoint;

  /// True when the desktop sidebar has room to show expanded labels.
  bool get isExpandedDesktopSidebar =>
      MediaQuery.sizeOf(this).width >=
      ResponsiveViewport.kExpandedSidebarBreakpoint;
}

/// Enables smooth click-and-drag scrolling with mouse and trackpad on desktop
/// in addition to touch, so horizontal chip bars and carousels feel natural.
class DaeriScrollBehavior extends MaterialScrollBehavior {
  const DaeriScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
  };
}
