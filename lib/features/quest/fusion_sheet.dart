import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

/// Reusable modal sheet wrapper for the Forge & Fusion Lab.
class FusionSheet extends StatelessWidget {
  const FusionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: c.pixelBorder, width: 2.5),
          left: BorderSide(color: c.pixelBorder, width: 2.5),
          right: BorderSide(color: c.pixelBorder, width: 2.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  color: c.pixelBorder.withAlpha(110),
                ),
                const SizedBox(height: 12),
                const ForgeLabPanel(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Embeddable Forge & Fusion Lab content (used in QuestScreen `forge` sub-tab
/// and inside [FusionSheet]).
class ForgeLabPanel extends StatefulWidget {
  const ForgeLabPanel({super.key});

  @override
  State<ForgeLabPanel> createState() => _ForgeLabPanelState();
}

class _ForgeLabPanelState extends State<ForgeLabPanel> {
  String? _transferSourceId;
  String? _transferTargetId;

  Color _rarityColor(GearRarity rarity) => switch (rarity) {
        GearRarity.common => AppColors.sageDark,
        GearRarity.uncommon => AppColors.skyDark,
        GearRarity.rare => AppColors.lavenderDark,
        GearRarity.epic => AppColors.roseDark,
        GearRarity.legendary => AppColors.amberDark,
      };

  Future<void> _handleMerge(
    BuildContext context,
    RpgProvider rpg,
    RpgGear main,
    RpgGear sacrifice,
  ) async {
    final preview = rpg.previewMergeDuplicate(main, sacrifice: sacrifice);
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'merge ${main.name}?',
      message:
          'combine duplicate + ${main.mergeCostShards} shards for ${main.ratingLabel} -> ${preview.ratingLabel} (${preview.summaryBonus})?',
      confirmLabel: 'merge',
      isDestructive: false,
      usePixelFont: true,
    );
    if (!ok || !context.mounted) return;

    final res = await rpg.mergeDuplicateGear(
      mainGearId: main.id,
      sacrificeGearId: sacrifice.id,
    );
    if (!context.mounted) return;
    if (res.success && res.mergedGear != null) {
      await recordCodexGear(context, res.mergedGear!);
      if (!context.mounted) return;
      await syncAndEvaluateBadges(context, showToast: false);
      if (!context.mounted) return;
      DaeriToast.show(context, message: res.message);
    } else {
      DaeriToast.show(
        context,
        message: res.message,
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _handleRecipeFuse(
    BuildContext context,
    RpgProvider rpg,
    FusionRecipe recipe,
  ) async {
    final res = await rpg.fuseRecipe(recipe);
    if (!context.mounted) return;
    if (!res.success || res.resultGear == null) {
      DaeriToast.show(
        context,
        message: res.message,
        type: DaeriToastType.info,
      );
      return;
    }

    final g = res.resultGear!;
    await recordCodexGear(context, g);
    if (!context.mounted) return;
    await syncAndEvaluateBadges(context, showToast: false);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dlgCtx) {
        final c = dlgCtx.daeriColors;
        final rColor = _rarityColor(g.rarity);
        return Dialog(
          backgroundColor: Colors.transparent,
          child: PixelBox(
            color: c.cardBg,
            borderColor: rColor,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'fusion complete',
                  style: PixelText.style(fontSize: 12, color: c.roseText),
                ),
                const SizedBox(height: 12),
                PixelBox(
                  color: rColor.withAlpha(45),
                  borderColor: rColor,
                  padding: const EdgeInsets.all(14),
                  child: PixelSprite(spriteId: g.templateId, size: 52),
                ),
                const SizedBox(height: 12),
                Text(
                  '[${g.rarity.label}] ${g.name} +${g.level}',
                  style: PixelText.style(fontSize: 13),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  '${g.slot.label} · ${g.summaryBonus}',
                  style: PixelText.style(
                    fontSize: 10.5,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    label: 'keep gear',
                    backgroundColor: AppColors.sageDark,
                    onTap: () => Navigator.of(dlgCtx).pop(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleTransferUpgrade(
    BuildContext context,
    RpgProvider rpg,
    RpgGear source,
    RpgGear target,
  ) async {
    final preview = rpg.previewTransferUpgrade(source, target);
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'transfer +lv to ${target.name}?',
      message:
          'consume ${source.name} (+${source.level}) + ${RpgProvider.transferUpgradeShardCost} shards -> ${target.name} becomes +${preview.level} (${preview.summaryBonus})?',
      confirmLabel: 'transfer',
      isDestructive: false,
      usePixelFont: true,
    );
    if (!ok || !context.mounted) return;

    final res = await rpg.transferUpgradeLevel(
      sourceGearId: source.id,
      targetGearId: target.id,
    );
    if (!context.mounted) return;
    if (res.success && res.resultGear != null) {
      setState(() {
        _transferSourceId = null;
        _transferTargetId = null;
      });
      await recordCodexGear(context, res.resultGear!);
      if (!context.mounted) return;
      await syncAndEvaluateBadges(context, showToast: false);
      if (!context.mounted) return;
      DaeriToast.show(context, message: res.message);
    } else {
      DaeriToast.show(
        context,
        message: res.message,
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _handlePerkReroll(
    BuildContext context,
    RpgProvider rpg,
    RpgGear item,
  ) async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'reroll perk on ${item.name}?',
      message:
          'spend ${item.perkRerollCostShards} star shards to roll a new bonus perk (guaranteed different)?',
      confirmLabel: 'reroll',
      isDestructive: false,
      usePixelFont: true,
    );
    if (!ok || !context.mounted) return;

    final res = await rpg.rerollGearPerk(item.id);
    if (!context.mounted) return;
    DaeriToast.show(
      context,
      message: res.message,
      type: res.success ? DaeriToastType.success : DaeriToastType.info,
    );
  }

  Future<void> _handleClassReforge(
    BuildContext context,
    RpgProvider rpg,
    RpgGear item,
  ) async {
    final job = rpg.heroJob;
    if (job == null) return;
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'reforge ${item.name}?',
      message:
          'convert [${item.rarity.label}] ${item.name} +${item.level} ${item.ratingLabel} into a ${job.label} ${item.slot.label} for ${RpgProvider.reforgeJobPrismCost} prism + ${RpgProvider.reforgeJobShardCost} shards?',
      confirmLabel: 'reforge',
      isDestructive: false,
      usePixelFont: true,
    );
    if (!ok || !context.mounted) return;

    final res = await rpg.reforgeGearForJob(item.id);
    if (!context.mounted) return;
    if (res.success && res.resultGear != null) {
      await recordCodexGear(context, res.resultGear!);
      if (!context.mounted) return;
      await syncAndEvaluateBadges(context, showToast: false);
      if (!context.mounted) return;
      DaeriToast.show(context, message: res.message);
    } else {
      DaeriToast.show(
        context,
        message: res.message,
        type: DaeriToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    CodexProvider? codex;
    try {
      codex = context.watch<CodexProvider>();
    } on ProviderNotFoundException {
      codex = null;
    }
    final c = context.daeriColors;
    final mergeGroups = rpg.mergeableGroups;

    final transferSources = rpg.gear
        .where(
          (g) =>
              !g.isEquipped &&
              !rpg.isGearOnExpedition(g.id) &&
              g.level >= 2,
        )
        .toList();
    final selectedSource = transferSources
        .where((g) => g.id == _transferSourceId)
        .firstOrNull;
    final transferTargets = selectedSource == null
        ? const <RpgGear>[]
        : rpg.gear
            .where(
              (g) =>
                  g.id != selectedSource.id &&
                  g.slot == selectedSource.slot &&
                  g.level < selectedSource.level &&
                  g.level < RpgGear.maxLevel,
            )
            .toList();
    final selectedTarget = transferTargets
        .where((g) => g.id == _transferTargetId)
        .firstOrNull;
    final transferPreview = (selectedSource != null && selectedTarget != null)
        ? rpg.previewTransferUpgrade(selectedSource, selectedTarget)
        : null;
    final perkGear = rpg.perkRerollableGear;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Catalyst Strip ───────────────────────────────────────────────
        PixelBox(
          color: c.cardBg,
          shadowOffset: 2,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const PixelSprite(spriteId: 'star_prism', size: 22),
              const SizedBox(width: 8),
              Text(
                'star prisms: ${rpg.starPrisms}',
                style: PixelText.style(fontSize: 11),
              ),
              const Spacer(),
              const PixelSprite(spriteId: 'star_shard', size: 18),
              const SizedBox(width: 6),
              Text(
                '${rpg.starShards} shards',
                style: PixelText.style(
                  fontSize: 10.5,
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // ── Section 1: Merge Dupes (★1..★5) ──────────────────────────────
        Text(
          'merge dupes (rating up)',
          style: PixelText.style(fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          'combine identical gear to raise rating (★1..★5) for +15% stats per star',
          style: PixelText.style(
            fontSize: 9.5,
            color: c.textSecondary,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),

        if (mergeGroups.isEmpty)
          PixelBox(
            color: c.cardBg,
            shadowOffset: 2,
            padding: const EdgeInsets.all(14),
            child: Center(
              child: Text(
                'no mergeable duplicates in bag yet',
                style: PixelText.style(
                  fontSize: 10,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        else
          _ForgeRows(items: mergeGroups, row: (group) {
            final main = group.main;
            final sac = group.dupes.first;
            final preview = rpg.previewMergeDuplicate(main, sacrifice: sac);
            final canAfford = rpg.starShards >= main.mergeCostShards;
            final rColor = _rarityColor(main.rarity);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PixelBox(
                color: c.cardBg,
                borderColor: rColor,
                shadowOffset: 2,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    PixelBox(
                      color: rColor.withAlpha(40),
                      borderColor: rColor,
                      shadowOffset: 2,
                      padding: const EdgeInsets.all(6),
                      child: PixelSprite(spriteId: main.templateId, size: 26),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${main.name} ${main.ratingLabel} -> ${preview.ratingLabel}',
                            style: PixelText.style(fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '×${group.dupes.length + 1} copies · ${preview.summaryBonus}',
                            style: PixelText.style(
                              fontSize: 9.5,
                              color: c.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'merge (${main.mergeCostShards})',
                      backgroundColor: canAfford
                          ? AppColors.lavenderDark
                          : c.divider,
                      foregroundColor: canAfford
                          ? Colors.white
                          : c.textSecondary,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      enabled: canAfford,
                      onTap: canAfford
                          ? () => _handleMerge(context, rpg, main, sac)
                          : null,
                    ),
                  ],
                ),
              ),
            );
          }),

        const SizedBox(height: 18),

        // ── Section 2: Craft Mutation (Named Fusion Recipes) ─────────────
        Text(
          'craft mutation (fusion)',
          style: PixelText.style(fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          'evolve specific pairs into exclusive codex gear & companions',
          style: PixelText.style(
            fontSize: 9.5,
            color: c.textSecondary,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),

        _ForgeRows(items: kFusionRecipes, row: (recipe) {
          final found = rpg.findRecipeIngredients(recipe);
          final hasA = found.itemA != null;
          final hasB = found.itemB != null;
          final hasIngredients = hasA && hasB;
          final canAfford = rpg.starPrisms >= recipe.prismCost &&
              rpg.starShards >= recipe.shardCost;
          final ready = hasIngredients && canAfford;

          final resTemplate = recipe.resultTemplate;
          final entryType = resTemplate.slot == GearSlot.companion
              ? CodexEntryType.companion
              : CodexEntryType.gear;
          final discovered =
              codex?.isDiscovered(entryType, resTemplate.templateId) ?? false;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PixelBox(
              color: c.cardBg,
              borderColor: ready ? AppColors.roseDark : c.pixelBorder,
              shadowOffset: 2,
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _RecipeChipSprite(
                        spriteId: recipe.ingredientAId,
                        owned: hasA,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          '+',
                          style: PixelText.style(
                            fontSize: 11,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      _RecipeChipSprite(
                        spriteId: recipe.ingredientBId,
                        owned: hasB,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Text(
                          '=',
                          style: PixelText.style(
                            fontSize: 11,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      PixelBox(
                        color: discovered
                            ? AppColors.dustyRose.withAlpha(c.isDark ? 45 : 75)
                            : c.surfaceAlt,
                        borderColor: discovered ? AppColors.roseDark : c.divider,
                        shadowOffset: 2,
                        padding: const EdgeInsets.all(5),
                        child: PixelSprite(
                          spriteId: resTemplate.templateId,
                          size: 24,
                          flashColor:
                              discovered ? null : c.textHint.withAlpha(140),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              discovered ? resTemplate.name : '???',
                              style: PixelText.style(
                                fontSize: 11,
                                color: discovered ? c.textPrimary : c.textHint,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${recipe.ingredientA.name} + ${recipe.ingredientB.name}',
                              style: PixelText.style(
                                fontSize: 9.5,
                                color: c.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          hasIngredients
                              ? 'ready · ${recipe.prismCost} prism · ${recipe.shardCost} shards'
                              : 'cost: ${recipe.prismCost} prism · ${recipe.shardCost} shards',
                          style: PixelText.style(
                            fontSize: 9.5,
                            color: hasIngredients ? c.sageText : c.textSecondary,
                            fontWeight: hasIngredients
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      PixelButton(
                        label: ready ? 'fuse' : 'locked',
                        backgroundColor: ready ? AppColors.roseDark : c.divider,
                        foregroundColor: ready ? Colors.white : c.textSecondary,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        enabled: ready,
                        onTap: ready
                            ? () => _handleRecipeFuse(context, rpg, recipe)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),

        const SizedBox(height: 16),

        // ── Section 3: Upgrade Transfer (+Lv Transfer with Tradeoff) ─────
        Text(
          'upgrade transfer (+lv)',
          style: PixelText.style(fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          'move +lv from an unequipped higher-level gear to a same-slot target (tradeoff: -1 lv, source consumed, ${RpgProvider.transferUpgradeShardCost} shards)',
          style: PixelText.style(
            fontSize: 9.5,
            color: c.textSecondary,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),

        PixelBox(
          color: c.cardBg,
          shadowOffset: 2,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. select unequipped source gear (+2 or higher)',
                style: PixelText.style(fontSize: 10.5, color: c.textSecondary),
              ),
              const SizedBox(height: 6),
              if (transferSources.isEmpty)
                Text(
                  'no unequipped +2 or higher gear available to transfer from',
                  style: PixelText.style(
                    fontSize: 10,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: transferSources.map((g) {
                      final isSel = g.id == selectedSource?.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: DaeriFilterChip(
                          label: '${g.name} +${g.level} [${g.rarity.label}]',
                          selected: isSel,
                          labelStyle: PixelText.style(fontSize: 10),
                          onTap: () => setState(() {
                            _transferSourceId = g.id;
                            _transferTargetId = null;
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),

              if (selectedSource != null) ...[
                const SizedBox(height: 12),
                Text(
                  '2. select target ${selectedSource.slot.label} (lower than +${selectedSource.level})',
                  style: PixelText.style(
                    fontSize: 10.5,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                if (transferTargets.isEmpty)
                  Text(
                    'no lower-level ${selectedSource.slot.label} available as target',
                    style: PixelText.style(
                      fontSize: 10,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: transferTargets.map((t) {
                        final isSel = t.id == selectedTarget?.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: DaeriFilterChip(
                            label: '${t.name} +${t.level} [${t.rarity.label}]',
                            selected: isSel,
                            labelStyle: PixelText.style(fontSize: 10),
                            onTap: () =>
                                setState(() => _transferTargetId = t.id),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
              ],

              if (selectedSource != null &&
                  selectedTarget != null &&
                  transferPreview != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: c.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'result: ${transferPreview.name} +${selectedTarget.level} -> +${transferPreview.level}',
                        style: PixelText.style(
                          fontSize: 11,
                          color: c.lavenderText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        transferPreview.summaryBonus,
                        style: PixelText.style(
                          fontSize: 10,
                          color: c.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    label:
                        'transfer +lv (${RpgProvider.transferUpgradeShardCost} shards)',
                    backgroundColor:
                        rpg.starShards >= RpgProvider.transferUpgradeShardCost
                            ? AppColors.sageDark
                            : c.divider,
                    enabled:
                        rpg.starShards >= RpgProvider.transferUpgradeShardCost,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    onTap: rpg.starShards >= RpgProvider.transferUpgradeShardCost
                        ? () => _handleTransferUpgrade(
                              context,
                              rpg,
                              selectedSource,
                              selectedTarget,
                            )
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 18),

        // ── Section 4: Perk Reroll (Epic & Legendary Gear) ───────────────
        Text(
          'perk reroll (epic & legendary)',
          style: PixelText.style(fontSize: 13),
        ),
        const SizedBox(height: 4),
        Text(
          'reroll bonus perk on epic (35 shards) & legendary (55 shards) gear',
          style: PixelText.style(
            fontSize: 9.5,
            color: c.textSecondary,
            fontWeight: FontWeight.w500,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        if (perkGear.isEmpty)
          PixelBox(
            color: c.cardBg,
            shadowOffset: 2,
            padding: const EdgeInsets.all(14),
            child: Center(
              child: Text(
                'no epic or legendary gear in bag yet (clear tower f10+ for guaranteed epic+)',
                style: PixelText.style(
                  fontSize: 10,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          )
        else
          _ForgeRows(items: perkGear, row: (item) {
            final rColor = _rarityColor(item.rarity);
            final cost = item.perkRerollCostShards;
            final canAfford = rpg.starShards >= cost;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PixelBox(
                color: c.cardBg,
                borderColor: rColor,
                shadowOffset: 2,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    PixelBox(
                      color: rColor.withAlpha(40),
                      borderColor: rColor,
                      shadowOffset: 2,
                      padding: const EdgeInsets.all(6),
                      child: PixelSprite(spriteId: item.templateId, size: 26),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.name} +${item.level}',
                            style: PixelText.style(fontSize: 10.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.perkSummary ?? 'no perk yet',
                            style: PixelText.style(
                              fontSize: 9.5,
                              color: rColor,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'reroll ($cost)',
                      backgroundColor:
                          canAfford ? AppColors.amberDark : c.divider,
                      foregroundColor:
                          canAfford ? Colors.white : c.textSecondary,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      enabled: canAfford,
                      onTap: canAfford
                          ? () => _handlePerkReroll(context, rpg, item)
                          : null,
                    ),
                  ],
                ),
              ),
            );
          }),

        // ── Section 4: Gear Class Reforge (Off-Class -> Active Job) ──────
        if (rpg.heroJob != null) ...[
          const SizedBox(height: 18),
          Text(
            'class reforge (${rpg.heroJob!.label})',
            style: PixelText.style(fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'convert off-class weapon or armor to fit ${rpg.heroJob!.label} while keeping rarity, level & stars (${RpgProvider.reforgeJobPrismCost} prism · ${RpgProvider.reforgeJobShardCost} shards)',
            style: PixelText.style(
              fontSize: 9.5,
              color: c.textSecondary,
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          if (rpg.reforgableOffClassGear.isEmpty)
            PixelBox(
              color: c.cardBg,
              shadowOffset: 2,
              padding: const EdgeInsets.all(14),
              child: Center(
                child: Text(
                  'no off-class gear in bag right now',
                  style: PixelText.style(
                    fontSize: 10,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            _ForgeRows(items: rpg.reforgableOffClassGear, row: (item) {
              final rColor = _rarityColor(item.rarity);
              final canAfford =
                  rpg.starPrisms >= RpgProvider.reforgeJobPrismCost &&
                  rpg.starShards >= RpgProvider.reforgeJobShardCost;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PixelBox(
                  color: c.cardBg,
                  borderColor: rColor,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      PixelBox(
                        color: rColor.withAlpha(40),
                        borderColor: rColor,
                        shadowOffset: 2,
                        padding: const EdgeInsets.all(6),
                        child: PixelSprite(
                          spriteId: item.templateId,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '[${item.rarity.label}] ${item.name} +${item.level} ${item.ratingLabel}',
                              style: PixelText.style(fontSize: 10.5),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.allowedJobsLabel} -> ${rpg.heroJob!.label}',
                              style: PixelText.style(
                                fontSize: 9,
                                color: c.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      PixelButton(
                        label: 'reforge',
                        backgroundColor:
                            canAfford ? AppColors.roseDark : c.divider,
                        foregroundColor:
                            canAfford ? Colors.white : c.textSecondary,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        enabled: canAfford,
                        onTap: canAfford
                            ? () => _handleClassReforge(context, rpg, item)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }
}

/// Each section owns its expansion state and builds only the visible rows.
class _ForgeRows<T> extends StatefulWidget {
  const _ForgeRows({required this.items, required this.row});

  final List<T> items;
  final Widget Function(T) row;

  @override
  State<_ForgeRows<T>> createState() => _ForgeRowsState<T>();
}

class _ForgeRowsState<T> extends State<_ForgeRows<T>> {
  static const _limit = 5;
  bool _expanded = false;

  @override
  void didUpdateWidget(covariant _ForgeRows<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.items.length <= _limit) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final c = context.daeriColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final item in _expanded ? items : items.take(_limit))
          widget.row(item),
        if (items.length > _limit)
          Semantics(
            expanded: _expanded,
            child: PixelButton(
              label: _expanded ? 'less' : 'more',
              backgroundColor: c.surfaceAlt,
              foregroundColor: c.textPrimary,
              onTap: () => setState(() => _expanded = !_expanded),
            ),
          ),
      ],
    );
  }
}

class _RecipeChipSprite extends StatelessWidget {
  const _RecipeChipSprite({
    required this.spriteId,
    required this.owned,
  });

  final String spriteId;
  final bool owned;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return PixelBox(
      color: owned
          ? AppColors.sage.withAlpha(c.isDark ? 45 : 70)
          : c.surfaceAlt,
      borderColor: owned ? AppColors.sageDark : c.divider,
      shadowOffset: 2,
      padding: const EdgeInsets.all(5),
      child: PixelSprite(
        spriteId: spriteId,
        size: 24,
        flashColor: owned ? null : c.textHint.withAlpha(110),
      ),
    );
  }
}
