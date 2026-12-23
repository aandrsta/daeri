import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'pixel_ui.dart';

enum DaeriToastType { success, error, info }

/// One transient banner per app window, above routes and modal sheets.
class DaeriToast {
  static final _current = Expando<OverlayEntry>();

  static void show(
    BuildContext context, {
    required String message,
    DaeriToastType type = DaeriToastType.success,
    Duration duration = const Duration(milliseconds: 2400),
    double? topOffset,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    // An entry inserted earlier in this frame may not be mounted yet.
    _current[overlay]
      ?..remove()
      ..dispose();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastBanner(
        message: message.toLowerCase(),
        type: type,
        duration: duration,
        topOffset: topOffset ?? 8,
        onDismissed: () {
          if (_current[overlay] != entry) return;
          _current[overlay] = null;
          entry.remove();
          entry.dispose();
        },
      ),
    );
    _current[overlay] = entry;
    overlay.insert(entry);
  }
}

class _ToastBanner extends StatefulWidget {
  const _ToastBanner({
    required this.message,
    required this.type,
    required this.duration,
    required this.topOffset,
    required this.onDismissed,
  });

  final String message;
  final DaeriToastType type;
  final Duration duration;
  final double topOffset;
  final VoidCallback onDismissed;

  @override
  State<_ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<_ToastBanner>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 180),
  );
  late final _slide = Tween(
    begin: const Offset(0, -1.25),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(_controller);
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
    final duration = MediaQuery.accessibleNavigationOf(context)
        ? widget.duration * 2
        : widget.duration;
    _timer = Timer(duration, _dismiss);
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _controller.reverse();
    }
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.viewPaddingOf(context);
    return Positioned(
      top: insets.top + widget.topOffset,
      left: insets.left + 16,
      right: insets.right + 16,
      child: Center(
        child: SlideTransition(
          position: _slide,
          child: FadeTransition(
            opacity: _controller,
            child: Semantics(
              container: true,
              liveRegion: true,
              label: '${widget.type.name}, ${widget.message}',
              onDismiss: _dismiss,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _dismiss,
                child: Dismissible(
                  key: ValueKey(widget.message),
                  direction: DismissDirection.up,
                  resizeDuration: null,
                  onDismissed: (_) => widget.onDismissed(),
                  child: _ToastSurface(
                    message: widget.message,
                    type: widget.type,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastSurface extends StatelessWidget {
  const _ToastSurface({required this.message, required this.type});

  final String message;
  final DaeriToastType type;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final (icon, accent) = switch (type) {
      DaeriToastType.success => (
        CupertinoIcons.checkmark_circle_fill,
        c.sageText,
      ),
      DaeriToastType.error => (
        CupertinoIcons.exclamationmark_circle_fill,
        AppColors.error,
      ),
      DaeriToastType.info => (CupertinoIcons.info_circle_fill, c.lavenderText),
    };
    final surface = type == DaeriToastType.error
        ? (c.isDark ? AppColors.toastErrorDark : AppColors.toastErrorLight)
        : c.cardBg;
    final radius = BorderRadius.circular(24);
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(c.isDark ? 65 : 28),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
            decoration: BoxDecoration(
              color: MediaQuery.highContrastOf(context)
                  ? surface
                  : surface.withAlpha(225),
              borderRadius: radius,
              border: Border.all(
                color: Colors.white.withAlpha(c.isDark ? 42 : 190),
                width: 0.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: accent),
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: c.textPrimary,
                      fontSize: 14,
                      height: 1.3,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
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
          style: AppTextStyles.titleMedium.copyWith(
            fontWeight: FontWeight.w800,
          ),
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
