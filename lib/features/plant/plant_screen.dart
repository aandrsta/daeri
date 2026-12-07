import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class PlantScreen extends StatelessWidget {
  const PlantScreen({super.key});

  int _daeriStreak(JournalProvider journal) {
    if (journal.entries.isEmpty) return 0;
    final dates = journal.entries
        .map(
          (e) => DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day),
        )
        .toSet();
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!dates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int count = 0;
    while (dates.contains(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  int _bestHabitStreak(HabitProvider habits) {
    int best = 0;
    for (final h in habits.habits) {
      final s = habits.currentStreak(h.id);
      if (s > best) best = s;
    }
    return best;
  }

  Future<void> _handleWater(BuildContext context, PlantProvider plant) async {
    final result = await plant.waterPlantWithResult();
    if (!result.watered || !context.mounted) return;
    await trackBounty(context, BountyType.waterPlant);
    if (!context.mounted) return;
    await syncAndEvaluateBadges(context, showToast: false);
    if (!context.mounted) return;
    DaeriToast.show(
      context,
      message: result.earnedFertilizer
          ? 'plant watered! +1 fertilizer ticket earned'
          : 'plant watered! streak ${plant.streak}d',
    );
  }

  Future<void> _handleSunbath(BuildContext context, PlantProvider plant) async {
    final ok = await plant.sunbathePlant();
    if (!ok || !context.mounted) return;
    final res = await context.read<RpgProvider>().claimPlantCareBonus();
    if (!context.mounted) return;
    DaeriToast.show(
      context,
      message:
          'sunbath done! +1 growth · +${res.expGained} exp · +${res.shardsGained} shards',
    );
  }

  Future<void> _handleMist(BuildContext context, PlantProvider plant) async {
    final ok = await plant.mistPlant();
    if (!ok || !context.mounted) return;
    final res = await context.read<RpgProvider>().claimPlantCareBonus();
    if (!context.mounted) return;
    DaeriToast.show(
      context,
      message:
          'leaves misted! +1 growth · +${res.expGained} exp · +${res.shardsGained} shards',
    );
  }

  void _openCustomizeSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color ?? AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const _PlantCustomizeSheet(),
    );
  }

  Future<void> _handleHarvest(BuildContext context, PlantProvider plant) async {
    final result = await plant.harvestPlant();
    if (result == null || !context.mounted) return;
    await syncAndEvaluateBadges(context, showToast: false);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider<PlantProvider>.value(
        value: plant,
        child: _GachaRevealDialog(
          initialHarvested: result.harvestedSpecies,
          initialFirstHarvest: result.isFirstHarvestOfSpecies,
          initialNextSpecies: result.nextSpecies,
          initialIsNewDiscovery: result.isNextSeedNewDiscovery,
        ),
      ),
    );
  }

  Future<void> _handleBoost(BuildContext context, PlantProvider plant) async {
    final ok = await plant.useFertilizerToBoost();
    if (ok && context.mounted) {
      DaeriToast.show(
        context,
        message: 'used 1 fertilizer ticket (+${PlantProvider.fertilizerBoostWaters} waters) 🌱',
      );
    }
  }

  Future<void> _handleReroll(BuildContext context, PlantProvider plant) async {
    final confirmed = await showDaeriConfirmDialog(
      context,
      title: 'reroll current seed?',
      message:
          'spend 1 fertilizer ticket to roll a new flower seed? your current waters (${plant.waterPoints}) will stay.',
      confirmLabel: 'reroll seed',
      cancelLabel: 'cancel',
      isDestructive: false,
    );
    if (!confirmed || !context.mounted) return;

    final result = await plant.rerollSeedWithFertilizer();
    if (result == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider<PlantProvider>.value(
        value: plant,
        child: _GachaRevealDialog(
          initialHarvested: null,
          initialFirstHarvest: false,
          initialNextSpecies: result.newSpecies,
          initialIsNewDiscovery: result.isNewDiscovery,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final journal = context.watch<JournalProvider>();
    final habits = context.watch<HabitProvider>();

    final daeriStreak = _daeriStreak(journal);
    final habitStreak = _bestHabitStreak(habits);
    final species = plant.currentSpecies;
    final potSkin = plant.selectedPotSkin;
    final shelfStyle = plant.selectedShelfStyle;
    final (rarityBg, rarityFg) = _rarityColors(species.rarity);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('my little plant'),
        actions: [
          IconButton(
            tooltip: 'customize pot & shelf',
            icon: const Icon(
              CupertinoIcons.paintbrush_fill,
              size: 19,
            ),
            onPressed: () => _openCustomizeSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 44),
        children: [
          // ── Plant Hero Card ──────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: plant.isWilted
                    ? [
                        AppColors.study.withAlpha(110),
                        AppColors.dustyRose.withAlpha(80),
                      ]
                    : plant.canHarvest
                    ? [
                        AppColors.dustyRose.withAlpha(110),
                        AppColors.lavender.withAlpha(90),
                      ]
                    : [
                        AppColors.sage.withAlpha(110),
                        AppColors.sky.withAlpha(90),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: plant.isWilted
                    ? AppColors.dustyRose
                    : plant.canHarvest
                    ? AppColors.roseDark
                    : AppColors.sageDark,
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                // Top seed & fertilizer pills
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: context.isDark
                              ? context.daeriColors.cardBg.withAlpha(220)
                              : Colors.white.withAlpha(205),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: rarityFg.withAlpha(90)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: rarityFg,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${species.name} · ${species.rarity.label}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: context.daeriColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: context.isDark
                            ? context.daeriColors.cardBg.withAlpha(220)
                            : Colors.white.withAlpha(205),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '🎟️ ${plant.fertilizerTickets}',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: context.daeriColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Styled Shelf Backdrop & Pot Pedestal
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  decoration: BoxDecoration(
                    color: Color(shelfStyle.bgColorValue).withAlpha(220),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Color(shelfStyle.plankColorValue).withAlpha(180),
                    ),
                  ),
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: SvgPicture.asset(
                          plant.currentSvgAsset,
                          key: ValueKey(
                            '${plant.stage.name}-${plant.isWilted}-${species.id}',
                          ),
                          width: 132,
                          height: 132,
                        ),
                      ),
                      // Pot skin rim accent & shelf plank
                      Container(
                        width: 78,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Color(potSkin.colorValue),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Color(potSkin.rimColorValue),
                            width: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Color(shelfStyle.plankColorValue),
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  plant.isWilted
                      ? 'feeling a bit thirsty...'
                      : plant.canHarvest
                      ? '${species.name} bloomed!'
                      : plant.stageLabel,
                  style: AppTextStyles.displayMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  plant.isWilted
                      ? 'water today to help your plant perk back up 💧'
                      : plant.canHarvest
                      ? 'ready to harvest and add to your herbarium'
                      : 'watered ${plant.waterPoints} time${plant.waterPoints == 1 ? '' : 's'} for this bloom',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: context.daeriColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: plant.stageProgress,
                    minHeight: 10,
                    backgroundColor: context.isDark
                        ? Colors.white.withAlpha(40)
                        : Colors.white.withAlpha(180),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      plant.canHarvest
                          ? AppColors.roseDark
                          : AppColors.sageDark,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  plant.canHarvest
                      ? 'ready to harvest (${plant.waterPoints}/${PlantProvider.harvestThreshold} waters)'
                      : '${plant.waterPoints} / ${plant.nextMilestonePoints} waters to next stage · ${PlantProvider.harvestThreshold - plant.waterPoints} to harvest',
                  style: AppTextStyles.caption,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),

                // Primary CTA: Harvest if thriving, otherwise Water
                if (plant.canHarvest) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleHarvest(context, plant),
                      icon: const Icon(CupertinoIcons.sparkles, size: 18),
                      label: const Text('harvest flower'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.roseDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: plant.wateredToday
                          ? null
                          : () => _handleWater(context, plant),
                      icon: Icon(
                        plant.wateredToday
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.drop_fill,
                        size: 16,
                      ),
                      label: Text(
                        plant.wateredToday
                            ? 'watered today :D'
                            : 'water plant today 💧',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.daeriColors.textPrimary,
                        side: BorderSide(
                          color: context.isDark
                              ? context.daeriColors.divider
                              : Colors.white.withAlpha(200),
                        ),
                        backgroundColor: context.isDark
                            ? context.daeriColors.cardBg.withAlpha(190)
                            : Colors.white.withAlpha(140),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ] else ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: plant.wateredToday
                          ? null
                          : () => _handleWater(context, plant),
                      icon: Icon(
                        plant.wateredToday
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.drop_fill,
                        size: 18,
                      ),
                      label: Text(
                        plant.wateredToday
                            ? 'watered today'
                            : 'water plant today',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.sageDark,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.sage.withAlpha(
                          context.isDark ? 70 : 130,
                        ),
                        disabledForegroundColor:
                            context.daeriColors.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],

                // Daily Care Mini-Actions (Sunbath & Mist)
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: plant.sunbathedToday
                            ? null
                            : () => _handleSunbath(context, plant),
                        icon: Icon(
                          plant.sunbathedToday
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.sun_max_fill,
                          size: 15,
                        ),
                        label: Text(
                          plant.sunbathedToday ? 'sunbathed' : 'sunbath',
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: context.isDark
                              ? context.daeriColors.cardBg.withAlpha(200)
                              : Colors.white.withAlpha(160),
                          foregroundColor: context.daeriColors.goldText,
                          side: BorderSide(
                            color: AppColors.starGold.withAlpha(160),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: plant.mistedToday
                            ? null
                            : () => _handleMist(context, plant),
                        icon: Icon(
                          plant.mistedToday
                              ? CupertinoIcons.checkmark_circle_fill
                              : CupertinoIcons.cloud_drizzle_fill,
                          size: 15,
                        ),
                        label: Text(plant.mistedToday ? 'misted' : 'mist'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: context.isDark
                              ? context.daeriColors.cardBg.withAlpha(200)
                              : Colors.white.withAlpha(160),
                          foregroundColor: context.daeriColors.skyText,
                          side: BorderSide(color: AppColors.sky.withAlpha(190)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),

                // Fertilizer Ticket Actions
                if (plant.fertilizerTickets > 0) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      if (!plant.canHarvest)
                        _MiniActionPill(
                          icon: CupertinoIcons.bolt_fill,
                          label:
                              'use fertilizer (+${PlantProvider.fertilizerBoostWaters} 💧)',
                          bgColor: context.isDark
                              ? context.daeriColors.cardBg.withAlpha(210)
                              : rarityBg.withAlpha(140),
                          fgColor: context.daeriColors.textPrimary,
                          onTap: () => _handleBoost(context, plant),
                        ),
                      _MiniActionPill(
                        icon: CupertinoIcons.arrow_2_circlepath,
                        label: 'reroll seed (1 ticket)',
                        bgColor: context.isDark
                            ? context.daeriColors.cardBg.withAlpha(210)
                            : Colors.white.withAlpha(190),
                        fgColor: context.daeriColors.textPrimary,
                        onTap: () => _handleReroll(context, plant),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('streaks & garden stats', style: AppTextStyles.titleMedium),
          const SizedBox(height: 10),

          Row(
            children: [
              _StreakCard(
                emoji: '💧',
                label: 'plant streak',
                value: '${plant.streak} d',
              ),
              const SizedBox(width: 10),
              _StreakCard(
                emoji: '✍️',
                label: 'daeri streak',
                value: '$daeriStreak d',
              ),
              const SizedBox(width: 10),
              _StreakCard(
                emoji: '✅',
                label: 'habit streak',
                value: '$habitStreak d',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: context.daeriColors.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.daeriColors.divider),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _CompactStat(
                  label: 'harvested',
                  value: '${plant.totalHarvests}',
                ),
                Container(
                  width: 1,
                  height: 22,
                  color: context.daeriColors.divider,
                ),
                _CompactStat(
                  label: 'all-time waters',
                  value: '${plant.totalWatersAllTime}',
                ),
                Container(
                  width: 1,
                  height: 22,
                  color: context.daeriColors.divider,
                ),
                _CompactStat(
                  label: 'next ticket in',
                  value: '${plant.watersUntilNextFertilizer}💧',
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ── Herbarium / My Garden Shelf ──────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'herbarium · ${plant.unlockedSpeciesCount}/${kFlowerCatalog.length} species',
                style: AppTextStyles.titleMedium,
              ),
              DaeriChip(
                label: '${plant.totalHarvests} total',
                color: AppColors.dustyRose.withAlpha(80),
                textColor: AppColors.roseDark,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'harvest blooming flowers to unlock every species & roll new seeds',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 10),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.78,
            ),
            itemCount: kFlowerCatalog.length,
            itemBuilder: (ctx, i) {
              final item = kFlowerCatalog[i];
              final count = plant.harvestCountFor(item.id);
              return _HerbariumTile(
                species: item,
                harvestCount: count,
                onTap: () => _showSpeciesDetailSheet(
                  context,
                  species: item,
                  harvests: plant.harvests
                      .where((h) => h.speciesId == item.id)
                      .toList(),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // ── Growth Stages Card ───────────────────────────────────────────
          DaeriCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'growth stages',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ...PlantStage.values.map((s) {
                  final reached = plant.stage.index >= s.index;
                  final (name, req) = switch (s) {
                    PlantStage.seedling => ('seedling', '0+ waters'),
                    PlantStage.sprout => ('sprout', '3+ waters'),
                    PlantStage.growing => ('growing', '9+ waters'),
                    PlantStage.blooming => ('blooming', '15+ waters'),
                    PlantStage.thriving => (
                      'thriving',
                      '${PlantProvider.harvestThreshold}+ waters',
                    ),
                  };
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Opacity(
                          opacity: reached ? 1.0 : 0.45,
                          child: SvgPicture.asset(
                            plant.svgAssetForStage(s),
                            width: 28,
                            height: 28,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            name,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: reached
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: reached
                                  ? context.daeriColors.textPrimary
                                  : context.daeriColors.textHint,
                            ),
                          ),
                        ),
                        Text(
                          req,
                          style: AppTextStyles.caption.copyWith(
                            color: reached
                                ? context.daeriColors.sageText
                                : context.daeriColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSpeciesDetailSheet(
    BuildContext context, {
    required FlowerSpecies species,
    required List<HarvestedPlant> harvests,
  }) {
    final unlocked = harvests.isNotEmpty;
    final (rarityBg, rarityFg) = _rarityColors(species.rarity);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final c = ctx.daeriColors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: unlocked ? rarityBg.withAlpha(70) : c.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: SvgPicture.asset(
                  species.svgAsset,
                  width: 96,
                  height: 96,
                  colorFilter: unlocked
                      ? null
                      : ColorFilter.mode(
                          c.textHint.withAlpha(120),
                          BlendMode.srcIn,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: rarityBg.withAlpha(110),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  species.rarity.label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: rarityFg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                unlocked ? species.name : '???',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                unlocked
                    ? species.description
                    : 'harvest this species once to reveal it in your herbarium.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: c.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              if (unlocked) ...[
                Text(
                  'harvested ${harvests.length} time${harvests.length == 1 ? '' : 's'}',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.roseText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ...harvests.take(3).map(
                      (h) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${DateFormat('MMM d, yyyy').format(h.harvestedAt).toLowerCase()} · ${h.watersUsed} waters · ${h.streakAtHarvest}d streak',
                          style: AppTextStyles.caption,
                        ),
                      ),
                    ),
              ],
            ],
          ),
        );
      },
    );
  }
}

(Color bg, Color fg) _rarityColors(FlowerRarity rarity) {
  return switch (rarity) {
    FlowerRarity.common => (AppColors.sage, AppColors.sageDark),
    FlowerRarity.rare => (AppColors.sky, AppColors.skyDark),
    FlowerRarity.epic => (AppColors.study, AppColors.goldMuted),
    FlowerRarity.secret => (AppColors.lavender, AppColors.lavenderDark),
  };
}

class _GachaRevealDialog extends StatefulWidget {
  const _GachaRevealDialog({
    required this.initialHarvested,
    required this.initialFirstHarvest,
    required this.initialNextSpecies,
    required this.initialIsNewDiscovery,
  });

  final FlowerSpecies? initialHarvested;
  final bool initialFirstHarvest;
  final FlowerSpecies initialNextSpecies;
  final bool initialIsNewDiscovery;

  @override
  State<_GachaRevealDialog> createState() => _GachaRevealDialogState();
}

class _GachaRevealDialogState extends State<_GachaRevealDialog> {
  late FlowerSpecies _currentSeed;
  late bool _isNewDiscovery;
  bool _isRerolled = false;

  @override
  void initState() {
    super.initState();
    _currentSeed = widget.initialNextSpecies;
    _isNewDiscovery = widget.initialIsNewDiscovery;
  }

  Future<void> _rerollInModal(PlantProvider plant) async {
    final result = await plant.rerollSeedWithFertilizer();
    if (result == null || !mounted) return;
    setState(() {
      _currentSeed = result.newSpecies;
      _isNewDiscovery = result.isNewDiscovery;
      _isRerolled = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final (rarityBg, rarityFg) = _rarityColors(_currentSeed.rarity);

    final c = context.daeriColors;
    return Dialog(
      backgroundColor: c.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_isRerolled && widget.initialHarvested != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.dustyRose.withAlpha(80),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  widget.initialFirstHarvest
                      ? 'harvested ${widget.initialHarvested!.name} · unlocked!'
                      : 'harvested ${widget.initialHarvested!.name}!',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.roseDark,
                    fontWeight: FontWeight.w800,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lavender.withAlpha(90),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'seed rerolled!',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.lavenderDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              'your next seed',
              style: AppTextStyles.caption.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (child, anim) => ScaleTransition(
                scale: CurvedAnimation(parent: anim, curve: Curves.elasticOut),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Column(
                key: ValueKey(_currentSeed.id),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          rarityBg.withAlpha(130),
                          rarityBg.withAlpha(20),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      _currentSeed.svgAsset,
                      width: 112,
                      height: 112,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    alignment: WrapAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: rarityBg.withAlpha(110),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _currentSeed.rarity.label,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: rarityFg,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (_isNewDiscovery)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.study.withAlpha(180),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'new discovery!',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.starGoldDeep,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _currentSeed.name,
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _currentSeed.description,
                    style: AppTextStyles.caption.copyWith(
                      color: c.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'rare+ pity: ${plant.gachaPity}/3 · epic+ pity: ${plant.gachaEpicPity}/5',
              style: AppTextStyles.caption.copyWith(fontSize: 11),
            ),
            const SizedBox(height: 16),
            if (plant.fertilizerTickets > 0) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _rerollInModal(plant),
                  icon: const Icon(CupertinoIcons.arrow_2_circlepath, size: 15),
                  label: Text(
                    'reroll seed (1 ticket · ${plant.fertilizerTickets} left)',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.textPrimary,
                    side: BorderSide(color: c.divider),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.sageDark,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                child: const Text('plant this seed 🌱'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HerbariumTile extends StatelessWidget {
  const _HerbariumTile({
    required this.species,
    required this.harvestCount,
    required this.onTap,
  });

  final FlowerSpecies species;
  final int harvestCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final unlocked = harvestCount > 0;
    final (rarityBg, rarityFg) = _rarityColors(species.rarity);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
        decoration: BoxDecoration(
          color: unlocked ? c.cardBg : c.surfaceAlt.withAlpha(210),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: unlocked ? rarityFg.withAlpha(110) : c.divider,
            width: unlocked ? 1.2 : 1.0,
          ),
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 4),
                Expanded(
                  child: Center(
                    child: SvgPicture.asset(
                      species.svgAsset,
                      width: 62,
                      height: 62,
                      colorFilter: unlocked
                          ? null
                          : ColorFilter.mode(
                              c.textHint.withAlpha(115),
                              BlendMode.srcIn,
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  unlocked ? species.name : '???',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: unlocked ? c.textPrimary : c.textHint,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: rarityBg.withAlpha(unlocked ? 105 : 55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    species.rarity.label,
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 9.5,
                      color: unlocked ? rarityFg : c.textHint,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (unlocked)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(130),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '×$harvestCount',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 9.5,
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniActionPill extends StatelessWidget {
  const _MiniActionPill({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: context.isDark
                ? context.daeriColors.divider
                : Colors.white.withAlpha(180),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fgColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: fgColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactStat extends StatelessWidget {
  const _CompactStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.labelLarge.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 11)),
      ],
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.emoji,
    required this.label,
    required this.value,
  });

  final String emoji;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.divider),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

class _PlantCustomizeSheet extends StatelessWidget {
  const _PlantCustomizeSheet();

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final harvests = plant.totalHarvests;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: context.daeriColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'customize pot & shelf',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'harvest flowers to unlock more skins ($harvests harvested)',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 16),

              Text('pot skin', style: AppTextStyles.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kPotSkins.map((skin) {
                  final unlocked = harvests >= skin.requiredHarvests;
                  final selected = plant.selectedPotSkinId == skin.id;
                  return GestureDetector(
                    onTap: () async {
                      if (!unlocked) {
                        DaeriToast.show(
                          context,
                          message:
                              'unlock at ${skin.requiredHarvests} harvest${skin.requiredHarvests == 1 ? '' : 's'}',
                          type: DaeriToastType.info,
                        );
                        return;
                      }
                      await plant.selectPotSkin(skin.id);
                    },
                    child: Opacity(
                      opacity: unlocked ? 1.0 : 0.45,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Color(skin.colorValue).withAlpha(110),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? context.daeriColors.textPrimary
                                : Color(skin.rimColorValue),
                            width: selected ? 2 : 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: Color(skin.colorValue),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Color(skin.rimColorValue),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              unlocked
                                  ? skin.name
                                  : '${skin.name} (${skin.requiredHarvests}h)',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: context.daeriColors.textPrimary,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              Text('shelf style', style: AppTextStyles.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kShelfStyles.map((style) {
                  final unlocked = harvests >= style.requiredHarvests;
                  final selected = plant.selectedShelfStyleId == style.id;
                  return GestureDetector(
                    onTap: () async {
                      if (!unlocked) {
                        DaeriToast.show(
                          context,
                          message:
                              'unlock at ${style.requiredHarvests} harvest${style.requiredHarvests == 1 ? '' : 's'}',
                          type: DaeriToastType.info,
                        );
                        return;
                      }
                      await plant.selectShelfStyle(style.id);
                    },
                    child: Opacity(
                      opacity: unlocked ? 1.0 : 0.45,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Color(style.plankColorValue).withAlpha(110),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? context.daeriColors.textPrimary
                                : Color(style.plankColorValue),
                            width: selected ? 2 : 1.2,
                          ),
                        ),
                        child: Text(
                          unlocked
                              ? style.name
                              : '${style.name} (${style.requiredHarvests}h)',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.daeriColors.textPrimary,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
