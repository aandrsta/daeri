import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';
import 'boss_battle_sheet.dart';

class QuestScreen extends StatefulWidget {
  const QuestScreen({super.key});

  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> {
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

  Future<void> _startBossBattle(
    BuildContext context,
    RpgProvider rpg,
    BossDefinition boss,
  ) async {
    if (boss.isWeeklyRaid && rpg.raidKeys <= 0) {
      DaeriToast.show(
        context,
        message: 'need 1 raid key! finish a to-do or habit first 🗝️',
        type: DaeriToastType.info,
      );
      return;
    }

    final result = await rpg.fightBoss(boss);
    if (result == null || !context.mounted) return;

    if (result.fertilizerTicketsGained > 0) {
      await context.read<PlantProvider>().grantFertilizerTickets(
            result.fertilizerTicketsGained,
          );
    }

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BossBattleSheet(result: result),
    );

    if (context.mounted) {
      await syncAndEvaluateBadges(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final equipped = rpg.equippedBySlot;
    final filteredGear = _slotFilter == null
        ? rpg.gear
        : rpg.gear.where((g) => g.slot == _slotFilter).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('daeri quest ⚔️'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 44),
        children: [
          // ── Hero Banner Card ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.lavender.withAlpha(115),
                  AppColors.dustyRose.withAlpha(105),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.lavenderDark.withAlpha(130),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(200),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Center(
                        child: Text('🌸', style: TextStyle(fontSize: 30)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'lv. ${rpg.level} · ⚡ ${rpg.totalPower} power',
                            style: AppTextStyles.titleLarge.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '✨ ${rpg.starShards} star shards · 🗝️ ${rpg.raidKeys}/${RpgProvider.maxRaidKeys} raid keys',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: rpg.expProgress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withAlpha(170),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.lavenderDark,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'exp ${rpg.exp} / ${rpg.expToNextLevel}'
                  '${rpg.passivePowerBonus > 0 ? ' · +${rpg.passivePowerBonus} garden & badge bonus' : ''}',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _StatPill(label: 'atk', value: '${rpg.totalAtk}'),
                    _StatPill(label: 'hp', value: '${rpg.totalHp}'),
                    _StatPill(label: 'def', value: '${rpg.totalDef}'),
                    _StatPill(label: 'crit', value: '${rpg.totalCrit}%'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ── Equipped Gear (4 Slots) ──────────────────────────────────────
          Text('equipped gear', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.15,
            children: GearSlot.values.map((slot) {
              final item = equipped[slot];
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: item != null
                        ? _gearRarityColor(item.rarity).withAlpha(150)
                        : AppColors.divider,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      item?.emoji ?? slot.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item != null
                                ? '${item.name} +${item.level}'
                                : '${slot.label} (empty)',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: item != null
                                  ? AppColors.textPrimary
                                  : AppColors.textHint,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item?.summaryBonus ?? 'complete tasks for loot',
                            style: AppTextStyles.caption.copyWith(fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),

          // ── Weekly Raid Boss ─────────────────────────────────────────────
          Text('weekly raid boss', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          _BossCard(
            boss: kWeeklyRaidBoss,
            currentHp: rpg.weeklyBossHp,
            clearedCount: rpg.weeklyBossDefeats,
            isLocked: false,
            buttonLabel: 'raid (1 🗝️)',
            onFight: () => _startBossBattle(context, rpg, kWeeklyRaidBoss),
          ),

          const SizedBox(height: 18),

          // ── Dungeon Stages ───────────────────────────────────────────────
          Text('dungeon stages', style: AppTextStyles.titleMedium),
          const SizedBox(height: 8),
          ...kDungeonBosses.map((boss) {
            final isCleared = rpg.highestStage >= boss.stage;
            final isLocked = boss.stage > rpg.highestStage + 1;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _BossCard(
                boss: boss,
                currentHp: boss.maxHp,
                clearedCount: isCleared ? 1 : 0,
                isLocked: isLocked,
                buttonLabel: isLocked
                    ? 'locked'
                    : (isCleared ? 'rematch' : 'fight!'),
                onFight: isLocked
                    ? null
                    : () => _startBossBattle(context, rpg, boss),
              ),
            );
          }),

          const SizedBox(height: 18),

          // ── Gear Inventory ───────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'gear bag (${rpg.gear.length})',
                style: AppTextStyles.titleMedium,
              ),
              Text(
                '20% drop on tasks',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                      label: '${slot.emoji} ${slot.label}',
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
            DaeriCard(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'no gear yet — complete to-dos, habits, or bosses to loot!',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          else
            ...filteredGear.map((item) {
              final rColor = _gearRarityColor(item.rarity);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DaeriCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: rColor.withAlpha(45),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: rColor.withAlpha(120)),
                        ),
                        child: Center(
                          child: Text(
                            item.emoji,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    '${item.name} +${item.level}',
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: rColor.withAlpha(45),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.rarity.label,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      fontSize: 10,
                                      color: rColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.slot.label} · ${item.summaryBonus}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SmallPillBtn(
                                label: item.isEquipped ? 'equipped' : 'equip',
                                bg: item.isEquipped
                                    ? AppColors.sageDark
                                    : AppColors.dustyRose.withAlpha(100),
                                fg: item.isEquipped
                                    ? Colors.white
                                    : AppColors.roseDark,
                                onTap: () async {
                                  await rpg.equipGear(item.id);
                                  if (context.mounted) {
                                    await syncAndEvaluateBadges(context);
                                  }
                                },
                              ),
                              if (item.level < RpgGear.maxLevel) ...[
                                const SizedBox(width: 6),
                                _SmallPillBtn(
                                  label: 'up ${item.upgradeCostShards}✨',
                                  bg: AppColors.study.withAlpha(160),
                                  fg: AppColors.textPrimary,
                                  onTap: () async {
                                    final ok = await rpg.upgradeGear(item.id);
                                    if (!ok && context.mounted) {
                                      DaeriToast.show(
                                        context,
                                        message:
                                            'need ${item.upgradeCostShards} star shards ✨',
                                        type: DaeriToastType.info,
                                      );
                                    }
                                  },
                                ),
                              ],
                            ],
                          ),
                          if (!item.isEquipped) ...[
                            const SizedBox(height: 5),
                            GestureDetector(
                              onTap: () async {
                                final ok = await showDaeriConfirmDialog(
                                  context,
                                  title: 'salvage ${item.name}?',
                                  message:
                                      'dismantle for +${item.dismantleRewardShards} star shards?',
                                  confirmLabel: 'salvage',
                                  isDestructive: false,
                                );
                                if (ok) {
                                  final shards = await rpg.dismantleGear(
                                    item.id,
                                  );
                                  if (shards > 0 && context.mounted) {
                                    DaeriToast.show(
                                      context,
                                      message:
                                          'salvaged +$shards star shards ✨',
                                    );
                                  }
                                }
                              },
                              child: Text(
                                'salvage (+${item.dismantleRewardShards}✨)',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 10.5,
                                  color: AppColors.textHint,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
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
      GearRarity.legendary => const Color(0xFFD69A1F),
    };

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(185),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.labelLarge.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
        ],
      ),
    );
  }
}

class _BossCard extends StatelessWidget {
  const _BossCard({
    required this.boss,
    required this.currentHp,
    required this.clearedCount,
    required this.isLocked,
    required this.buttonLabel,
    required this.onFight,
  });

  final BossDefinition boss;
  final int currentHp;
  final int clearedCount;
  final bool isLocked;
  final String buttonLabel;
  final VoidCallback? onFight;

  @override
  Widget build(BuildContext context) {
    final ratio =
        boss.maxHp == 0 ? 0.0 : (currentHp / boss.maxHp).clamp(0.0, 1.0);

    return DaeriCard(
      color: isLocked ? AppColors.scaffoldBg : AppColors.cardBg,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Opacity(
                opacity: isLocked ? 0.45 : 1.0,
                child: Text(boss.emoji, style: const TextStyle(fontSize: 30)),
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
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: isLocked
                            ? AppColors.textHint
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'rec. power ${boss.recommendedPower} · +${boss.rewardExp} exp · +${boss.rewardShards} ✨'
                      '${clearedCount > 0 ? (boss.isWeeklyRaid ? ' · $clearedCount defeats' : ' · cleared ✓') : ''}',
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: onFight,
                style: ElevatedButton.styleFrom(
                  backgroundColor: boss.isWeeklyRaid
                      ? AppColors.lavenderDark
                      : AppColors.roseDark,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.divider,
                  disabledForegroundColor: AppColors.textHint,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
          if (boss.isWeeklyRaid) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: AppColors.divider,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.error,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'hp $currentHp / ${boss.maxHp}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.lavenderDark : AppColors.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.lavenderDark : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SmallPillBtn extends StatelessWidget {
  const _SmallPillBtn({
    required this.label,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 10.5,
            color: fg,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
