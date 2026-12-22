part of 'settings_screen.dart';

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final dividerColor = (c.isDark ? Colors.white : Colors.black).withAlpha(
      c.isDark ? 20 : 14,
    );
    return DaeriCard(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 0.5,
                thickness: 0.5,
                indent: 58,
                color: dividerColor,
              ),
          ],
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.timeLabel,
    required this.enabled,
    required this.onTapTime,
    required this.onToggle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String timeLabel;
  final bool enabled;
  final VoidCallback onTapTime;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          DaeriIconBadge(
            icon: icon,
            backgroundColor: iconBg,
            iconColor: iconColor,
            size: 30,
            iconSize: 17,
            borderRadius: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.labelLarge.copyWith(fontSize: 14),
            ),
          ),
          GestureDetector(
            onTap: onTapTime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.lavender.withAlpha(65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                timeLabel,
                style: AppTextStyles.labelSmall.copyWith(
                  color: context.daeriColors.lavenderText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CupertinoSwitch(
            value: enabled,
            activeTrackColor: AppColors.roseDark,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}

class _SettingsGroupTile extends StatelessWidget {
  const _SettingsGroupTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    this.isLoading = false,
    this.showChevron = true,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final bool isLoading;
  final bool showChevron;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: onTap != null
          ? AppColors.dustyRose.withAlpha(context.isDark ? 22 : 28)
          : Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            DaeriIconBadge(
              icon: icon,
              backgroundColor: iconBg,
              iconColor: iconColor,
              size: 30,
              iconSize: 17,
              borderRadius: 9,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelLarge.copyWith(fontSize: 14),
              ),
            ),
            if (isLoading)
              const CupertinoActivityIndicator(radius: 9)
            else if (trailing != null)
              trailing!
            else if (showChevron)
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: context.daeriColors.textHint,
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsStatusPill extends StatelessWidget {
  const _SettingsStatusPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor.withAlpha(bgColor == AppColors.roseDark ? 255 : 70),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

