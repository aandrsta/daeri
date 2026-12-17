part of 'quest_screen.dart';

Color _gearRarityColor(GearRarity rarity) => switch (rarity) {
      GearRarity.common => AppColors.sageDark,
      GearRarity.uncommon => AppColors.skyDark,
      GearRarity.rare => AppColors.lavenderDark,
      GearRarity.epic => AppColors.roseDark,
      GearRarity.legendary => AppColors.amberDark,
    };

class _CurrencyBadge extends StatelessWidget {
  const _CurrencyBadge({required this.spriteId, required this.value});

  final String spriteId;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.isDark ? c.cardBg.withAlpha(220) : Colors.white.withAlpha(220),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.lavenderDark.withAlpha(140)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PixelSprite(spriteId: spriteId, size: 14),
          const SizedBox(width: 4),
          Text(
            value,
            style: PixelText.style(fontSize: 10.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: PixelText.style(fontSize: 10.5, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          style: PixelText.style(
            fontSize: 8.5,
            color: context.daeriColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _BossCard extends StatelessWidget {
  const _BossCard({
    required this.boss,
    required this.heroPower,
    required this.currentHp,
    required this.isLocked,
    required this.buttonLabel,
    required this.onFight,
    this.onLongPress,
    this.weeklyRaidAttempts = 0,
    this.weeklyRaidClears = 0,
  });

  final BossDefinition boss;
  final int heroPower;
  final int currentHp;
  final bool isLocked;
  final String buttonLabel;
  final VoidCallback? onFight;
  final VoidCallback? onLongPress;
  final int weeklyRaidAttempts;
  final int weeklyRaidClears;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final ratio =
        boss.maxHp == 0 ? 0.0 : (currentHp / boss.maxHp).clamp(0.0, 1.0);
    final isReady = heroPower >= boss.recommendedPower;

    return PixelBox(
      onLongPress: onLongPress,
      color: isLocked ? c.surfaceAlt : c.cardBg,
      borderColor: isLocked
          ? c.divider
          : (boss.isWeeklyRaid ? AppColors.lavenderDark : c.pixelBorder),
      shadowOffset: isLocked ? 1 : 3,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Opacity(
                opacity: isLocked ? 0.45 : 1.0,
                child: PixelBox(
                  color: AppColors.lavender.withAlpha(45),
                  borderColor: AppColors.lavenderDark.withAlpha(140),
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(6),
                  child: PixelSprite(spriteId: boss.id, size: 32),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      boss.isWeeklyRaid
                          ? boss.name
                          : 'stage ${boss.stage}: ${boss.name}',
                      style: PixelText.style(
                        fontSize: 12,
                        color: isLocked ? c.textHint : c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (isReady ? AppColors.sage : AppColors.study)
                            .withAlpha(c.isDark ? 65 : 140),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'rec ${boss.recommendedPower}',
                        style: PixelText.style(
                          fontSize: 9.5,
                          color: isReady ? c.sageText : c.goldText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PixelButton(
                label: buttonLabel,
                backgroundColor: boss.isWeeklyRaid
                    ? AppColors.lavenderDark
                    : AppColors.roseDark,
                enabled: onFight != null,
                onTap: onFight,
              ),
            ],
          ),
          if (boss.isWeeklyRaid) ...[
            const SizedBox(height: 10),
            PixelProgressBar(
              value: ratio,
              fillColor: AppColors.error,
              height: 8,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    weeklyRaidAttempts == 0
                        ? 'not raided yet this week'
                        : (weeklyRaidClears > 0
                              ? 'raided ${weeklyRaidAttempts}x · ${weeklyRaidClears}x clear'
                              : 'raided ${weeklyRaidAttempts}x this week'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(
                      fontSize: 9,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'hp $currentHp / ${boss.maxHp}',
                  style: PixelText.style(
                    fontSize: 9.5,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.lavenderDark : c.cardBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? c.pixelButtonBorder : c.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: PixelText.style(
            fontSize: 10.5,
            color: selected ? Colors.white : c.textSecondary,
          ),
        ),
      ),
    );
  }
}
