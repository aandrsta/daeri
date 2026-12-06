import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';
import 'boss_battle_sheet.dart';
import 'gear_detail_sheet.dart';
import 'quest_shop_sheet.dart';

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
      builder: (_) => BossBattleSheet(
        result: result,
        equippedBySlot: equippedSnapshot,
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
        message: 'no unequipped common/uncommon gear to salvage',
        type: DaeriToastType.info,
      );
      return;
    }

    final ok = await showDaeriConfirmDialog(
      context,
      title: 'salvage ${preview.count} extra gear?',
      message:
          'dismantle all unequipped common & uncommon gear for +${preview.totalShards} shards?',
      confirmLabel: 'salvage all',
      isDestructive: false,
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
        title: Text(
          'daeri quest',
          style: PixelText.style(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        actions: [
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
          // ── Dynamic Pixel Hero Banner Card ───────────────────────────────
          PixelBox(
            color: AppColors.lavender.withAlpha(85),
            borderColor: const Color(0xFF5D4C5C),
            shadowColor: AppColors.lavenderDark.withAlpha(110),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PixelBox(
                      color: AppColors.cardBg,
                      borderColor: AppColors.lavenderDark,
                      shadowOffset: 2,
                      padding: const EdgeInsets.all(6),
                      child: DynamicHeroPixelSprite(
                        equippedBySlot: equipped,
                        size: 52,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'lv. ${rpg.level} · ${rpg.totalPower} power',
                            style: PixelText.style(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${rpg.starShards} shards · ${rpg.dungeonKeys}/${RpgProvider.maxDungeonKeys} d-keys · ${rpg.raidKeys}/${RpgProvider.maxRaidKeys} r-keys',
                            style: PixelText.style(
                              fontSize: 10,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PixelProgressBar(
                  value: rpg.expProgress,
                  fillColor: AppColors.lavenderDark,
                  height: 10,
                ),
                const SizedBox(height: 6),
                Text(
                  'exp ${rpg.exp} / ${rpg.expToNextLevel}'
                  '${rpg.passivePowerBonus > 0 ? ' · +${rpg.passivePowerBonus} garden & badge power' : ''}',
                  style: PixelText.style(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PixelStatPill(label: 'atk', value: '${rpg.totalAtk}'),
                    _PixelStatPill(label: 'hp', value: '${rpg.totalHp}'),
                    _PixelStatPill(label: 'def', value: '${rpg.totalDef}'),
                    _PixelStatPill(label: 'crit', value: '${rpg.totalCrit}%'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ── Equipped Gear (4 Slots) ──────────────────────────────────────
          Text(
            'equipped gear',
            style: PixelText.style(fontSize: 13.5),
          ),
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
              final rColor =
                  item != null ? _gearRarityColor(item.rarity) : AppColors.divider;
              return PixelBox(
                onTap: item != null ? () => _openGearDetail(context, item) : null,
                color: AppColors.cardBg,
                borderColor: item != null ? rColor : const Color(0xFF9E8FA0),
                shadowOffset: 2,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    if (item != null)
                      PixelSprite(spriteId: item.templateId, size: 28)
                    else
                      Text(slot.emoji, style: const TextStyle(fontSize: 20)),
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
                            style: PixelText.style(
                              fontSize: 10.5,
                              color: item != null
                                  ? AppColors.textPrimary
                                  : AppColors.textHint,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'weekly raid boss',
                style: PixelText.style(fontSize: 13.5),
              ),
              if (rpg.canCraftRaidKey)
                GestureDetector(
                  onTap: () async {
                    final ok = await rpg.craftRaidKeyFromDungeonKeys();
                    if (ok && context.mounted) {
                      DaeriToast.show(
                        context,
                        message: 'crafted +1 raid key from 5 dungeon keys',
                      );
                    }
                  },
                  child: Text(
                    'craft raid key (5 d-keys)',
                    style: PixelText.style(
                      fontSize: 10,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _BossCard(
            boss: kWeeklyRaidBoss,
            heroPower: rpg.totalPower,
            currentHp: rpg.weeklyBossHp,
            clearedCount: rpg.weeklyBossDefeats,
            isLocked: false,
            buttonLabel: 'raid (1 r-key)',
            onFight: () => _startBossBattle(context, rpg, kWeeklyRaidBoss),
          ),

          const SizedBox(height: 18),

          // ── Dungeon Stages ───────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'dungeon stages',
                style: PixelText.style(fontSize: 13.5),
              ),
              Text(
                '1 d-key per stage',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...kDungeonBosses.map((boss) {
            final isCleared = rpg.highestStage >= boss.stage;
            final isLocked = boss.stage > rpg.highestStage + 1;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BossCard(
                boss: boss,
                heroPower: rpg.totalPower,
                currentHp: boss.maxHp,
                clearedCount: isCleared ? 1 : 0,
                isLocked: isLocked,
                buttonLabel: isLocked
                    ? 'locked'
                    : (isCleared ? 'rematch' : 'fight'),
                onFight: isLocked
                    ? null
                    : () => _startBossBattle(context, rpg, boss),
              ),
            );
          }),

          const SizedBox(height: 18),

          // ── Clean Gear Bag ───────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'gear bag (${rpg.gear.length})',
                style: PixelText.style(fontSize: 13.5),
              ),
              Text(
                'tap item for details',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'auto-equip best',
                  backgroundColor: AppColors.sageDark,
                  fontSize: 10.5,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  enabled: rpg.gear.isNotEmpty,
                  onTap: rpg.gear.isNotEmpty
                      ? () => _handleAutoEquip(context, rpg)
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: extrasPreview.count > 0
                      ? 'salvage extras (+${extrasPreview.totalShards})'
                      : 'salvage extras',
                  backgroundColor: AppColors.study,
                  foregroundColor: AppColors.textPrimary,
                  fontSize: 10.5,
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  enabled: extrasPreview.count > 0,
                  onTap: extrasPreview.count > 0
                      ? () => _handleSalvageExtras(context, rpg)
                      : null,
                ),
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
              color: AppColors.cardBg,
              shadowOffset: 2,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'no gear yet — complete to-dos, habits, or bosses to loot',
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
                child: PixelBox(
                  onTap: () => _openGearDetail(context, item),
                  color: AppColors.cardBg,
                  borderColor: item.isEquipped
                      ? AppColors.sageDark
                      : const Color(0xFF5D4C5C),
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      PixelBox(
                        color: rColor.withAlpha(45),
                        borderColor: rColor,
                        shadowOffset: 2,
                        padding: const EdgeInsets.all(7),
                        child: PixelSprite(spriteId: item.templateId, size: 28),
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
                                    style: PixelText.style(fontSize: 12),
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
                                    color: rColor.withAlpha(40),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: rColor,
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    item.rarity.label,
                                    style: PixelText.style(
                                      fontSize: 9,
                                      color: rColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${item.slot.label} · ${item.summaryBonus}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      PixelButton(
                        label: item.isEquipped ? 'equipped' : 'equip',
                        backgroundColor: item.isEquipped
                            ? AppColors.sageDark
                            : AppColors.dustyRose.withAlpha(110),
                        foregroundColor: item.isEquipped
                            ? Colors.white
                            : AppColors.roseDark,
                        borderColor: item.isEquipped
                            ? AppColors.sageDark
                            : AppColors.roseDark,
                        fontSize: 10.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        onTap: () async {
                          await rpg.equipGear(item.id);
                          if (context.mounted) {
                            await syncAndEvaluateBadges(context);
                          }
                        },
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

class _PixelStatPill extends StatelessWidget {
  const _PixelStatPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return PixelBox(
      color: Colors.white.withAlpha(220),
      borderColor: AppColors.lavenderDark,
      shadowOffset: 2,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        children: [
          Text(
            value,
            style: PixelText.style(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: PixelText.style(
              fontSize: 9.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BossCard extends StatelessWidget {
  const _BossCard({
    required this.boss,
    required this.heroPower,
    required this.currentHp,
    required this.clearedCount,
    required this.isLocked,
    required this.buttonLabel,
    required this.onFight,
  });

  final BossDefinition boss;
  final int heroPower;
  final int currentHp;
  final int clearedCount;
  final bool isLocked;
  final String buttonLabel;
  final VoidCallback? onFight;

  @override
  Widget build(BuildContext context) {
    final ratio =
        boss.maxHp == 0 ? 0.0 : (currentHp / boss.maxHp).clamp(0.0, 1.0);
    final isReady = heroPower >= boss.recommendedPower;

    return PixelBox(
      color: isLocked ? AppColors.scaffoldBg : AppColors.cardBg,
      borderColor: isLocked
          ? AppColors.divider
          : (boss.isWeeklyRaid
              ? AppColors.lavenderDark
              : const Color(0xFF5D4C5C)),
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
                  child: PixelSprite(spriteId: boss.id, size: 34),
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
                        fontSize: 12.5,
                        color: isLocked
                            ? AppColors.textHint
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '+${boss.rewardExp} exp · +${boss.rewardShards} shards'
                      '${clearedCount > 0 ? (boss.isWeeklyRaid ? ' · $clearedCount defeats' : ' · cleared') : ''}',
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'power $heroPower vs rec ${boss.recommendedPower} · ${isReady ? 'ready' : 'risky'}',
                      style: PixelText.style(
                        fontSize: 9.5,
                        color: isReady
                            ? AppColors.sageDark
                            : const Color(0xFFD68910),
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
              height: 9,
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'hp $currentHp / ${boss.maxHp}',
                style: PixelText.style(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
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
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFF4A3649) : AppColors.divider,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: PixelText.style(
            fontSize: 10.5,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
