import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';
import 'boss_battle_sheet.dart';
import 'boss_detail_sheet.dart';
import 'expedition_sheet.dart';
import 'fusion_sheet.dart';
import 'gear_detail_sheet.dart';
import 'hero_stats_breakdown_sheet.dart';
import 'job_roll_sheet.dart';
import 'quest_shop_sheet.dart';

part 'quest_battle_tab.dart';
part 'quest_gear_tab.dart';
part 'quest_widgets.dart';

enum _QuestTab { battle, gear, forge }

class QuestScreen extends StatefulWidget {
  const QuestScreen({super.key});

  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> {
  _QuestTab _activeTab = _QuestTab.battle;
  GearSlot? _slotFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        syncAndEvaluateBadges(context, showToast: false);
        _syncBountyContext();
      }
    });
  }

  void _syncBountyContext() {
    try {
      final rpg = context.read<RpgProvider>();
      final todos = context.read<TodoProvider>();
      final habits = context.read<HabitProvider>();
      final plant = context.read<PlantProvider>();
      final pending = todos.pendingTodos;
      final highPriorityCount = pending.where((t) => t.priority >= 1).length;
      rpg.updateBountyContext(
        BountyContextSnapshot(
          pendingHighPriorityTodosCount: highPriorityCount,
          pendingTodosCount: pending.length,
          scheduledHabitsTodayCount: habits.totalToday,
          fertilizerTicketsCount: plant.fertilizerTickets,
        ),
      );
    } on ProviderNotFoundException {
      // Allow isolated widget tests without all providers mounted.
    }
  }

  Future<void> _openShop(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuestShopSheet(),
    );
  }

  Future<void> _openGearDetail(BuildContext context, RpgGear item) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GearDetailSheet(
        gearId: item.id,
        rarityColor: _gearRarityColor(item.rarity),
      ),
    );
  }

  Future<void> _startBossBattle(
    BuildContext context,
    RpgProvider rpg,
    BossDefinition boss,
  ) async {
    if (boss.isWeeklyRaid && !rpg.canEnterWeeklyRaid) {
      DaeriToast.show(
        context,
        message:
            'weekly raid limit reached (${RpgProvider.maxWeeklyRaidAttempts}/${RpgProvider.maxWeeklyRaidAttempts}) — resets monday',
        type: DaeriToastType.info,
      );
      return;
    }
    if (boss.isWeeklyRaid && rpg.raidKeys <= 0) {
      DaeriToast.show(
        context,
        message: 'need 1 raid key — craft from 5 dungeon keys or buy in shop',
        type: DaeriToastType.info,
      );
      return;
    }
    if (!boss.isWeeklyRaid && !rpg.canEnterWeeklyDungeon) {
      DaeriToast.show(
        context,
        message:
            'weekly dungeon limit reached (${RpgProvider.maxWeeklyDungeonAttempts}/${RpgProvider.maxWeeklyDungeonAttempts}) — resets monday',
        type: DaeriToastType.info,
      );
      return;
    }
    if (!boss.isWeeklyRaid && rpg.dungeonKeys <= 0) {
      DaeriToast.show(
        context,
        message: 'need 1 dungeon key — finish a to-do or habit first',
        type: DaeriToastType.info,
      );
      return;
    }

    final equippedSnapshot = Map<GearSlot, RpgGear?>.from(rpg.equippedBySlot);
    final result = await rpg.fightBoss(boss);
    if (result == null || !context.mounted) return;

    final plant = context.read<PlantProvider>();
    if (result.fertilizerTicketsGained > 0) {
      await plant.grantFertilizerTickets(result.fertilizerTicketsGained);
      if (context.mounted) {
        await recordCodexItem(
          context,
          'fertilizer',
          amount: result.fertilizerTicketsGained,
        );
      }
    }
    if (result.victory && context.mounted) {
      await recordCodexBoss(context, boss.effectiveCodexId);
    }
    if (result.starPrismsGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'star_prism',
        amount: result.starPrismsGained,
      );
    }
    if (result.dungeonKeysGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'dungeon_key',
        amount: result.dungeonKeysGained,
      );
    }
    if (result.raidKeysGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'raid_key',
        amount: result.raidKeysGained,
      );
    }
    if (result.jobScrollsGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'job_scroll',
        amount: result.jobScrollsGained,
      );
    }
    if (result.droppedGear != null && context.mounted) {
      await recordCodexGear(context, result.droppedGear!);
    }

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BossBattleSheet(
        result: result,
        equippedBySlot: equippedSnapshot,
        heroJob: rpg.heroJob,
        hasMaxBondAura: rpg.hasMaxBondAura,
      ),
    );

    if (context.mounted) {
      await syncAndEvaluateBadges(context);
    }
  }

  Future<void> _startTowerBattle(BuildContext context, RpgProvider rpg) async {
    if (rpg.isTowerWeeklyLimitReached) {
      DaeriToast.show(
        context,
        message:
            'weekly tower limit reached (${RpgProvider.maxWeeklyTowerAttempts}/${RpgProvider.maxWeeklyTowerAttempts}) — resets monday',
        type: DaeriToastType.info,
      );
      return;
    }
    if (rpg.towerDailyAttemptsRemaining <= 0) {
      DaeriToast.show(
        context,
        message: 'no tower attempts left today — resets tomorrow',
        type: DaeriToastType.info,
      );
      return;
    }

    final equippedSnapshot = Map<GearSlot, RpgGear?>.from(rpg.equippedBySlot);
    final result = await rpg.fightTowerFloor();
    if (result == null || !context.mounted) return;

    if (result.victory && result.boss.isTowerBoss && context.mounted) {
      await recordCodexBoss(context, result.boss.effectiveCodexId);
    }
    if (result.starPrismsGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'star_prism',
        amount: result.starPrismsGained,
      );
    }
    if (result.jobScrollsGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'job_scroll',
        amount: result.jobScrollsGained,
      );
    }
    if (result.droppedGear != null && context.mounted) {
      await recordCodexGear(context, result.droppedGear!);
    }

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BossBattleSheet(
        result: result,
        equippedBySlot: equippedSnapshot,
        heroJob: rpg.heroJob,
        hasMaxBondAura: rpg.hasMaxBondAura,
      ),
    );
    if (context.mounted) {
      await syncAndEvaluateBadges(context);
    }
  }

  Future<void> _handleAutoEquip(BuildContext context, RpgProvider rpg) async {
    final changed = await rpg.autoEquipBest();
    if (!context.mounted) return;
    if (changed > 0) {
      await syncAndEvaluateBadges(context);
      if (!context.mounted) return;
      DaeriToast.show(
        context,
        message:
            'auto-equipped best gear ($changed slot${changed == 1 ? '' : 's'})',
      );
    } else {
      DaeriToast.show(
        context,
        message: 'best gear is already equipped',
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _handleSalvageExtras(
    BuildContext context,
    RpgProvider rpg,
  ) async {
    final preview = rpg.salvageExtrasPreview();
    if (preview.count == 0) {
      DaeriToast.show(
        context,
        message: preview.protectedDupes > 0
            ? 'all ${preview.protectedDupes} extra item(s) are mergeable duplicates — check forge tab'
            : 'no unequipped common/uncommon gear to salvage',
        type: DaeriToastType.info,
      );
      return;
    }

    final protectedNote = preview.protectedDupes > 0
        ? ' (${preview.protectedDupes} mergeable duplicate${preview.protectedDupes == 1 ? '' : 's'} kept safe)'
        : '';
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'salvage ${preview.count} extra gear?',
      message:
          'dismantle unequipped common & uncommon gear for +${preview.totalShards} shards?$protectedNote',
      confirmLabel: 'salvage all',
      isDestructive: false,
      usePixelFont: true,
    );
    if (!ok || !context.mounted) return;

    final res = await rpg.salvageExtras();
    if (!context.mounted) return;
    if (res.count > 0) {
      DaeriToast.show(
        context,
        message: 'salvaged ${res.count} gear for +${res.totalShards} shards',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final equipped = rpg.equippedBySlot;
    final filteredGear = _slotFilter == null
        ? rpg.gear
        : rpg.gear.where((g) => g.slot == _slotFilter).toList();
    final extrasPreview = rpg.salvageExtrasPreview();

    return Scaffold(
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'daeri',
                  style: AppTextStyles.displayMedium.copyWith(
                    fontFamily: Theme.of(context).textTheme.displayMedium?.fontFamily,
                    color: AppColors.roseDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const TextSpan(text: ' '),
                TextSpan(
                  text: 'quest',
                  style: PixelText.style(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: context.daeriColors.lavenderText,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          Center(
            child: PixelButton(
              label: 'codex',
              backgroundColor: AppColors.sageDark,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              fontSize: 11,
              onTap: () => context.push('/codex?tab=gear'),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: PixelButton(
                label: 'shop',
                backgroundColor: AppColors.lavenderDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                fontSize: 11,
                onTap: () => _openShop(context),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        key: const PageStorageKey('quest_list'),
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          // ── Compact Visual-First Hero Header ─────────────────────────────
          PixelBox(
            color: AppColors.lavender.withAlpha(context.isDark ? 45 : 85),
            borderColor: context.daeriColors.pixelBorder,
            shadowColor: context.isDark
                ? context.daeriColors.pixelShadow
                : AppColors.lavenderDark.withAlpha(110),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PixelBox(
                      color: context.daeriColors.cardBg,
                      borderColor: AppColors.lavenderDark,
                      shadowOffset: 2,
                      padding: const EdgeInsets.all(6),
                      child: DynamicHeroPixelSprite(
                        equippedBySlot: equipped,
                        heroJob: rpg.heroJob,
                        jobTier: rpg.jobTier,
                        hasMaxBondAura: rpg.hasMaxBondAura,
                        size: 50,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'lv. ${rpg.level}',
                                      style: PixelText.style(
                                        fontSize: 12,
                                        color: context.daeriColors.lavenderText,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: GestureDetector(
                                        onTap: () => JobRollSheet.show(context),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (rpg.canAwakenJob ||
                                                    rpg.canAdvanceJobTier)
                                                ? AppColors.roseDark
                                                : (rpg.heroJob != null
                                                      ? AppColors.lavenderDark
                                                            .withAlpha(
                                                              context.isDark
                                                                  ? 95
                                                                  : 45,
                                                            )
                                                      : context
                                                            .daeriColors
                                                            .cardBg
                                                            .withAlpha(200)),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: (rpg.canAwakenJob ||
                                                      rpg.canAdvanceJobTier)
                                                  ? AppColors.roseDark
                                                  : AppColors.lavenderDark,
                                              width: 1.1,
                                            ),
                                          ),
                                          child: Text(
                                            rpg.canAwakenJob
                                                ? 'roll job!'
                                                : (rpg.canAdvanceJobTier
                                                      ? 'awaken t${rpg.nextJobTierTarget}!'
                                                      : (rpg.heroJob != null
                                                            ? rpg
                                                                  .activeJobTierBadge
                                                            : 'job: lv. ${RpgProvider.jobUnlockLevel}')),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: PixelText.style(
                                              fontSize: 9,
                                              color: (rpg.canAwakenJob ||
                                                      rpg.canAdvanceJobTier)
                                                  ? Colors.white
                                                  : context
                                                        .daeriColors
                                                        .textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${rpg.totalPower}',
                                    style: PixelText.style(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'pwr',
                                    style: PixelText.style(
                                      fontSize: 9.5,
                                      color: context.daeriColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          PixelProgressBar(
                            value: rpg.expProgress,
                            fillColor: AppColors.lavenderDark,
                            height: 8,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _CurrencyBadge(
                            spriteId: 'star_shard',
                            value: '${rpg.starShards}',
                          ),
                          _CurrencyBadge(
                            spriteId: 'dungeon_key',
                            value: '${rpg.dungeonKeys}',
                          ),
                          _CurrencyBadge(
                            spriteId: 'raid_key',
                            value: '${rpg.raidKeys}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => HeroStatsBreakdownSheet.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: context.isDark
                              ? context.daeriColors.cardBg.withAlpha(220)
                              : Colors.white.withAlpha(220),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.lavenderDark.withAlpha(150),
                          ),
                        ),
                        child: Text(
                          'show full',
                          style: PixelText.style(
                            fontSize: 9,
                            color: context.daeriColors.lavenderText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => HeroStatsBreakdownSheet.show(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? context.daeriColors.cardBg.withAlpha(180)
                          : Colors.white.withAlpha(175),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.lavenderDark.withAlpha(90),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MiniStat(
                            label: 'atk',
                            value: '${rpg.totalAtk}',
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(label: 'hp', value: '${rpg.totalHp}'),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: 'def',
                            value: '${rpg.totalDef}',
                          ),
                        ),
                        Expanded(
                          child: _MiniStat(
                            label: 'crit',
                            value: '${rpg.totalCrit}%',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (rpg.activeCompanionQuote != null &&
                    rpg.equippedCompanion != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.daeriColors.cardBg.withAlpha(210),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.roseDark.withAlpha(110),
                      ),
                    ),
                    child: Text(
                      '${rpg.equippedCompanion!.name} (bond lv.${rpg.activeCompanionBondLevel}): "${rpg.activeCompanionQuote!}"',
                      style: PixelText.style(
                        fontSize: 9,
                        color: context.daeriColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (rpg.canAwakenJob || rpg.canAdvanceJobTier) ...[
            const SizedBox(height: 10),
            PixelBox(
              onTap: () => JobRollSheet.show(context),
              color: AppColors.dustyRose.withAlpha(context.isDark ? 55 : 120),
              borderColor: AppColors.roseDark,
              shadowOffset: 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const PixelSprite(spriteId: 'job_scroll', size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      rpg.canAwakenJob
                          ? 'lv. ${RpgProvider.jobUnlockLevel} reached! roll your hero job + free rare weapon'
                          : 'lv. ${rpg.nextJobTierRequiredLevel} reached! awaken tier ${rpg.nextJobTierTarget} job now',
                      style: PixelText.style(
                        fontSize: 10,
                        color: context.daeriColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PixelButton(
                    label: rpg.canAwakenJob ? 'roll' : 'awaken',
                    backgroundColor: AppColors.roseDark,
                    fontSize: 10,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    onTap: () => JobRollSheet.show(context),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // ── Sub-Tab Pills (battle | gear | forge) ────────────────────────
          DaeriSegmentBar<_QuestTab>(
            options: const [
              DaeriSegmentOption(value: _QuestTab.battle, label: 'battle'),
              DaeriSegmentOption(value: _QuestTab.gear, label: 'gear'),
              DaeriSegmentOption(value: _QuestTab.forge, label: 'forge'),
            ],
            selected: _activeTab,
            activeColor: AppColors.lavender.withAlpha(135),
            labelStyle: PixelText.style(fontSize: 11),
            onChanged: (v) => setState(() => _activeTab = v),
          ),

          const SizedBox(height: 16),

          if (_activeTab == _QuestTab.battle) ...[
            ..._buildBattleTab(context, rpg),
          ] else if (_activeTab == _QuestTab.gear) ...[
            ..._buildGearTab(context, rpg, equipped, filteredGear, extrasPreview),
          ] else ...[
            // ── Forge & Fusion Lab ─────────────────────────────────────────
            const ForgeLabPanel(),
          ],
        ],
      ),
    );
  }

  void _setSlotFilter(GearSlot? slot) => setState(() => _slotFilter = slot);
}
