import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'pixel_ui.dart';

enum DaeriToastType { success, error, info }

/// Top-anchored notification banner with smooth slide + fade animation.
class DaeriToast {
  static OverlayEntry? _current;

  static void show(
    BuildContext context, {
    required String message,
    DaeriToastType type = DaeriToastType.success,
    Duration duration = const Duration(milliseconds: 2400),
    double? topOffset,
  }) {
    if (_current?.mounted == true) {
      _current?.remove();
    }
    _current = null;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => _DaeriToastWidget(
        message: message.toLowerCase(),
        type: type,
        duration: duration,
        topOffset: topOffset,
        onDismissed: () {
          if (_current == entry) {
            if (_current?.mounted == true) {
              _current?.remove();
            }
            _current = null;
          }
        },
      ),
    );

    _current = entry;
    overlay.insert(entry);
  }
}

class _DaeriToastWidget extends StatefulWidget {
  const _DaeriToastWidget({
    required this.message,
    required this.type,
    required this.duration,
    this.topOffset,
    required this.onDismissed,
  });

  final String message;
  final DaeriToastType type;
  final Duration duration;
  final double? topOffset;
  final VoidCallback onDismissed;

  @override
  State<_DaeriToastWidget> createState() => _DaeriToastWidgetState();
}

class _DaeriToastWidgetState extends State<_DaeriToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);

    _ctrl.forward();
    _dismissTimer = Timer(widget.duration, () async {
      if (!mounted) return;
      await _ctrl.reverse();
      if (mounted) widget.onDismissed();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final topPad = MediaQuery.of(context).padding.top;
    final (bgColor, icon, iconColor) = switch (widget.type) {
      DaeriToastType.success => (
        c.cardBg,
        CupertinoIcons.checkmark_circle_fill,
        c.sageText,
      ),
      DaeriToastType.error => (
        c.isDark ? AppColors.toastErrorDark : AppColors.toastErrorLight,
        CupertinoIcons.exclamationmark_circle_fill,
        AppColors.error,
      ),
      DaeriToastType.info => (
        c.cardBg,
        CupertinoIcons.sparkles,
        c.roseText,
      ),
    };

    return Positioned(
      top: topPad + (widget.topOffset ?? (kToolbarHeight + 58)),
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _fade,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.type == DaeriToastType.error
                        ? AppColors.error.withAlpha(80)
                        : AppColors.dustyRose.withAlpha(140),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(18),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: iconColor),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        widget.message,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontSize: 13.5,
                          color: c.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable pastel confirmation dialog for destructive actions.
Future<bool> showDaeriConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'delete',
  String cancelLabel = 'cancel',
  bool isDestructive = true,
  bool usePixelFont = false,
}) async {
  final result = await showCupertinoDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final c = ctx.daeriColors;
      return CupertinoAlertDialog(
        title: Text(
          title.toLowerCase(),
          style: usePixelFont
              ? PixelText.style(fontSize: 13.5, fontWeight: FontWeight.w800)
              : AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            message.toLowerCase(),
            style: usePixelFont
                ? PixelText.style(
                    fontSize: 11,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  )
                : AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              cancelLabel.toLowerCase(),
              style: usePixelFont
                  ? PixelText.style(fontSize: 11, color: c.textSecondary)
                  : AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
            ),
          ),
          CupertinoDialogAction(
            isDestructiveAction: isDestructive,
            isDefaultAction: !isDestructive,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              confirmLabel.toLowerCase(),
              style: usePixelFont
                  ? PixelText.style(
                      fontSize: 11,
                      color: isDestructive ? AppColors.error : c.roseText,
                    )
                  : AppTextStyles.labelLarge.copyWith(
                      color: isDestructive ? AppColors.error : c.roseText,
                      fontWeight: FontWeight.w700,
                    ),
            ),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Reusable pastel single-line input dialog. Returns the entered string (or
/// `null` if cancelled).
Future<String?> showDaeriInputDialog(
  BuildContext context, {
  required String title,
  String initialValue = '',
  String? hintText,
  String? prefixText,
  String confirmLabel = 'save',
  String cancelLabel = 'cancel',
  TextInputType keyboardType = TextInputType.text,
  List<TextInputFormatter>? inputFormatters,
}) async {
  final ctrl = TextEditingController(text: initialValue);
  final result = await showCupertinoDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final c = ctx.daeriColors;
      return CupertinoAlertDialog(
        title: Text(
          title.toLowerCase(),
          style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: ctrl,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            autofocus: true,
            placeholder: hintText?.toLowerCase(),
            prefix: prefixText != null
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      prefixText,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  )
                : null,
            style: AppTextStyles.bodyLarge.copyWith(color: c.textPrimary),
            placeholderStyle: AppTextStyles.bodyMedium.copyWith(
              color: c.textHint,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: c.isDark ? AppColors.darkSurfaceAlt : c.scaffoldBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: c.divider, width: 0.6),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              cancelLabel.toLowerCase(),
              style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
            ),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: Text(
              confirmLabel.toLowerCase(),
              style: AppTextStyles.labelLarge.copyWith(
                color: c.roseText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    },
  );
  ctrl.dispose();
  return result;
}
