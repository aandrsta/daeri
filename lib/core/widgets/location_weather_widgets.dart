import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'widgets.dart';

class WeatherMeta {
  const WeatherMeta({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
}

const List<WeatherMeta> kWeatherOptions = [
  WeatherMeta(
    id: 'sunny',
    label: 'sunny',
    icon: CupertinoIcons.sun_max_fill,
    color: AppColors.amber,
  ),
  WeatherMeta(
    id: 'cloudy',
    label: 'cloudy',
    icon: CupertinoIcons.cloud_fill,
    color: AppColors.skyDark,
  ),
  WeatherMeta(
    id: 'rainy',
    label: 'rainy',
    icon: CupertinoIcons.cloud_rain_fill,
    color: AppColors.lavenderDark,
  ),
  WeatherMeta(
    id: 'breezy',
    label: 'breezy',
    icon: CupertinoIcons.wind,
    color: AppColors.sageDark,
  ),
  WeatherMeta(
    id: 'starry',
    label: 'starry night',
    icon: CupertinoIcons.moon_stars_fill,
    color: AppColors.roseDark,
  ),
];

WeatherMeta? findWeatherMeta(String? weatherId) {
  if (weatherId == null || weatherId.isEmpty) return null;
  for (final w in kWeatherOptions) {
    if (w.id == weatherId) return w;
  }
  return null;
}

/// Compact pastel location badge shared by TweetCard, Detail, Replies & Composer.
class LocationBadgePill extends StatelessWidget {
  const LocationBadgePill({
    super.key,
    required this.location,
    this.showAddress = false,
    this.compact = true,
    this.onTap,
    this.onRemove,
  });

  final LocationAttachment location;
  final bool showAddress;
  final bool compact;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final label = showAddress
        ? location.shortLabel.toLowerCase()
        : location.name.trim().toLowerCase();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: AppColors.dustyRose.withAlpha(c.isDark ? 45 : 65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.dustyRose.withAlpha(c.isDark ? 95 : 140),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.placemark_fill,
                size: compact ? 12 : 14,
                color: c.roseText,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 11.5 : 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 14,
                    color: c.textHint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact weather stamp badge shared by Daets, Replies, Composer & Polaroid Card.
class WeatherStampBadge extends StatelessWidget {
  const WeatherStampBadge({
    super.key,
    required this.weatherId,
    this.compact = true,
    this.onTap,
    this.onRemove,
  });

  final String weatherId;
  final bool compact;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final meta = findWeatherMeta(weatherId);
    if (meta == null) return const SizedBox.shrink();
    final c = context.daeriColors;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: meta.color.withAlpha(c.isDark ? 42 : 55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: meta.color.withAlpha(c.isDark ? 95 : 120),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                meta.icon,
                size: compact ? 12 : 14,
                color: c.isDark ? c.textPrimary : meta.color,
              ),
              const SizedBox(width: 4),
              Text(
                meta.label,
                style: AppTextStyles.caption.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: compact ? 11.5 : 12.5,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 5),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 14,
                    color: c.textHint,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to choose or clear a weather stamp.
/// Returns the selected weather id, empty string `''` to clear, or `null` on cancel.
Future<String?> showWeatherPickerSheet(
  BuildContext context, {
  String? currentWeatherId,
}) {
  return showDaeriBottomSheet<String?>(
    context,
    builder: (ctx) {
      final c = ctx.daeriColors;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'weather stamp',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (currentWeatherId != null)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, ''),
                    child: Text(
                      'clear',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'add a cozy sky stamp to remember the atmosphere of this moment.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kWeatherOptions.map((w) {
                final selected = currentWeatherId == w.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => Navigator.pop(ctx, selected ? '' : w.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? w.color.withAlpha(c.isDark ? 95 : 110)
                          : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: selected ? w.color : c.divider,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          w.icon,
                          size: 16,
                          color: c.isDark ? c.textPrimary : w.color,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          w.label,
                          style: AppTextStyles.labelLarge.copyWith(
                            color: c.textPrimary,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
    },
  );
}
