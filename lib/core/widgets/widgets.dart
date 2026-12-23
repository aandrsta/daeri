import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

export 'daeri_avatar.dart';
export 'daeri_cached_image.dart';
export 'daeri_toast.dart';
export 'emoji_picker_sheet.dart';
export 'fullscreen_image_viewer.dart';
export 'location_weather_widgets.dart';
export 'media_attachment_composer.dart';
export 'pixel_sprites.dart';
export 'pixel_ui.dart';
export 'profile_photo_cropper.dart';
export 'raid_key_popup.dart';
export 'scrapbook_paper.dart';
export 'song_attachment_card.dart';
export 'video_attachment_player.dart';
export 'voice_note_player.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DaeriCard — Rounded soft card
// ─────────────────────────────────────────────────────────────────────────────
class DaeriCard extends StatelessWidget {
  const DaeriCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final radius = borderRadius ?? BorderRadius.circular(16);
    final hairlineColor = (c.isDark ? Colors.white : Colors.black).withAlpha(
      c.isDark ? 18 : 12,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).cardTheme.color ?? c.cardBg,
        borderRadius: radius,
        border: Border.all(color: hairlineColor, width: 0.5),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashFactory: NoSplash.splashFactory,
          splashColor: Colors.transparent,
          highlightColor: onTap != null
              ? AppColors.dustyRose.withAlpha(c.isDark ? 22 : 28)
              : Colors.transparent,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriChip — Cute pill chip
// ─────────────────────────────────────────────────────────────────────────────
class DaeriChip extends StatelessWidget {
  const DaeriChip({
    super.key,
    required this.label,
    this.color,
    this.textColor,
    this.labelStyle,
    this.onTap,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final TextStyle? labelStyle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color ?? AppColors.dustyRose.withAlpha(c.isDark ? 60 : 80),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: (labelStyle ?? AppTextStyles.labelSmall).copyWith(
            color: textColor ?? c.roseText,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MoodBubble — Emotion selector bubble
// ─────────────────────────────────────────────────────────────────────────────
class MoodBubble extends StatelessWidget {
  const MoodBubble({
    super.key,
    required this.emoji,
    required this.label,
    required this.color,
    this.isSelected = false,
    this.onTap,
    this.size = 64,
  });

  final String emoji;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        width: size,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: color.withAlpha(isSelected ? 220 : 80),
                shape: BoxShape.circle,
                border: isSelected
                    ? Border.all(color: color, width: 2.5)
                    : null,
                boxShadow: isSelected
                    ? [BoxShadow(color: color.withAlpha(80), blurRadius: 12, offset: const Offset(0, 4))]
                    : [],
              ),
              child: Center(
                child: Text(emoji, style: TextStyle(fontSize: size * 0.44)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTextStyles.caption.copyWith(
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected
                    ? context.daeriColors.textPrimary
                    : context.daeriColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriSectionHeader
// ─────────────────────────────────────────────────────────────────────────────
class DaeriSectionHeader extends StatelessWidget {
  const DaeriSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppTextStyles.captionOf(context),
                ),
              ],
            ],
          ),
        ),
        if (action case final Widget a) a,
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriEmptyState
// ─────────────────────────────────────────────────────────────────────────────
class DaeriEmptyState extends StatelessWidget {
  const DaeriEmptyState({
    super.key,
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(title,
                style: AppTextStyles.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: AppTextStyles.mutedOf(context),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// StarRating
// ─────────────────────────────────────────────────────────────────────────────
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.size = 16,
    this.color = AppColors.moodHappy,
    this.onChanged,
  });

  final double rating;
  final int maxRating;
  final double size;
  final Color color;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxRating, (i) {
        final filled = rating >= i + 1;
        final half = !filled && rating >= i + 0.5;
        return GestureDetector(
          onTap: onChanged != null ? () => onChanged!(i + 1.0) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Icon(
              filled
                  ? Icons.star_rounded
                  : half
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded,
              size: size,
              color: color,
            ),
          ),
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriFloatingAddButton — Reusable floating "+" button across the app
// ─────────────────────────────────────────────────────────────────────────────
class DaeriFloatingAddButton extends StatelessWidget {
  const DaeriFloatingAddButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'add new',
    this.heroTag,
  });

  final VoidCallback onPressed;
  final String tooltip;
  final Object? heroTag;

  static const _diameter = 54.0;

  /// Let the last row scroll above both the floating tab bar and this button.
  static double scrollClearance(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom +
      _diameter +
      2 * kFloatingActionButtonMargin;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.roseDark.withAlpha(c.isDark ? 70 : 85),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: CupertinoButton(
              padding: EdgeInsets.zero,
              borderRadius: BorderRadius.circular(_diameter / 2),
              color: AppColors.roseDark.withAlpha(c.isDark ? 195 : 210),
              onPressed: () {
                HapticFeedback.lightImpact();
                onPressed();
              },
              child: Container(
                width: _diameter,
                height: _diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withAlpha(c.isDark ? 55 : 140),
                  ),
                ),
                child: const Icon(
                  CupertinoIcons.add,
                  size: 26,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DaeriSearchField extends StatelessWidget {
  const DaeriSearchField({
    super.key,
    required this.placeholder,
    required this.onChanged,
  });

  final String placeholder;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final text = Theme.of(context).textTheme.bodyLarge!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: CupertinoSearchTextField(
        autofocus: true,
        placeholder: placeholder,
        placeholderStyle: text.copyWith(
          color: c.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        style: text.copyWith(color: c.textPrimary),
        itemColor: c.textSecondary,
        cursorColor: c.roseText,
        backgroundColor: c.textPrimary.withAlpha(c.isDark ? 24 : 16),
        borderRadius: BorderRadius.circular(12),
        onChanged: (query) => onChanged(query.trim()),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriSegmentBar — Reusable pill segment tab bar (Home, Media, Health, etc.)
// ─────────────────────────────────────────────────────────────────────────────
class DaeriSegmentOption<T> {
  const DaeriSegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

class DaeriSegmentBar<T extends Object> extends StatelessWidget {
  const DaeriSegmentBar({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.activeColor,
    this.backgroundColor,
    this.labelStyle,
    this.padding = const EdgeInsets.all(3),
  });

  final List<DaeriSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color? activeColor;
  final Color? backgroundColor;
  final TextStyle? labelStyle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final style = labelStyle ?? Theme.of(context).textTheme.labelLarge!;
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: selected,
        padding: padding,
        backgroundColor:
            backgroundColor ??
            (c.isDark ? c.surfaceAlt : c.divider.withAlpha(190)),
        thumbColor:
            activeColor ??
            (c.isDark
                ? Color.alphaBlend(Colors.white.withAlpha(35), c.surfaceAlt)
                : c.cardBg),
        onValueChanged: (value) {
          if (value == null || value == selected) return;
          HapticFeedback.selectionClick();
          onChanged(value);
        },
        children: {
          for (final option in options)
            option.value: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              child: Text(
                option.label,
                textAlign: TextAlign.center,
                style: style.copyWith(
                  color: option.value == selected
                      ? c.textPrimary
                      : c.textSecondary,
                  fontWeight: option.value == selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriFilterChip — Selectable pastel pill chip (Home, Badges, Profile, Pickers)
// ─────────────────────────────────────────────────────────────────────────────
class DaeriFilterChip extends StatelessWidget {
  const DaeriFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor = AppColors.roseDark,
    this.activeTextColor = Colors.white,
    this.unselectedColor,
    this.showCheckmark = false,
    this.icon,
    this.leading,
    this.trailingIcon,
    this.onTrailingTap,
    this.labelStyle,
    this.padding = const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color activeColor;
  final Color activeTextColor;
  final Color? unselectedColor;
  final bool showCheckmark;
  final IconData? icon;
  final Widget? leading;
  final IconData? trailingIcon;
  final VoidCallback? onTrailingTap;
  final TextStyle? labelStyle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final fgColor = selected ? activeTextColor : c.textSecondary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        curve: Curves.easeOutCubic,
        padding: padding,
        decoration: BoxDecoration(
          color: selected ? activeColor : (unselectedColor ?? c.cardBg),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? activeColor : c.divider,
            width: 1.2,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: activeColor.withAlpha(c.isDark ? 55 : 42),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : const [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showCheckmark && selected) ...[
              Icon(Icons.check_rounded, size: 14, color: fgColor),
              const SizedBox(width: 5),
            ] else if (leading != null) ...[
              leading!,
              const SizedBox(width: 5),
            ] else if (icon != null) ...[
              Icon(icon, size: 13.5, color: fgColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: (labelStyle ??
                      AppTextStyles.labelLarge.copyWith(fontSize: 12.2))
                  .copyWith(
                    color: fgColor,
                    fontWeight: labelStyle?.fontWeight ??
                        (selected ? FontWeight.w800 : FontWeight.w600),
                  ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onTrailingTap ?? onTap,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(trailingIcon, size: 12.5, color: fgColor),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriIconBadge — Pastel icon container (Settings, Profile, Expenses)
// ─────────────────────────────────────────────────────────────────────────────
class DaeriIconBadge extends StatelessWidget {
  const DaeriIconBadge({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 36,
    this.iconSize = 18,
    this.borderRadius = 12,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DaeriSheetHandle & showDaeriBottomSheet — Standard modal sheet wrapper
// ─────────────────────────────────────────────────────────────────────────────
class DaeriSheetHandle extends StatelessWidget {
  const DaeriSheetHandle({super.key, this.width = 36});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: width,
        height: 5,
        decoration: BoxDecoration(
          color: context.daeriColors.textHint.withAlpha(90),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

Future<T?> showDaeriBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  Color? backgroundColor,
  double topRadius = 24,
  bool isScrollControlled = true,
  bool useRootNavigator = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    backgroundColor: backgroundColor ?? context.daeriColors.cardBg,
    sheetAnimationStyle: const AnimationStyle(
      duration: Duration(milliseconds: 340),
      reverseDuration: Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(topRadius)),
    ),
    builder: builder,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// showDaeriDatePicker & showDaeriTimePicker — iOS Wheel Pickers
// ─────────────────────────────────────────────────────────────────────────────
Future<DateTime?> showDaeriDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  var selected = initialDate;
  if (selected.isBefore(firstDate)) selected = firstDate;
  if (selected.isAfter(lastDate)) selected = lastDate;

  return showDaeriBottomSheet<DateTime>(
    context,
    builder: (ctx) {
      final c = ctx.daeriColors;
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'cancel',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const DaeriSheetHandle(),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop(selected);
                    },
                    child: Text(
                      'done',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: c.roseText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: selected,
                minimumDate: firstDate,
                maximumDate: lastDate,
                onDateTimeChanged: (d) => selected = d,
              ),
            ),
          ],
        ),
      );
    },
  );
}

Future<TimeOfDay?> showDaeriTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) async {
  final now = DateTime.now();
  var selected = DateTime(
    now.year,
    now.month,
    now.day,
    initialTime.hour,
    initialTime.minute,
  );

  return showDaeriBottomSheet<TimeOfDay>(
    context,
    builder: (ctx) {
      final c = ctx.daeriColors;
      return SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'cancel',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const DaeriSheetHandle(),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(ctx).pop(
                        TimeOfDay(hour: selected.hour, minute: selected.minute),
                      );
                    },
                    child: Text(
                      'done',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: c.roseText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: selected,
                onDateTimeChanged: (d) => selected = d,
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// HealthTagFilterPill — Compact popup tag selector matching the `sort:` pill
// ─────────────────────────────────────────────────────────────────────────────
class HealthTagFilterPill extends StatelessWidget {
  const HealthTagFilterPill({
    super.key,
    required this.tags,
    required this.selectedTagId,
    required this.onChanged,
  });

  static const _allSentinel = '__all_health_tags__';

  final List<HealthTag> tags;
  final String? selectedTagId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();
    final c = context.daeriColors;
    final activeTag = selectedTagId == null
        ? null
        : tags.where((t) => t.id == selectedTagId).firstOrNull;
    final activeColor = activeTag != null ? Color(activeTag.color) : null;

    return PopupMenuButton<String>(
      onSelected: (val) => onChanged(val == _allSentinel ? null : val),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: _allSentinel,
          child: Row(
            children: [
              Icon(
                selectedTagId == null
                    ? CupertinoIcons.checkmark_alt
                    : CupertinoIcons.tag,
                size: 14,
                color: selectedTagId == null ? AppColors.roseDark : c.textHint,
              ),
              const SizedBox(width: 8),
              const Text('all tags'),
            ],
          ),
        ),
        ...tags.map((tag) {
          final isSelected = tag.id == selectedTagId;
          return PopupMenuItem<String>(
            value: tag.id,
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: Color(tag.color),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '#${tag.name}',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    CupertinoIcons.checkmark_alt,
                    size: 14,
                    color: AppColors.roseDark,
                  ),
              ],
            ),
          );
        }),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: activeColor != null
              ? activeColor.withAlpha(c.isDark ? 65 : 95)
              : c.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: activeColor ?? c.divider),
        ),
        child: Text(
          activeTag != null ? 'tag: #${activeTag.name}' : 'tag: all',
          style: AppTextStyles.labelSmall.copyWith(
            color: activeTag != null ? c.textPrimary : null,
            fontWeight: activeTag != null ? FontWeight.w700 : null,
          ),
        ),
      ),
    );
  }
}
