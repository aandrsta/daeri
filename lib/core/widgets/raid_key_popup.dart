import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import 'pixel_sprites.dart';
import 'pixel_ui.dart';

class RaidKeyPopup extends StatelessWidget {
  const RaidKeyPopup({
    super.key,
    required this.currentKeys,
    required this.maxKeys,
    required this.story,
  });

  final int currentKeys;
  final int maxKeys;
  final String story;

  static const List<String> stories = [
    'you found a lost key! tucked beneath your finished checklist, a faint silver key hums softly...',
    'a sleepy mochi bunny dropped a mysterious dungeon key near your garden!',
    'something glinted in the grass — you picked up a starlight raid key!',
    'a tiny breeze blew an envelope onto your desk with a warm brass key inside.',
    'while tidying up your day, you discovered a secret key hidden in a teacup!',
    'a passing cloud sprite left behind a shimmering key for your next adventure.',
    'your focus awakened an ancient lockbox — inside rested a glowing raid key!',
    'tucked between two pressed sakura petals, a tiny dungeon key sparkled!',
    'a friendly sprout spirit bowed and handed you a freshly polished raid key.',
  ];

  static Future<void> show(
    BuildContext context, {
    required int currentKeys,
    required int maxKeys,
    int? storyIndex,
  }) {
    final idx = storyIndex ?? math.Random().nextInt(stories.length);
    final story = stories[idx % stories.length];

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RaidKeyPopup(
        currentKeys: currentKeys,
        maxKeys: maxKeys,
        story: story,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: PixelBox(
        color: c.cardBg,
        borderColor: c.pixelBorder,
        shadowColor: c.isDark
            ? c.pixelShadow
            : AppColors.lavenderDark.withAlpha(140),
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: c.isDark
                    ? AppColors.starGold.withAlpha(45)
                    : AppColors.study.withAlpha(180),
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: c.pixelBorder,
                  width: 1.5,
                ),
              ),
              child: Text(
                'rare raid key discovered!',
                style: PixelText.style(
                  fontSize: 11.5,
                  color: c.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 14),
            PixelBox(
              color: AppColors.lavender.withAlpha(c.isDark ? 45 : 70),
              borderColor: AppColors.lavenderDark,
              shadowColor: c.isDark
                  ? c.pixelShadow
                  : AppColors.lavender.withAlpha(120),
              padding: const EdgeInsets.all(14),
              child: const PixelSprite(spriteId: 'raid_key', size: 48),
            ),
            const SizedBox(height: 14),
            Text(
              story,
              textAlign: TextAlign.center,
              style: PixelText.style(
                fontSize: 11,
                color: c.textPrimary,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: c.scaffoldBg,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: c.divider, width: 1.5),
              ),
              child: Text(
                'raid keys: $currentKeys/$maxKeys',
                style: PixelText.style(
                  fontSize: 11,
                  color: c.lavenderText,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: 'keep key',
                    backgroundColor: AppColors.sageDark,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PixelButton(
                    label: 'go to quest',
                    backgroundColor: AppColors.lavenderDark,
                    onTap: () {
                      Navigator.of(context).pop();
                      GoRouter.maybeOf(context)?.go('/quest');
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
