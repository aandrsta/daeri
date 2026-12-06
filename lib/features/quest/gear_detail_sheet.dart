import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class GearDetailSheet extends StatelessWidget {
  const GearDetailSheet({
    super.key,
    required this.gearId,
    required this.rarityColor,
  });

  final String gearId;
  final Color rarityColor;

  String _formatDiff(String label, int delta, {String suffix = ''}) {
    if (delta == 0) return '';
    final sign = delta > 0 ? '+' : '';
    return '$sign$delta$suffix $label';
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final item = rpg.gear.where((g) => g.id == gearId).firstOrNull;
    if (item == null) {
      return const SizedBox.shrink();
    }

    final currentEquipped = rpg.equippedBySlot[item.slot];
    final isMax = item.level >= RpgGear.maxLevel;
    final nextPreview = isMax ? null : rpg.previewNextUpgrade(item);
    final canAffordUpgrade = rpg.starShards >= item.upgradeCostShards;

    final diffs = <String>[];
    if (!item.isEquipped) {
      final base = currentEquipped;
      final dAtk = item.atk - (base?.atk ?? 0);
      final dHp = item.hp - (base?.hp ?? 0);
      final dDef = item.def - (base?.def ?? 0);
      final dCrit = item.crit - (base?.crit ?? 0);
      for (final s in [
        _formatDiff('atk', dAtk),
        _formatDiff('hp', dHp),
        _formatDiff('def', dDef),
        _formatDiff('crit', dCrit, suffix: '%'),
      ]) {
        if (s.isNotEmpty) diffs.add(s);
      }
    }

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
          left: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
          right: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                color: const Color(0xFF5D4C5C).withAlpha(110),
              ),
            ),
            const SizedBox(height: 14),

            // Header Card
            PixelBox(
              color: AppColors.cardBg,
              borderColor: rarityColor,
              shadowColor: rarityColor.withAlpha(90),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  PixelBox(
                    color: rarityColor.withAlpha(45),
                    borderColor: rarityColor,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(10),
                    child: PixelSprite(spriteId: item.templateId, size: 42),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.name} +${item.level}',
                          style: PixelText.style(fontSize: 13.5),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: rarityColor.withAlpha(45),
                                borderRadius: BorderRadius.circular(2),
                                border: Border.all(
                                  color: rarityColor,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                item.rarity.label,
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: rarityColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${item.slot.label} · pwr ${item.powerScore}',
                              style: PixelText.style(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.summaryBonus,
                          style: AppTextStyles.labelLarge.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (findGearSet(item.setId) case final setDef?) ...[
                          const SizedBox(height: 5),
                          Text(
                            '${setDef.name}: 2pc (+${setDef.twoPieceAtk} atk / +${setDef.twoPieceHp} hp / +${setDef.twoPieceDef} def / +${setDef.twoPieceCrit}% crit)',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10.5,
                              color: AppColors.starGoldDeep,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Comparison vs currently equipped
            PixelBox(
              color: AppColors.cardBg,
              shadowOffset: 2,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.isEquipped
                        ? 'status: currently equipped'
                        : (currentEquipped == null
                              ? 'vs empty ${item.slot.label} slot:'
                              : 'vs ${currentEquipped.name} +${currentEquipped.level}:'),
                    style: PixelText.style(
                      fontSize: 10.5,
                      color: item.isEquipped
                          ? AppColors.sageDark
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (!item.isEquipped && diffs.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      diffs.join(' · '),
                      style: PixelText.style(
                        fontSize: 11.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'lv. ${item.level} / ${RpgGear.maxLevel}',
                        style: PixelText.style(fontSize: 10.5),
                      ),
                      if (nextPreview != null)
                        Text(
                          'next: ${nextPreview.summaryBonus}',
                          style: AppTextStyles.caption.copyWith(
                            fontSize: 10.5,
                            color: AppColors.lavenderDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  PixelProgressBar(
                    value: item.level / RpgGear.maxLevel,
                    fillColor: rarityColor,
                    height: 9,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Primary actions: Equip/Unequip & Upgrade
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: item.isEquipped ? 'unequip' : 'equip',
                    backgroundColor: item.isEquipped
                        ? AppColors.textSecondary
                        : AppColors.sageDark,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onTap: () async {
                      await rpg.equipGear(item.id);
                      if (context.mounted) {
                        await syncAndEvaluateBadges(context);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: PixelButton(
                    label: isMax
                        ? 'max level'
                        : 'upgrade (${item.upgradeCostShards})',
                    backgroundColor: !isMax && canAffordUpgrade
                        ? AppColors.lavenderDark
                        : AppColors.divider,
                    enabled: !isMax,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onTap: isMax
                        ? null
                        : () async {
                            final ok = await rpg.upgradeGear(item.id);
                            if (!ok && context.mounted) {
                              DaeriToast.show(
                                context,
                                message:
                                    'need ${item.upgradeCostShards} star shards',
                                type: DaeriToastType.info,
                              );
                            }
                          },
                  ),
                ),
              ],
            ),

            // Separated Salvage action at bottom (hidden if equipped)
            if (!item.isEquipped) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: PixelButton(
                  label: 'salvage (+${item.dismantleRewardShards} shards)',
                  backgroundColor: AppColors.cardBg,
                  foregroundColor: AppColors.error,
                  borderColor: AppColors.error,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  onTap: () async {
                    final ok = await showDaeriConfirmDialog(
                      context,
                      title: 'salvage ${item.name}?',
                      message:
                          'dismantle for +${item.dismantleRewardShards} star shards?',
                      confirmLabel: 'salvage',
                      isDestructive: false,
                    );
                    if (!ok || !context.mounted) return;
                    final shards = await rpg.dismantleGear(item.id);
                    if (!context.mounted) return;
                    Navigator.of(context).pop();
                    if (shards > 0) {
                      DaeriToast.show(
                        context,
                        message: 'salvaged +$shards star shards',
                      );
                    }
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
