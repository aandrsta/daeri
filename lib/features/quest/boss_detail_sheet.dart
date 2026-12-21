import 'package:material_ui/material_ui.dart';

import '../../core/providers/rpg_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

enum BossEncounterKind { weeklyRaid, starlightTower, dungeonStage }

class _LootPreviewEntry {
  const _LootPreviewEntry({
    required this.spriteId,
    required this.label,
    required this.detail,
    required this.accent,
  });

  final String spriteId;
  final String label;
  final String detail;
  final Color accent;
}

/// 16-bit Pixel Bottom Sheet displaying complete boss metadata, combat stats,
/// mode progress, and unique drop table (triggered via long-press on Weekly
/// Raid, Starlight Tower, and Dungeon Stage cards in QuestScreen).
class BossDetailSheet extends StatelessWidget {
  const BossDetailSheet({
    super.key,
    required this.boss,
    required this.kind,
    required this.heroPower,
    required this.currentHp,
    required this.isLocked,
    required this.buttonLabel,
    this.onFight,
    this.isClearedThisWeek = false,
    this.weeklyDungeonAttemptsRemaining = RpgProvider.maxWeeklyDungeonAttempts,
    this.weeklyRaidAttempts = 0,
    this.weeklyRaidClears = 0,
    this.weeklyRaidAttemptsRemaining = RpgProvider.maxWeeklyRaidAttempts,
    this.towerBestFloor = 0,
    this.towerAttemptsRemaining = 0,
    this.towerWeeklyAttemptsRemaining = RpgProvider.maxWeeklyTowerAttempts,
  });

  final BossDefinition boss;
  final BossEncounterKind kind;
  final int heroPower;
  final int currentHp;
  final bool isLocked;
  final String buttonLabel;
  final VoidCallback? onFight;
  final bool isClearedThisWeek;
  final int weeklyDungeonAttemptsRemaining;
  final int weeklyRaidAttempts;
  final int weeklyRaidClears;
  final int weeklyRaidAttemptsRemaining;
  final int towerBestFloor;
  final int towerAttemptsRemaining;
  final int towerWeeklyAttemptsRemaining;

  static Future<void> show(
    BuildContext context, {
    required BossDefinition boss,
    required BossEncounterKind kind,
    required int heroPower,
    required int currentHp,
    required bool isLocked,
    required String buttonLabel,
    VoidCallback? onFight,
    bool isClearedThisWeek = false,
    int weeklyDungeonAttemptsRemaining = RpgProvider.maxWeeklyDungeonAttempts,
    int weeklyRaidAttempts = 0,
    int weeklyRaidClears = 0,
    int weeklyRaidAttemptsRemaining = RpgProvider.maxWeeklyRaidAttempts,
    int towerBestFloor = 0,
    int towerAttemptsRemaining = 0,
    int towerWeeklyAttemptsRemaining = RpgProvider.maxWeeklyTowerAttempts,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BossDetailSheet(
        boss: boss,
        kind: kind,
        heroPower: heroPower,
        currentHp: currentHp,
        isLocked: isLocked,
        buttonLabel: buttonLabel,
        onFight: onFight,
        isClearedThisWeek: isClearedThisWeek,
        weeklyDungeonAttemptsRemaining: weeklyDungeonAttemptsRemaining,
        weeklyRaidAttempts: weeklyRaidAttempts,
        weeklyRaidClears: weeklyRaidClears,
        weeklyRaidAttemptsRemaining: weeklyRaidAttemptsRemaining,
        towerBestFloor: towerBestFloor,
        towerAttemptsRemaining: towerAttemptsRemaining,
        towerWeeklyAttemptsRemaining: towerWeeklyAttemptsRemaining,
      ),
    );
  }

  String get _kindBadge => switch (kind) {
        BossEncounterKind.weeklyRaid => 'weekly raid',
        BossEncounterKind.starlightTower => 'starlight tower · floor ${boss.stage}',
        BossEncounterKind.dungeonStage => 'dungeon stage ${boss.stage}',
      };

  String get _entryCostLabel => switch (kind) {
        BossEncounterKind.weeklyRaid =>
          'cost: 1 raid key · $weeklyRaidAttemptsRemaining/${RpgProvider.maxWeeklyRaidAttempts} weekly tries left',
        BossEncounterKind.starlightTower =>
          'free · $towerAttemptsRemaining/${RpgProvider.maxDailyTowerAttempts} today · $towerWeeklyAttemptsRemaining/${RpgProvider.maxWeeklyTowerAttempts} this week',
        BossEncounterKind.dungeonStage =>
          'cost: 1 dungeon key · $weeklyDungeonAttemptsRemaining/${RpgProvider.maxWeeklyDungeonAttempts} weekly runs left',
      };

  String get _entryCostSprite => switch (kind) {
        BossEncounterKind.weeklyRaid => 'raid_key',
        BossEncounterKind.starlightTower => 'star_prism',
        BossEncounterKind.dungeonStage => 'dungeon_key',
      };

  String _crateSpriteForSlot(GearSlot slot) => switch (slot) {
        GearSlot.weapon => 'weapon_crate',
        GearSlot.armor => 'armor_crate',
        GearSlot.charm => 'charm_crate',
        GearSlot.companion => 'companion_crate',
      };

  List<_LootPreviewEntry> _buildLootEntries() {
    final entries = <_LootPreviewEntry>[
      _LootPreviewEntry(
        spriteId: 'star_shard',
        label: '+${boss.rewardShards} star shards',
        detail: 'guaranteed on victory',
        accent: AppColors.amberDark,
      ),
      _LootPreviewEntry(
        spriteId: 'exp_potion',
        label: '+${boss.rewardExp} hero exp',
        detail: 'guaranteed on victory',
        accent: AppColors.lavenderDark,
      ),
    ];

    if (kind == BossEncounterKind.weeklyRaid) {
      entries.addAll(const [
        _LootPreviewEntry(
          spriteId: 'royal_chest',
          label: 'rare+ gear (all slots)',
          detail: 'guaranteed on raid defeat',
          accent: AppColors.roseDark,
        ),
        _LootPreviewEntry(
          spriteId: 'star_prism',
          label: 'star prism',
          detail: '35% chance on defeat',
          accent: AppColors.lavenderDark,
        ),
        _LootPreviewEntry(
          spriteId: 'job_scroll',
          label: 'job awakening scroll',
          detail: '20% chance on defeat',
          accent: AppColors.amberDark,
        ),
        _LootPreviewEntry(
          spriteId: 'fertilizer',
          label: 'garden fertilizer',
          detail: 'guaranteed on defeat',
          accent: AppColors.sageDark,
        ),
      ]);
      return entries;
    }

    if (kind == BossEncounterKind.starlightTower) {
      final isTowerBoss = boss.isTowerBoss || boss.stage % 10 == 0;
      final isMilestone = boss.stage % 5 == 0;
      entries.addAll([
        _LootPreviewEntry(
          spriteId: isTowerBoss ? 'royal_chest' : 'mystery_box',
          label: isTowerBoss
              ? 'epic+ boss gear (guaranteed)'
              : (isMilestone ? 'rare+ milestone gear' : 'tower gear drop'),
          detail: isTowerBoss
              ? 'guaranteed min. epic gear on f${boss.stage} boss clear'
              : (isMilestone
                    ? 'guaranteed on floor ${boss.stage} clear'
                    : 'milestone gear every 5 floors · epic+ boss every 10'),
          accent: AppColors.roseDark,
        ),
        const _LootPreviewEntry(
          spriteId: 'star_prism',
          label: 'star prism',
          detail: 'milestone reward every 5 floors',
          accent: AppColors.lavenderDark,
        ),
        const _LootPreviewEntry(
          spriteId: 'job_scroll',
          label: 'job awakening scroll',
          detail: 'guaranteed on every 10th-floor tower boss',
          accent: AppColors.amberDark,
        ),
      ]);
      return entries;
    }

    // Dungeon Stages — unique drop pools per monster
    if (boss.dropSlots.length == 1) {
      final slot = boss.dropSlots.first;
      final rarityNote = boss.dropMinRarity != null
          ? ' (${boss.dropMinRarity!.label}+)'
          : '';
      entries.add(
        _LootPreviewEntry(
          spriteId: _crateSpriteForSlot(slot),
          label: 'unique ${slot.label} gear$rarityNote',
          detail: '45% first weekly clear · 25% rematch',
          accent: AppColors.roseDark,
        ),
      );
    } else if (boss.dropSlots.isNotEmpty) {
      final slotNames = boss.dropSlots.map((s) => s.label).join(' / ');
      final rarityNote = boss.dropMinRarity != null
          ? ' (${boss.dropMinRarity!.label}+)'
          : '';
      entries.add(
        _LootPreviewEntry(
          spriteId: 'royal_chest',
          label: '$slotNames gear$rarityNote',
          detail: '45% first weekly clear · 25% rematch',
          accent: AppColors.roseDark,
        ),
      );
    }

    if (boss.dungeonKeyDropChance > 0) {
      entries.add(
        _LootPreviewEntry(
          spriteId: 'dungeon_key',
          label: 'bonus dungeon key',
          detail: '${(boss.dungeonKeyDropChance * 100).round()}% chance on victory',
          accent: AppColors.skyDark,
        ),
      );
    }
    if (boss.raidKeyDropChance > 0) {
      entries.add(
        _LootPreviewEntry(
          spriteId: 'raid_key',
          label: 'bonus raid key',
          detail: '${(boss.raidKeyDropChance * 100).round()}% chance on victory',
          accent: AppColors.lavenderDark,
        ),
      );
    }

    final prismPercent = switch (boss.stage) {
      >= 5 => 24,
      3 => 16,
      _ => 10,
    };
    entries.add(
      _LootPreviewEntry(
        spriteId: 'star_prism',
        label: 'star prism',
        detail: '$prismPercent% chance (2x during eclipse trial)',
        accent: AppColors.lavenderDark,
      ),
    );

    final specialty = boss.stage == 4
        ? const _LootPreviewEntry(
            spriteId: 'flower_treat',
            label: 'flower treat',
            detail: '20% specialty bonus drop',
            accent: AppColors.roseDark,
          )
        : const _LootPreviewEntry(
            spriteId: 'fertilizer',
            label: 'garden fertilizer',
            detail: '20% specialty bonus drop',
            accent: AppColors.sageDark,
          );
    entries.add(specialty);

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final isReady = heroPower >= boss.recommendedPower;
    final powerDiff = boss.recommendedPower - heroPower;
    final hpRatio =
        boss.maxHp == 0 ? 0.0 : (currentHp / boss.maxHp).clamp(0.0, 1.0);
    final accentColor = kind == BossEncounterKind.weeklyRaid
        ? AppColors.lavenderDark
        : (kind == BossEncounterKind.starlightTower
            ? AppColors.amberDark
            : AppColors.roseDark);
    final lootEntries = _buildLootEntries();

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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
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
                const SizedBox(height: 12),

                // ── Top Badge Row ────────────────────────────────────────
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: accentColor.withAlpha(c.isDark ? 65 : 40),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: accentColor),
                      ),
                      child: Text(
                        _kindBadge,
                        style: PixelText.style(
                          fontSize: 9.5,
                          color: c.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (isReady ? AppColors.sage : AppColors.study)
                            .withAlpha(c.isDark ? 65 : 145),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isReady ? 'power ready' : 'need +$powerDiff pwr',
                        style: PixelText.style(
                          fontSize: 9,
                          color: isReady ? c.sageText : c.goldText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Boss Pixel Showcase Card ─────────────────────────────
                PixelBox(
                  color: accentColor.withAlpha(c.isDark ? 40 : 35),
                  borderColor: accentColor,
                  shadowOffset: 3,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          PixelBox(
                            color: c.cardBg,
                            borderColor: accentColor,
                            shadowOffset: 2,
                            padding: const EdgeInsets.all(8),
                            child: PixelSprite(spriteId: boss.id, size: 58),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  boss.name,
                                  style: PixelText.style(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    PixelSprite(
                                      spriteId: _entryCostSprite,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        _entryCostLabel,
                                        style: PixelText.style(
                                          fontSize: 9,
                                          color: c.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (kind == BossEncounterKind.dungeonStage) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    isLocked
                                        ? 'locked · clear stage ${boss.stage - 1} first'
                                        : (isClearedThisWeek
                                            ? 'cleared this week · rematch open'
                                            : 'weekly first clear bonus active'),
                                    style: PixelText.style(
                                      fontSize: 8.5,
                                      color: isLocked
                                          ? c.textHint
                                          : (isClearedThisWeek
                                              ? c.sageText
                                              : c.lavenderText),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ] else if (kind ==
                                    BossEncounterKind.starlightTower) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'best floor: f.$towerBestFloor · resets monthly',
                                    style: PixelText.style(
                                      fontSize: 8.5,
                                      color: c.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (kind == BossEncounterKind.weeklyRaid) ...[
                        const SizedBox(height: 10),
                        PixelProgressBar(
                          value: hpRatio,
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
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'hp $currentHp / ${boss.maxHp}',
                              style: PixelText.style(
                                fontSize: 9,
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _BossStatChip(
                              label: 'hp',
                              value: '${boss.maxHp}',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _BossStatChip(
                              label: 'atk',
                              value: '${boss.atk}',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _BossStatChip(
                              label: 'def',
                              value: '${boss.def}',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _BossStatChip(
                              label: 'rec',
                              value: '${boss.recommendedPower}',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── Unique Drops & Loot Table ────────────────────────────
                Text(
                  'possible drops & rewards',
                  style: PixelText.style(
                    fontSize: 11,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                PixelBox(
                  color: c.cardBg,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: lootEntries.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final item = entry.value;
                      return Column(
                        children: [
                          if (idx > 0) ...[
                            const SizedBox(height: 8),
                            Divider(color: c.divider, height: 1),
                            const SizedBox(height: 8),
                          ],
                          Row(
                            children: [
                              PixelBox(
                                color: item.accent.withAlpha(c.isDark ? 45 : 35),
                                borderColor: item.accent,
                                shadowOffset: 1,
                                padding: const EdgeInsets.all(5),
                                child: PixelSprite(
                                  spriteId: item.spriteId,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label,
                                      style: PixelText.style(
                                        fontSize: 10.5,
                                        color: c.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.detail,
                                      style: PixelText.style(
                                        fontSize: 8.5,
                                        color: c.textSecondary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Footer Buttons ───────────────────────────────────────
                Row(
                  children: [
                    if (onFight != null && !isLocked) ...[
                      Expanded(
                        child: PixelButton(
                          label: buttonLabel,
                          backgroundColor: accentColor,
                          onTap: () {
                            Navigator.of(context).pop();
                            onFight!();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: PixelButton(
                        label: 'close',
                        backgroundColor: c.surfaceAlt,
                        foregroundColor: c.textPrimary,
                        borderColor: c.pixelBorder,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BossStatChip extends StatelessWidget {
  const _BossStatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: c.isDark ? c.cardBg.withAlpha(220) : Colors.white.withAlpha(225),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.divider, width: 1.3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PixelText.style(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: c.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: PixelText.style(
              fontSize: 8.5,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
