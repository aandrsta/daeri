import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../sync/sync_models.dart';
import '../theme/theme.dart';

/// Navigation item metadata for [DesktopNavSidebar].
class DesktopNavItem {
  const DesktopNavItem({
    required this.icon,
    required this.label,
    required this.shortcutHint,
  });

  final IconData icon;
  final String label;
  final String shortcutHint;
}

/// Adaptive left sidebar (expanded at >= 1040dp, compact rail at 720–1039dp)
/// matching Daeri's soft pastel kawaii aesthetic in both light & dark themes.
class DesktopNavSidebar extends StatelessWidget {
  const DesktopNavSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.expanded,
    required this.onSelect,
    required this.onCompose,
    required this.onOpenSettings,
    this.syncState,
    this.onTapSync,
  });

  final List<DesktopNavItem> items;
  final int selectedIndex;
  final bool expanded;
  final ValueChanged<int> onSelect;
  final VoidCallback onCompose;
  final VoidCallback onOpenSettings;
  final SyncState? syncState;
  final VoidCallback? onTapSync;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final width = expanded ? 216.0 : 76.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: c.cardBg,
        border: Border(right: BorderSide(color: c.divider, width: 1)),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? 14 : 10,
            vertical: 16,
          ),
          child: Column(
            crossAxisAlignment: expanded
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              // Brand header
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: expanded ? 8 : 0,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: expanded
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.dustyRose.withAlpha(
                          c.isDark ? 55 : 110,
                        ),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Center(
                        child: Text('🌸', style: TextStyle(fontSize: 17)),
                      ),
                    ),
                    if (expanded) ...[
                      const SizedBox(width: 10),
                      Text(
                        'daeri',
                        style: AppTextStyles.titleLarge.copyWith(
                          color: c.roseText,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Primary compose CTA
              Tooltip(
                message: 'new daets (ctrl+n)',
                child: Material(
                  color: AppColors.roseDark,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: onCompose,
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 42,
                      width: expanded ? double.infinity : 44,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          if (expanded) ...[
                            const SizedBox(width: 8),
                            Text(
                              'new daets',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Main tab destinations
              Expanded(
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final selected = index == selectedIndex;
                    return _SidebarNavTile(
                      item: item,
                      selected: selected,
                      expanded: expanded,
                      onTap: () => onSelect(index),
                    );
                  },
                ),
              ),

              Divider(color: c.divider, height: 20),

              if (syncState != null && onTapSync != null) ...[
                _SidebarSyncTile(
                  state: syncState!,
                  expanded: expanded,
                  onTap: onTapSync!,
                ),
                const SizedBox(height: 4),
              ],

              // Settings shortcut at footer
              Tooltip(
                message: 'settings (ctrl+,)',
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onOpenSettings,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: expanded ? 10 : 12,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisAlignment: expanded
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Icon(
                            CupertinoIcons.gear,
                            size: 19,
                            color: c.textSecondary,
                          ),
                          if (expanded) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'settings',
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              'ctrl+,',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: c.textHint,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.item,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final DesktopNavItem item;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final bgColor = selected
        ? AppColors.dustyRose.withAlpha(c.isDark ? 55 : 115)
        : Colors.transparent;
    final fgColor = selected ? c.roseText : c.textSecondary;

    return Tooltip(
      message: expanded
          ? item.shortcutHint
          : '${item.label} (${item.shortcutHint})',
      waitDuration: const Duration(milliseconds: 450),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? 12 : 0,
              vertical: 11,
            ),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(item.icon, size: 20, color: fgColor),
                if (expanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: selected ? c.textPrimary : c.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarSyncTile extends StatelessWidget {
  const _SidebarSyncTile({
    required this.state,
    required this.expanded,
    required this.onTap,
  });

  final SyncState state;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final (label, color, icon) = switch (state) {
      SyncState.idle => ('cloud synced', c.sageText, CupertinoIcons.cloud_fill),
      SyncState.syncing => (
        'syncing...',
        c.skyText,
        CupertinoIcons.arrow_2_circlepath,
      ),
      SyncState.waitingForWifi => (
        'wi-fi queue',
        c.goldText,
        CupertinoIcons.cloud_upload,
      ),
      SyncState.conflict => (
        'sync conflict',
        AppColors.error,
        CupertinoIcons.exclamationmark_triangle_fill,
      ),
      SyncState.error => ('sync error', AppColors.error, CupertinoIcons.cloud),
      SyncState.disconnected => (
        'cloud sync',
        c.textHint,
        CupertinoIcons.cloud,
      ),
    };

    return Tooltip(
      message: '$label (ctrl+s)',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? 10 : 12,
              vertical: 9,
            ),
            child: Row(
              mainAxisAlignment: expanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: color),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Centers content inside a readable column on wide desktop screens while
/// remaining a zero-overhead passthrough on mobile viewports.
class DesktopContentFrame extends StatelessWidget {
  const DesktopContentFrame({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveViewport.kDesktopContentMaxWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    if (!context.isDesktopLayout) return child;
    final c = context.daeriColors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSideHairlines = constraints.maxWidth > maxWidth + 24;
        return ColoredBox(
          color: c.scaffoldBg,
          child: Center(
            child: Container(
              constraints: BoxConstraints(maxWidth: maxWidth),
              decoration: showSideHairlines
                  ? BoxDecoration(
                      border: Border.symmetric(
                        vertical: BorderSide(color: c.divider, width: 1),
                      ),
                    )
                  : null,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
