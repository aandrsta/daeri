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
    final onExpedition = rpg.isGearOnExpedition(item.id);
    final isJobCompatible = item.isCompatibleWith(rpg.heroJob);
    final canEquip = rpg.canEquipGear(item);
    final isMax = item.level >= RpgGear.maxLevel;
    final nextPreview = isMax ? null : rpg.previewNextUpgrade(item);
    final canAffordUpgrade = rpg.starShards >= item.upgradeCostShards;
    final mergeDupes = rpg.mergeableDuplicatesFor(item.id);
    final mergeSacrifice = mergeDupes.isNotEmpty ? mergeDupes.first : null;
    final mergePreview = mergeSacrifice != null
        ? rpg.previewMergeDuplicate(item, sacrifice: mergeSacrifice)
        : null;
    final canAffordMerge = rpg.starShards >= item.mergeCostShards;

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

    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: c.pixelBorder, width: 2.5),
          left: BorderSide(color: c.pixelBorder, width: 2.5),
          right: BorderSide(color: c.pixelBorder, width: 2.5),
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
                color: c.pixelBorder.withAlpha(110),
              ),
            ),
            const SizedBox(height: 14),

            // Header Card
            PixelBox(
              color: c.cardBg,
              borderColor: rarityColor,
              shadowColor: c.isDark ? c.pixelShadow : rarityColor.withAlpha(90),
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
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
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
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.starGold.withAlpha(
                                  c.isDark ? 45 : 90,
                                ),
                                borderRadius: BorderRadius.circular(2),
                                border: Border.all(
                                  color: AppColors.starGoldDark,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                item.ratingLabel,
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: c.goldText,
                                ),
                              ),
                            ),
                            Text(
                              '${item.slot.label} · pwr ${item.powerScore}',
                              style: PixelText.style(
                                fontSize: 10.5,
                                color: c.textSecondary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (isJobCompatible
                                        ? AppColors.lavender
                                        : AppColors.error)
                                    .withAlpha(c.isDark ? 45 : 65),
                                borderRadius: BorderRadius.circular(2),
                                border: Border.all(
                                  color: isJobCompatible
                                      ? AppColors.lavenderDark
                                      : AppColors.error,
                                  width: 1.1,
                                ),
                              ),
                              child: Text(
                                item.allowedJobsLabel,
                                style: PixelText.style(
                                  fontSize: 9,
                                  color: isJobCompatible
                                      ? c.lavenderText
                                      : AppColors.error,
                                ),
                              ),
                            ),
                            if (onExpedition)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.sky.withAlpha(
                                    c.isDark ? 45 : 65,
                                  ),
                                  borderRadius: BorderRadius.circular(2),
                                  border: Border.all(
                                    color: AppColors.skyDark,
                                    width: 1.1,
                                  ),
                                ),
                                child: Text(
                                  'on expedition',
                                  style: PixelText.style(
                                    fontSize: 9,
                                    color: c.skyText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.summaryBonus,
                          style: PixelText.style(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (item.perkSummary != null) ...[
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: rarityColor.withAlpha(c.isDark ? 45 : 35),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: rarityColor,
                                width: 1.1,
                              ),
                            ),
                            child: Text(
                              'perk: ${item.perkSummary}',
                              style: PixelText.style(
                                fontSize: 9.5,
                                color: rarityColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        if (findGearSet(item.setId) case final setDef?) ...[
                          const SizedBox(height: 5),
                          Text(
                            '${setDef.name}: 2pc (+${setDef.twoPieceAtk} atk / +${setDef.twoPieceHp} hp / +${setDef.twoPieceDef} def / +${setDef.twoPieceCrit}% crit)',
                            style: PixelText.style(
                              fontSize: 9.5,
                              color: c.goldText,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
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
              color: c.cardBg,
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
                      color: item.isEquipped ? c.sageText : c.textSecondary,
                    ),
                  ),
                  if (onExpedition) ...[
                    const SizedBox(height: 4),
                    Text(
                      'status: currently on expedition — claim or recall to equip',
                      style: PixelText.style(
                        fontSize: 9.5,
                        color: c.skyText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (!item.isEquipped && diffs.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      diffs.join(' · '),
                      style: PixelText.style(
                        fontSize: 11.5,
                        color: c.textPrimary,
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
                        Flexible(
                          child: Text(
                            'next: ${nextPreview.summaryBonus}',
                            style: PixelText.style(
                              fontSize: 9.5,
                              color: c.lavenderText,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.right,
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

            // Companion Bond / Affinity Card (Lv. 1..10)
            if (item.slot == GearSlot.companion) ...[
              const SizedBox(height: 12),
              Builder(
                builder: (_) {
                  final bondLv = rpg.companionBondLevel(item.templateId);
                  final bondMax = bondLv >= kMaxCompanionBondLevel;
                  final bondExp = rpg.companionBondExp(item.templateId);
                  final bondNeeded = bondExpNeededForLevel(bondLv);
                  final support = companionSupportFor(item.templateId);
                  final canFeed = !bondMax && rpg.flowerTreats > 0;
                  return PixelBox(
                    color: c.surfaceAlt,
                    borderColor: AppColors.roseDark,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const PixelSprite(
                              spriteId: 'flower_treat',
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'bond lv. $bondLv / $kMaxCompanionBondLevel',
                                style: PixelText.style(
                                  fontSize: 10.5,
                                  color: c.roseText,
                                ),
                              ),
                            ),
                            Text(
                              bondMax ? 'max bond' : '$bondExp/$bondNeeded exp',
                              style: PixelText.style(
                                fontSize: 9.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        PixelProgressBar(
                          value: rpg.companionBondProgress(item.templateId),
                          fillColor: AppColors.roseDark,
                          height: 7,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'lv.3 quote · lv.5 +8% stats · lv.8 ${support.label} · lv.10 aura',
                          style: PixelText.style(
                            fontSize: 8.5,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: PixelButton(
                            label: bondMax
                                ? 'max bond reached'
                                : (rpg.flowerTreats > 0
                                      ? 'feed flower treat (x${rpg.flowerTreats} · +${RpgProvider.flowerTreatBondExp} exp)'
                                      : 'no flower treats — harvest plants in garden'),
                            backgroundColor:
                                canFeed ? AppColors.roseDark : c.divider,
                            foregroundColor:
                                canFeed ? Colors.white : c.textSecondary,
                            fontSize: 9.5,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            enabled: canFeed,
                            onTap: canFeed
                                ? () async {
                                    final res = await rpg.feedCompanionTreat(
                                      item.templateId,
                                    );
                                    if (res.fed && context.mounted) {
                                      DaeriToast.show(
                                        context,
                                        message: res.leveledUp
                                            ? '${item.name} reached bond lv. ${res.newLevel}!'
                                            : 'fed ${item.name} (+${RpgProvider.flowerTreatBondExp} bond exp)',
                                      );
                                    }
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 14),

            // Primary actions: Equip/Unequip & Upgrade
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: item.isEquipped
                        ? 'unequip'
                        : (onExpedition
                              ? 'on expedition'
                              : (canEquip ? 'equip' : 'job locked')),
                    backgroundColor: item.isEquipped
                        ? AppColors.textSecondary
                        : (onExpedition
                              ? AppColors.sky.withAlpha(c.isDark ? 45 : 75)
                              : (canEquip ? AppColors.sageDark : c.divider)),
                    foregroundColor: item.isEquipped || canEquip
                        ? Colors.white
                        : (onExpedition ? c.skyText : c.textSecondary),
                    borderColor: onExpedition ? AppColors.skyDark : null,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    onTap: () async {
                      if (!item.isEquipped && onExpedition) {
                        DaeriToast.show(
                          context,
                          message:
                              'currently on expedition — claim or recall first',
                          type: DaeriToastType.info,
                        );
                        return;
                      }
                      if (!item.isEquipped && !isJobCompatible) {
                        DaeriToast.show(
                          context,
                          message:
                              'for ${item.allowedJobsLabel} — reforge in forge tab',
                          type: DaeriToastType.info,
                        );
                        return;
                      }
                      final ok = await rpg.equipGear(item.id);
                      if (ok && context.mounted) {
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
                        : c.divider,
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

            // Duplicate Merge Action (when duplicate copy exists in bag)
            if (mergeSacrifice != null && mergePreview != null) ...[
              const SizedBox(height: 12),
              PixelBox(
                color: c.surfaceAlt,
                borderColor: AppColors.starGoldDark,
                shadowOffset: 2,
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'duplicate found (${mergeDupes.length} available) · ${item.ratingLabel} -> ${mergePreview.ratingLabel}',
                      style: PixelText.style(
                        fontSize: 10.5,
                        color: c.goldText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'after merge: ${mergePreview.summaryBonus}',
                      style: PixelText.style(
                        fontSize: 10,
                        color: c.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: PixelButton(
                        label:
                            'merge dupe (${item.ratingLabel} -> ${mergePreview.ratingLabel} · ${item.mergeCostShards} shards)',
                        backgroundColor: canAffordMerge
                            ? AppColors.roseDark
                            : c.divider,
                        foregroundColor: canAffordMerge
                            ? Colors.white
                            : c.textSecondary,
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        enabled: canAffordMerge,
                        onTap: canAffordMerge
                            ? () async {
                                final ok = await showDaeriConfirmDialog(
                                  context,
                                  title: 'merge duplicate?',
                                  message:
                                      'consume 1 duplicate ${item.name} + ${item.mergeCostShards} shards to upgrade to ${mergePreview.ratingLabel}?',
                                  confirmLabel: 'merge',
                                  isDestructive: false,
                                  usePixelFont: true,
                                );
                                if (!ok || !context.mounted) return;
                                final res = await rpg.mergeDuplicateGear(
                                  mainGearId: item.id,
                                  sacrificeGearId: mergeSacrifice.id,
                                );
                                if (!context.mounted) return;
                                if (res.success && res.mergedGear != null) {
                                  await recordCodexGear(
                                    context,
                                    res.mergedGear!,
                                  );
                                  if (!context.mounted) return;
                                  await syncAndEvaluateBadges(
                                    context,
                                    showToast: false,
                                  );
                                  if (!context.mounted) return;
                                  DaeriToast.show(
                                    context,
                                    message: res.message,
                                  );
                                } else {
                                  DaeriToast.show(
                                    context,
                                    message: res.message,
                                    type: DaeriToastType.info,
                                  );
                                }
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Separated Salvage action at bottom (hidden if equipped or on expedition)
            if (!item.isEquipped && !onExpedition) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: PixelButton(
                  label: 'salvage (+${item.dismantleRewardShards} shards)',
                  backgroundColor: c.cardBg,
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
                      usePixelFont: true,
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
