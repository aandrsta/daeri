import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Offline-first retro pixel typography helper backed by bundled
/// `DepartureMono` (`assets/fonts/DepartureMono-Regular.otf`). Omits hardcoded
/// color by default so it inherits `DefaultTextStyle` (`onSurface`) in both
/// light and dark modes.
class PixelText {
  PixelText._();

  static TextStyle style({
    double fontSize = 12,
    Color? color,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 0.2,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'DepartureMono',
      fontFamilyFallback: const ['monospace', 'Nunito', 'DaeriEmoji'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}

/// Retro 16-bit pastel container with crisp 2px border and hard pixel shadow.
class PixelBox extends StatelessWidget {
  const PixelBox({
    super.key,
    required this.child,
    this.color,
    this.borderColor,
    this.shadowColor,
    this.padding = const EdgeInsets.all(12),
    this.borderWidth = 2,
    this.shadowOffset = 3,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final Color? color;
  final Color? borderColor;
  final Color? shadowColor;
  final EdgeInsetsGeometry padding;
  final double borderWidth;
  final double shadowOffset;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor ?? c.pixelBorder,
          width: borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor ?? c.pixelShadow,
            offset: Offset(shadowOffset, shadowOffset),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null && onLongPress == null) return box;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: box,
    );
  }
}

/// Tactile pixel-art button with hard drop shadow.
class PixelButton extends StatelessWidget {
  const PixelButton({
    super.key,
    required this.label,
    required this.onTap,
    this.backgroundColor = AppColors.roseDark,
    this.foregroundColor = Colors.white,
    this.borderColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.fontSize = 11.5,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final active = enabled && onTap != null;
    final effectiveBorder = borderColor ?? c.pixelButtonBorder;
    final bg = active ? backgroundColor : c.divider;
    final fg = active ? foregroundColor : c.textHint;

    return GestureDetector(
      onTap: active ? onTap : null,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? effectiveBorder : c.textHint.withAlpha(100),
            width: 2,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: effectiveBorder.withAlpha(90),
                    offset: const Offset(2, 2),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: PixelText.style(
            fontSize: fontSize,
            color: fg,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Chunky retro HP / EXP progress bar with pixel border.
class PixelProgressBar extends StatelessWidget {
  const PixelProgressBar({
    super.key,
    required this.value,
    required this.fillColor,
    this.backgroundColor,
    this.borderColor,
    this.height = 10,
  });

  final double value;
  final Color fillColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final clamped = value.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? c.pixelBarBg,
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: borderColor ?? c.pixelBorder, width: 1.5),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: clamped,
        child: Container(decoration: BoxDecoration(color: fillColor)),
      ),
    );
  }
}
