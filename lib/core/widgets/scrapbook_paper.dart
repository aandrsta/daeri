import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';

/// Vector-painted stationery background (zero image assets) for Scrapbook Albums
/// and exported Scrapbook Collages.
class ScrapbookPaperBackground extends StatelessWidget {
  const ScrapbookPaperBackground({
    super.key,
    required this.theme,
    required this.child,
    this.forceLightPaper = false,
  });

  final ScrapbookPaperTheme theme;
  final Widget child;
  final bool forceLightPaper;

  static Color baseColorFor(ScrapbookPaperTheme theme, bool isDark) {
    if (isDark) {
      return switch (theme) {
        ScrapbookPaperTheme.cream => AppColors.paperCreamDark,
        ScrapbookPaperTheme.blushGrid => AppColors.paperBlushDark,
        ScrapbookPaperTheme.lavenderDot => AppColors.paperLavenderDark,
        ScrapbookPaperTheme.sageLined => AppColors.paperSageDark,
      };
    }
    return switch (theme) {
      ScrapbookPaperTheme.cream => AppColors.paperCreamLight,
      ScrapbookPaperTheme.blushGrid => AppColors.paperBlushLight,
      ScrapbookPaperTheme.lavenderDot => AppColors.paperLavenderLight,
      ScrapbookPaperTheme.sageLined => AppColors.paperSageLight,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = forceLightPaper ? false : context.isDark;
    return CustomPaint(
      painter: _PaperPatternPainter(theme: theme, isDark: isDark),
      child: child,
    );
  }
}

class _PaperPatternPainter extends CustomPainter {
  const _PaperPatternPainter({required this.theme, required this.isDark});

  final ScrapbookPaperTheme theme;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = ScrapbookPaperBackground.baseColorFor(theme, isDark);
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    switch (theme) {
      case ScrapbookPaperTheme.cream:
        final grain = Paint()
          ..color = (isDark ? Colors.white : AppColors.amberDark).withAlpha(12)
          ..strokeWidth = 1;
        for (double y = 18; y < size.height; y += 36) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), grain);
        }
      case ScrapbookPaperTheme.blushGrid:
        final grid = Paint()
          ..color = AppColors.roseDark.withAlpha(isDark ? 28 : 34)
          ..strokeWidth = 0.8;
        const step = 22.0;
        for (double x = step; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
        }
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
        }
      case ScrapbookPaperTheme.lavenderDot:
        final dot = Paint()
          ..color = AppColors.lavenderDark.withAlpha(isDark ? 60 : 65);
        const step = 20.0;
        for (double x = 14; x < size.width; x += step) {
          for (double y = 14; y < size.height; y += step) {
            canvas.drawCircle(Offset(x, y), 1.3, dot);
          }
        }
      case ScrapbookPaperTheme.sageLined:
        final line = Paint()
          ..color = AppColors.sageDark.withAlpha(isDark ? 38 : 48)
          ..strokeWidth = 0.9;
        for (double y = 26; y < size.height; y += 26) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
        }
        final margin = Paint()
          ..color = AppColors.roseDark.withAlpha(isDark ? 45 : 65)
          ..strokeWidth = 1.1;
        canvas.drawLine(const Offset(28, 0), Offset(28, size.height), margin);
    }
  }

  @override
  bool shouldRepaint(covariant _PaperPatternPainter oldDelegate) =>
      oldDelegate.theme != theme || oldDelegate.isDark != isDark;
}

/// Decorative pastel washi tape strip drawn purely with vector CustomPainter.
class WashiTapeStrip extends StatelessWidget {
  const WashiTapeStrip({
    super.key,
    required this.color,
    this.width = 68,
    this.height = 16,
    this.angle = -0.05,
  });

  final Color color;
  final double width;
  final double height;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: CustomPaint(
        size: Size(width, height),
        painter: _WashiTapePainter(color: color),
      ),
    );
  }
}

class _WashiTapePainter extends CustomPainter {
  const _WashiTapePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    const zig = 3.5;
    path.moveTo(zig, 0);
    path.lineTo(size.width - zig, 0);
    // Serrated right edge
    final steps = math.max(2, (size.height / 4).floor());
    final stepH = size.height / steps;
    for (var i = 0; i < steps; i++) {
      final yMid = (i + 0.5) * stepH;
      final yEnd = (i + 1) * stepH;
      path.lineTo(size.width, yMid);
      path.lineTo(size.width - zig, yEnd);
    }
    path.lineTo(zig, size.height);
    // Serrated left edge
    for (var i = steps - 1; i >= 0; i--) {
      final yMid = (i + 0.5) * stepH;
      final yStart = i * stepH;
      path.lineTo(0, yMid);
      path.lineTo(zig, yStart);
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color.withAlpha(165));

    // Subtle diagonal stripe sheen
    final stripe = Paint()
      ..color = Colors.white.withAlpha(70)
      ..strokeWidth = 2;
    for (double x = 8; x < size.width - 6; x += 12) {
      canvas.drawLine(Offset(x, 0), Offset(x - 5, size.height), stripe);
    }
  }

  @override
  bool shouldRepaint(covariant _WashiTapePainter oldDelegate) =>
      oldDelegate.color != color;
}
