import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import '../utils/desktop_window_helper.dart';

/// Custom desktop window title bar replacing the cramped native OS chrome.
///
/// Gives the Daeri icon and title comfortable vertical & horizontal breathing
/// room, adapts to light/dark themes, supports native window dragging and
/// double-click maximize/restore, and exposes clean Windows caption buttons.
class DesktopTitleBar extends StatelessWidget {
  const DesktopTitleBar({
    super.key,
    this.onStartDragging,
    this.onMinimize,
    this.onToggleMaximize,
    this.onClose,
  });

  static const double height = 42;

  final VoidCallback? onStartDragging;
  final VoidCallback? onMinimize;
  final VoidCallback? onToggleMaximize;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;

    return Material(
      color: c.cardBg,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.cardBg,
          border: Border(bottom: BorderSide(color: c.divider, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (_) =>
                    (onStartDragging ?? DesktopWindowHelper.startDragging)(),
                onDoubleTap:
                    onToggleMaximize ?? DesktopWindowHelper.toggleMaximize,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: c.divider,
                            width: 0.8,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 22,
                          height: 22,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'daeri',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: c.textPrimary,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _WindowCaptionButton(
              tooltip: 'minimize',
              icon: Icons.remove_rounded,
              iconSize: 16,
              onPressed: onMinimize ?? DesktopWindowHelper.minimize,
            ),
            ValueListenableBuilder<bool>(
              valueListenable: DesktopWindowHelper.isMaximizedNotifier,
              builder: (_, isMaximized, _) => _WindowCaptionButton(
                tooltip: isMaximized ? 'restore' : 'maximize',
                icon: isMaximized
                    ? Icons.filter_none_rounded
                    : Icons.crop_square_rounded,
                iconSize: isMaximized ? 13.5 : 15,
                onPressed:
                    onToggleMaximize ?? DesktopWindowHelper.toggleMaximize,
              ),
            ),
            _WindowCaptionButton(
              tooltip: 'close',
              icon: Icons.close_rounded,
              iconSize: 16,
              isClose: true,
              onPressed: onClose ?? DesktopWindowHelper.close,
            ),
          ],
        ),
      ),
    );
  }
}

class _WindowCaptionButton extends StatefulWidget {
  const _WindowCaptionButton({
    required this.tooltip,
    required this.icon,
    required this.iconSize,
    required this.onPressed,
    this.isClose = false,
  });

  final String tooltip;
  final IconData icon;
  final double iconSize;
  final VoidCallback onPressed;
  final bool isClose;

  @override
  State<_WindowCaptionButton> createState() => _WindowCaptionButtonState();
}

class _WindowCaptionButtonState extends State<_WindowCaptionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final bg = _hovered
        ? (widget.isClose
            ? AppColors.error
            : AppColors.dustyRose.withAlpha(c.isDark ? 45 : 70))
        : Colors.transparent;
    final fg = _hovered && widget.isClose ? Colors.white : c.textSecondary;

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 44,
            height: DesktopTitleBar.height,
            color: bg,
            alignment: Alignment.center,
            child: Icon(widget.icon, size: widget.iconSize, color: fg),
          ),
        ),
      ),
    );
  }
}
