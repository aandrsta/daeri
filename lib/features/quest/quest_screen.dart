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
      }
    });
  }

  Future<void> _openShop(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QuestShopSheet(),
    );
  }

  Future<void> _openGearDetail(BuildContext context, RpgGear item) async {
    await showModalBottomSheet<void>(
      context: context,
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
    if (boss.isWeeklyRaid && rpg.raidKeys <= 0) {
      DaeriToast.show(
        context,
        message: 'need 1 raid key — craft from 5 dungeon keys or buy in shop',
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
    if (result.morningMistGained > 0) {
      await plant.grantMorningMist(result.morningMistGained);
      if (context.mounted) {
        await recordCodexItem(
          context,
          'morning_mist',
          amount: result.morningMistGained,
        );
      }
    }
    if (result.sunbeamBottlesGained > 0) {
      await plant.grantSunbeamBottle(result.sunbeamBottlesGained);
      if (context.mounted) {
        await recordCodexItem(
          context,
          'sunbeam_bottle',
          amount: result.sunbeamBottlesGained,
        );
      }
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
    if (rpg.towerAttemptsRemaining <= 0) {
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
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 44),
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
            // ── Daily Bounty Board (3 Random Daily Quests) ─────────────────
            Text(
              'daily bounties',
              style: PixelText.style(fontSize: 13),
            ),
            const SizedBox(height: 8),
            PixelBox(
              color: context.daeriColors.cardBg,
              shadowOffset: 2,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: rpg.dailyBounties.asMap().entries.map((entry) {
                  final i = entry.key;
                  final b = entry.value;
                  final c = context.daeriColors;
                  return Padding(
                    padding: EdgeInsets.only(bottom: i < 2 ? 10 : 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      b.title,
                                      style: PixelText.style(
                                        fontSize: 11,
                                        color: b.claimed
                                            ? c.textHint
                                            : c.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${b.progress}/${b.target}',
                                    style: PixelText.style(
                                      fontSize: 10,
                                      color: b.isCompleted
                                          ? c.sageText
                                          : c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              PixelProgressBar(
                                value: b.target == 0
                                    ? 0
                                    : (b.progress / b.target).clamp(0.0, 1.0),
                                fillColor: b.claimed
                                    ? c.textHint
                                    : b.isCompleted
                                    ? AppColors.sageDark
                                    : AppColors.lavenderDark,
                                height: 6,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '+${b.rewardExp} exp · +${b.rewardShards} shards',
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        PixelButton(
                          label: b.claimed
                              ? 'claimed'
                              : (b.canClaim ? 'claim' : 'active'),
                          backgroundColor: b.canClaim
                              ? AppColors.sageDark
                              : c.divider,
                          foregroundColor: b.canClaim
                              ? Colors.white
                              : c.textSecondary,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          enabled: b.canClaim,
                          onTap: b.canClaim
                              ? () async {
                                  final res = await rpg.claimBounty(b.id);
                                  if (res.claimed && context.mounted) {
                                    final plant = context.read<PlantProvider>();
                                    if (res.morningMistGained > 0) {
                                      await plant.grantMorningMist(
                                        res.morningMistGained,
                                      );
                                      if (context.mounted) {
                                        await recordCodexItem(
                                          context,
                                          'morning_mist',
                                          amount: res.morningMistGained,
                                        );
                                      }
                                    }
                                    if (res.sunbeamBottlesGained > 0) {
                                      await plant.grantSunbeamBottle(
                                        res.sunbeamBottlesGained,
                                      );
                                      if (context.mounted) {
                                        await recordCodexItem(
                                          context,
                                          'sunbeam_bottle',
                                          amount: res.sunbeamBottlesGained,
                                        );
                                      }
                                    }
                                    if (res.starPrismsGained > 0 &&
                                        context.mounted) {
                                      await recordCodexItem(
                                        context,
                                        'star_prism',
                                        amount: res.starPrismsGained,
                                      );
                                    }
                                    if (!context.mounted) return;
                                    final bonusParts = <String>[
                                      '+${res.expGained} exp',
                                      '+${res.shardsGained} shards',
                                      if (res.dungeonKeysGained > 0)
                                        '+${res.dungeonKeysGained} dungeon key',
                                      if (res.morningMistGained > 0)
                                        '+1 morning mist',
                                      if (res.sunbeamBottlesGained > 0)
                                        '+1 sunbeam bottle',
                                      if (res.starPrismsGained > 0)
                                        '+1 star prism',
                                      if (res.leveledUp) 'level up!',
                                    ];
                                    DaeriToast.show(
                                      context,
                                      message:
                                          'bounty claimed! ${bonusParts.join(' · ')}',
                                    );
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Weekly Raid Boss ───────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'weekly raid',
                  style: PixelText.style(fontSize: 13),
                ),
                if (rpg.canCraftRaidKey)
                  PixelButton(
                    label: 'craft key',
                    backgroundColor: AppColors.lavenderDark,
                    fontSize: 10,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    onTap: () async {
                      final ok = await rpg.craftRaidKeyFromDungeonKeys();
                      if (ok && context.mounted) {
                        DaeriToast.show(
                          context,
                          message: 'crafted +1 raid key from 5 dungeon keys',
                        );
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _BossCard(
              boss: kWeeklyRaidBoss,
              heroPower: rpg.totalPower,
              currentHp: rpg.weeklyBossHp,
              isLocked: false,
              buttonLabel: 'raid',
              weeklyRaidAttempts: rpg.weeklyRaidAttempts,
              weeklyRaidClears: rpg.weeklyRaidClears,
              onFight: () => _startBossBattle(context, rpg, kWeeklyRaidBoss),
              onLongPress: () {
                HapticFeedback.mediumImpact();
                BossDetailSheet.show(
                  context,
                  boss: kWeeklyRaidBoss,
                  kind: BossEncounterKind.weeklyRaid,
                  heroPower: rpg.totalPower,
                  currentHp: rpg.weeklyBossHp,
                  isLocked: false,
                  buttonLabel: 'raid',
                  weeklyRaidAttempts: rpg.weeklyRaidAttempts,
                  weeklyRaidClears: rpg.weeklyRaidClears,
                  onFight: () => _startBossBattle(context, rpg, kWeeklyRaidBoss),
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Weekly Modifier & Endless Starlight Tower ─────────────────
            PixelBox(
              color: AppColors.study.withAlpha(context.isDark ? 35 : 95),
              borderColor: AppColors.amberDark,
              shadowOffset: 2,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                children: [
                  const PixelSprite(spriteId: 'star_prism', size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'weekly mod: ${rpg.activeWeeklyModifier.name} · ${rpg.activeWeeklyModifier.description}',
                      style: PixelText.style(
                        fontSize: 9.5,
                        color: context.daeriColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'starlight tower',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'best f.${rpg.towerBestFloor} · ${rpg.towerAttemptsRemaining}/${RpgProvider.maxDailyTowerAttempts} tries',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _BossCard(
              boss: rpg.nextTowerBoss,
              heroPower: rpg.totalPower,
              currentHp: rpg.nextTowerBoss.maxHp,
              isLocked: false,
              buttonLabel: rpg.towerAttemptsRemaining > 0
                  ? 'climb f.${rpg.nextTowerFloor}'
                  : 'done today',
              onFight: rpg.towerAttemptsRemaining > 0
                  ? () => _startTowerBattle(context, rpg)
                  : null,
              onLongPress: () {
                HapticFeedback.mediumImpact();
                BossDetailSheet.show(
                  context,
                  boss: rpg.nextTowerBoss,
                  kind: BossEncounterKind.starlightTower,
                  heroPower: rpg.totalPower,
                  currentHp: rpg.nextTowerBoss.maxHp,
                  isLocked: false,
                  buttonLabel: rpg.towerAttemptsRemaining > 0
                      ? 'climb f.${rpg.nextTowerFloor}'
                      : 'done today',
                  towerBestFloor: rpg.towerBestFloor,
                  towerAttemptsRemaining: rpg.towerAttemptsRemaining,
                  onFight: rpg.towerAttemptsRemaining > 0
                      ? () => _startTowerBattle(context, rpg)
                      : null,
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Companion Expeditions (4-8h AFK Dispatch) ──────────────────
            const CompanionExpeditionsSection(),

            const SizedBox(height: 16),

            // ── Dungeon Stages (Resets Weekly) ─────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'dungeon stages',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'resets weekly · ${rpg.weeklyDungeonStage}/${kDungeonBosses.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...kDungeonBosses.map((boss) {
              final isClearedThisWeek = rpg.weeklyDungeonStage >= boss.stage;
              final isLocked = boss.stage > rpg.weeklyDungeonStage + 1;
              final label = isLocked
                  ? 'locked'
                  : (isClearedThisWeek ? 'rematch' : 'fight');
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BossCard(
                  boss: boss,
                  heroPower: rpg.totalPower,
                  currentHp: boss.maxHp,
                  isLocked: isLocked,
                  buttonLabel: label,
                  onFight: isLocked
                      ? null
                      : () => _startBossBattle(context, rpg, boss),
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    BossDetailSheet.show(
                      context,
                      boss: boss,
                      kind: BossEncounterKind.dungeonStage,
                      heroPower: rpg.totalPower,
                      currentHp: boss.maxHp,
                      isLocked: isLocked,
                      isClearedThisWeek: isClearedThisWeek,
                      buttonLabel: label,
                      onFight: isLocked
                          ? null
                          : () => _startBossBattle(context, rpg, boss),
                    );
                  },
                ),
              );
            }),
          ] else if (_activeTab == _QuestTab.gear) ...[
            // ── Equipped Gear (4 Slots) ────────────────────────────────────
            Text(
              'equipped',
              style: PixelText.style(fontSize: 13),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: context.adaptiveAspectRatio(2.3),
              children: GearSlot.values.map((slot) {
                final c = context.daeriColors;
                final item = equipped[slot];
                final rColor = item != null
                    ? _gearRarityColor(item.rarity)
                    : c.divider;
                return PixelBox(
                  onTap: item != null
                      ? () => _openGearDetail(context, item)
                      : null,
                  color: c.cardBg,
                  borderColor: item != null ? rColor : c.textHint,
                  shadowOffset: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      if (item != null)
                        PixelSprite(spriteId: item.templateId, size: 26)
                      else
                        Text(slot.emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item != null
                              ? '${item.name} +${item.level}'
                              : slot.label,
                          style: PixelText.style(
                            fontSize: 10.5,
                            color: item != null ? c.textPrimary : c.textHint,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

            // ── Gear Loadout Presets (3 Quick Build Slots) ─────────────────
            const SizedBox(height: 10),
            Row(
              children: rpg.loadouts.map((preset) {
                final c = context.daeriColors;
                final isLast = preset.slotIndex == rpg.loadouts.length - 1;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : 6),
                    child: PixelBox(
                      color: c.cardBg,
                      borderColor: preset.isEmpty
                          ? c.divider
                          : AppColors.lavenderDark,
                      shadowOffset: 1,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                if (preset.isEmpty) {
                                  await rpg.saveLoadout(preset.slotIndex);
                                  if (context.mounted) {
                                    DaeriToast.show(
                                      context,
                                      message:
                                          'saved current gear to ${preset.name}',
                                    );
                                  }
                                  return;
                                }
                                final res = await rpg.applyLoadout(
                                  preset.slotIndex,
                                );
                                if (!context.mounted) return;
                                await syncAndEvaluateBadges(
                                  context,
                                  showToast: false,
                                );
                                if (!context.mounted) return;
                                DaeriToast.show(
                                  context,
                                  message: res.skippedCount > 0
                                      ? 'loaded ${preset.name} (${res.equippedCount} equipped, ${res.skippedCount} skipped)'
                                      : 'loaded ${preset.name} (${res.equippedCount} slots)',
                                );
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preset.name,
                                    style: PixelText.style(
                                      fontSize: 9.5,
                                      color: preset.isEmpty
                                          ? c.textHint
                                          : c.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    preset.isEmpty
                                        ? 'tap to save'
                                        : '${preset.savedCount}/4 gear',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: PixelText.style(
                                      fontSize: 8,
                                      color: c.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () async {
                              await rpg.saveLoadout(preset.slotIndex);
                              if (context.mounted) {
                                DaeriToast.show(
                                  context,
                                  message: 'updated ${preset.name}',
                                );
                              }
                            },
                            child: Icon(
                              Icons.bookmark_add_outlined,
                              size: 14,
                              color: c.lavenderText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            // ── Active Gear Set Bonuses ────────────────────────────────────
            const SizedBox(height: 10),
            if (rpg.activeSetBonuses.isNotEmpty)
              PixelBox(
                color: context.daeriColors.surfaceAlt,
                borderColor: AppColors.starGoldDark,
                shadowOffset: 2,
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rpg.activeSetBonuses.map((bonus) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: context.isDark
                                  ? AppColors.starGold.withAlpha(45)
                                  : AppColors.starGoldBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.starGoldDark),
                            ),
                            child: Text(
                              '${bonus.setDef.name} (${bonus.equippedCount}pc)',
                              style: PixelText.style(
                                fontSize: 9.5,
                                color: context.daeriColors.goldText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              bonus.summary,
                              style: PixelText.style(
                                fontSize: 10,
                                color: context.daeriColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              )
            else
              Text(
                'tip: equip 2+ pieces from the same set (sakura, matcha, starlight, cloud, lunar, honey) for set bonus stats',
                style: PixelText.style(
                  fontSize: 9.5,
                  color: context.daeriColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),

            const SizedBox(height: 14),

            // ── Gear Bag ───────────────────────────────────────────────────
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'gear bag (${rpg.gear.length})',
                  style: PixelText.style(fontSize: 13),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PixelButton(
                      label: 'auto-equip',
                      backgroundColor: AppColors.sageDark,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      enabled: rpg.gear.isNotEmpty,
                      onTap: rpg.gear.isNotEmpty
                          ? () => _handleAutoEquip(context, rpg)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    PixelButton(
                      label: extrasPreview.count > 0
                          ? 'salvage (+${extrasPreview.totalShards})'
                          : 'salvage',
                      backgroundColor: AppColors.study,
                      foregroundColor: AppColors.textPrimary,
                      fontSize: 10,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      enabled: extrasPreview.count > 0,
                      onTap: extrasPreview.count > 0
                          ? () => _handleSalvageExtras(context, rpg)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _SlotChip(
                    label: 'all',
                    selected: _slotFilter == null,
                    onTap: () => setState(() => _slotFilter = null),
                  ),
                  const SizedBox(width: 6),
                  ...GearSlot.values.map(
                    (slot) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _SlotChip(
                        label: slot.label,
                        selected: _slotFilter == slot,
                        onTap: () => setState(() => _slotFilter = slot),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            if (filteredGear.isEmpty)
              PixelBox(
                color: context.daeriColors.cardBg,
                shadowOffset: 2,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'no gear yet',
                      style: PixelText.style(
                        fontSize: 10.5,
                        color: context.daeriColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else
              ...filteredGear.map((item) {
                final c = context.daeriColors;
                final rColor = _gearRarityColor(item.rarity);
                final compatible = rpg.canEquipGear(item);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PixelBox(
                    onTap: () => _openGearDetail(context, item),
                    color: compatible ? c.cardBg : c.surfaceAlt,
                    borderColor: item.isEquipped
                        ? AppColors.sageDark
                        : (compatible ? c.pixelBorder : c.divider),
                    shadowOffset: compatible ? 2 : 1,
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Opacity(
                          opacity: compatible ? 1.0 : 0.65,
                          child: PixelBox(
                            color: rColor.withAlpha(45),
                            borderColor: rColor,
                            shadowOffset: 2,
                            padding: const EdgeInsets.all(6),
                            child: PixelSprite(
                              spriteId: item.templateId,
                              size: 26,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: rColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      '${item.name} +${item.level}',
                                      style: PixelText.style(
                                        fontSize: 11.5,
                                        color: compatible
                                            ? c.textPrimary
                                            : c.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (item.rating > 1) ...[
                                    const SizedBox(width: 5),
                                    Text(
                                      item.ratingLabel,
                                      style: PixelText.style(
                                        fontSize: 9.5,
                                        color: c.goldText,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (!compatible) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'for ${item.allowedJobsLabel}',
                                  style: PixelText.style(
                                    fontSize: 8.5,
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        PixelButton(
                          label: item.isEquipped
                              ? 'equipped'
                              : (compatible ? 'equip' : 'locked'),
                          backgroundColor: item.isEquipped
                              ? AppColors.sageDark
                              : (compatible
                                    ? AppColors.dustyRose.withAlpha(110)
                                    : c.divider),
                          foregroundColor: item.isEquipped
                              ? Colors.white
                              : (compatible
                                    ? AppColors.roseDark
                                    : c.textSecondary),
                          borderColor: item.isEquipped
                              ? AppColors.sageDark
                              : (compatible ? AppColors.roseDark : c.divider),
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onTap: () async {
                            if (!item.isEquipped && !compatible) {
                              DaeriToast.show(
                                context,
                                message:
                                    'only for ${item.allowedJobsLabel} — reforge in forge tab',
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
                      ],
                    ),
                  ),
                );
              }),
          ] else ...[
            // ── Forge & Fusion Lab ─────────────────────────────────────────
            const ForgeLabPanel(),
          ],
        ],
      ),
    );
  }
}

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
