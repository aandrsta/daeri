import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

export 'daeri_toast.dart';
export 'emoji_picker_sheet.dart';
export 'fullscreen_image_viewer.dart';
export 'media_attachment_composer.dart';
export 'pixel_sprites.dart';
export 'pixel_ui.dart';
export 'profile_photo_cropper.dart';
export 'raid_key_popup.dart';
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
    final radius = borderRadius ?? BorderRadius.circular(20);
    return Material(
      color: color ?? AppColors.cardBg,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: AppColors.dustyRose.withAlpha(60),
        highlightColor: AppColors.dustyRose.withAlpha(30),
        child: Padding(padding: padding, child: child),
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
    this.onTap,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: color ?? AppColors.dustyRose.withAlpha(80),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: textColor ?? AppColors.roseDark,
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
                color: isSelected ? AppColors.textPrimary : AppColors.textHint,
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
                Text(subtitle!, style: AppTextStyles.caption),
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
            Text(subtitle,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center),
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
// DaeriFloatingAddButton — Reusable floating "+" button (Home & Habits)
// ─────────────────────────────────────────────────────────────────────────────
class DaeriFloatingAddButton extends StatelessWidget {
  const DaeriFloatingAddButton({
    super.key,
    required this.onPressed,
    this.tooltip = 'Add new',
  });

  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      tooltip: tooltip,
      backgroundColor: AppColors.roseDark,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: const CircleBorder(),
      child: const Icon(CupertinoIcons.add, size: 28),
    );
  }
}
