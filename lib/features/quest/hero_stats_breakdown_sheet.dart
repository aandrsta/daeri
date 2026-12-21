import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// 16-bit RPG Character Sheet modal showing a visual, pixel-sprite-backed
/// breakdown of hero stats (`base & job`, each `equipped gear` slot, `set
/// bonuses`, and `passive & cozy buffs`) matching [RpgProvider.statBreakdown].
class HeroStatsBreakdownSheet extends StatelessWidget {
  const HeroStatsBreakdownSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HeroStatsBreakdownSheet(),
    );
  }

  static Color _rarityColor(GearRarity? rarity, DaeriColorScheme c) =>
      switch (rarity) {
        GearRarity.common => AppColors.sageDark,
        GearRarity.uncommon => AppColors.skyDark,
        GearRarity.rare => AppColors.lavenderDark,
        GearRarity.epic => AppColors.roseDark,
        GearRarity.legendary => AppColors.amberDark,
        null => c.pixelBorder,
      };

  static String _emptySlotSprite(GearSlot slot) => switch (slot) {
        GearSlot.weapon => 'weapon_crate',
        GearSlot.armor => 'armor_crate',
        GearSlot.charm => 'charm_crate',
        GearSlot.companion => 'companion_crate',
      };

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final bd = rpg.statBreakdown;
    final c = context.daeriColors;
    final gearBySlot = <GearSlot, StatContributionRow>{
      for (final row in bd.gearRows)
        if (row.slot != null) row.slot!: row,
    };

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

                // ── Sheet Title ──────────────────────────────────────────
                Row(
                  children: [
                    const PixelSprite(spriteId: 'hero', size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'hero status breakdown',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PixelText.style(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lavender.withAlpha(c.isDark ? 65 : 110),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.lavenderDark),
                      ),
                      child: Text(
                        '${bd.totalPower} pwr',
                        style: PixelText.style(
                          fontSize: 10.5,
                          color: c.lavenderText,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Pixel Hero Showcase Card ─────────────────────────────
                PixelBox(
                  color: AppColors.lavender.withAlpha(c.isDark ? 45 : 85),
                  borderColor: AppColors.lavenderDark,
                  shadowColor: c.isDark
                      ? c.pixelShadow
                      : AppColors.lavenderDark.withAlpha(100),
                  shadowOffset: 3,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          PixelBox(
                            color: c.cardBg,
                            borderColor: AppColors.lavenderDark,
                            shadowOffset: 2,
                            padding: const EdgeInsets.all(7),
                            child: DynamicHeroPixelSprite(
                              equippedBySlot: rpg.equippedBySlot,
                              heroJob: rpg.heroJob,
                              jobTier: rpg.jobTier,
                              hasMaxBondAura: rpg.hasMaxBondAura,
                              size: 54,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'lv. ${rpg.level}',
                                      style: PixelText.style(
                                        fontSize: 13,
                                        color: c.lavenderText,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.cardBg.withAlpha(220),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                            color: AppColors.lavenderDark
                                                .withAlpha(150),
                                          ),
                                        ),
                                        child: Text(
                                          rpg.activeJobTierBadge,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: PixelText.style(
                                            fontSize: 9,
                                            color: c.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                PixelProgressBar(
                                  value: rpg.expProgress,
                                  fillColor: AppColors.lavenderDark,
                                  height: 7,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'exp ${rpg.exp} / ${rpg.expToNextLevel}',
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
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _HeroStatBox(
                              label: 'atk',
                              value: '${bd.totalAtk}',
                              accent: AppColors.roseDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _HeroStatBox(
                              label: 'hp',
                              value: '${bd.totalHp}',
                              accent: AppColors.sageDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _HeroStatBox(
                              label: 'def',
                              value: '${bd.totalDef}',
                              accent: AppColors.skyDark,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _HeroStatBox(
                              label: 'crit',
                              value: '${bd.totalCrit}%',
                              accent: AppColors.amberDark,
                            ),
                          ),
                        ],
                      ),
                      if (bd.isCritCapped) ...[
                        const SizedBox(height: 6),
                        Text(
                          'crit capped at 85% (raw ${bd.rawCritBeforeCap}%)',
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

                const SizedBox(height: 14),

                // ── Base & Job ───────────────────────────────────────────
                const _SectionHeading('base & job'),
                const SizedBox(height: 6),
                PixelBox(
                  color: c.cardBg,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: [
                      _PixelContributionTile(
                        row: bd.baseRow,
                        accentColor: AppColors.lavenderDark,
                      ),
                      if (bd.jobRow != null) ...[
                        const SizedBox(height: 8),
                        Divider(color: c.divider, height: 1),
                        const SizedBox(height: 8),
                        _PixelContributionTile(
                          row: bd.jobRow!,
                          accentColor: AppColors.roseDark,
                          isBonus: true,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── Equipped Gear (4 Pixel Slots) ────────────────────────
                _SectionHeading(
                  'equipped gear (${bd.gearRows.length}/${GearSlot.values.length})',
                ),
                const SizedBox(height: 6),
                PixelBox(
                  color: c.cardBg,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    children: GearSlot.values.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final slot = entry.value;
                      final row = gearBySlot[slot];
                      return Column(
                        children: [
                          if (idx > 0) ...[
                            const SizedBox(height: 8),
                            Divider(color: c.divider, height: 1),
                            const SizedBox(height: 8),
                          ],
                          if (row != null)
                            _PixelContributionTile(
                              row: row,
                              accentColor: _rarityColor(row.rarity, c),
                              isBonus: true,
                            )
                          else
                            _EmptyGearSlotRow(
                              slotLabel: slot.label,
                              spriteId: _emptySlotSprite(slot),
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Set Bonuses ──────────────────────────────────────────
                const _SectionHeading('set bonuses'),
                const SizedBox(height: 6),
                if (bd.setBonusRows.isEmpty)
                  const _EmptyBreakdownBox(
                    spriteId: 'star_prism',
                    message: 'equip 2+ pieces from the same set to activate',
                  )
                else
                  PixelBox(
                    color: c.cardBg,
                    borderColor: AppColors.starGoldDark,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      children: bd.setBonusRows.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final row = entry.value;
                        return Column(
                          children: [
                            if (idx > 0) ...[
                              const SizedBox(height: 8),
                              Divider(color: c.divider, height: 1),
                              const SizedBox(height: 8),
                            ],
                            _PixelContributionTile(
                              row: row,
                              accentColor: AppColors.starGoldDark,
                              isBonus: true,
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 14),

                // ── Passive & Cozy Buffs ─────────────────────────────────
                const _SectionHeading('passive & cozy buffs'),
                const SizedBox(height: 6),
                if (bd.passiveRows.isEmpty)
                  const _EmptyBreakdownBox(
                    spriteId: 'fertilizer',
                    message: 'unlock flowers, badges, gear perks, or bond lv.8+',
                  )
                else
                  PixelBox(
                    color: c.cardBg,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      children: bd.passiveRows.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final row = entry.value;
                        return Column(
                          children: [
                            if (idx > 0) ...[
                              const SizedBox(height: 8),
                              Divider(color: c.divider, height: 1),
                              const SizedBox(height: 8),
                            ],
                            _PixelContributionTile(
                              row: row,
                              accentColor: AppColors.sageDark,
                              isBonus: true,
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    label: 'close',
                    backgroundColor: AppColors.lavenderDark,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: PixelText.style(
        fontSize: 11,
        color: context.daeriColors.textSecondary,
      ),
    );
  }
}

class _HeroStatBox extends StatelessWidget {
  const _HeroStatBox({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: c.isDark ? c.cardBg.withAlpha(220) : Colors.white.withAlpha(225),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withAlpha(c.isDark ? 150 : 120), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PixelText.style(
              fontSize: 12,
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

class _EmptyBreakdownBox extends StatelessWidget {
  const _EmptyBreakdownBox({
    required this.spriteId,
    required this.message,
  });

  final String spriteId;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return PixelBox(
      color: c.surfaceAlt,
      borderColor: c.divider,
      shadowOffset: 1,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Row(
        children: [
          Opacity(
            opacity: 0.55,
            child: PixelSprite(spriteId: spriteId, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: PixelText.style(
                fontSize: 9.5,
                color: c.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyGearSlotRow extends StatelessWidget {
  const _EmptyGearSlotRow({
    required this.slotLabel,
    required this.spriteId,
  });

  final String slotLabel;
  final String spriteId;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Row(
      children: [
        Opacity(
          opacity: 0.45,
          child: PixelBox(
            color: c.surfaceAlt,
            borderColor: c.divider,
            shadowOffset: 1,
            padding: const EdgeInsets.all(5),
            child: PixelSprite(spriteId: spriteId, size: 24),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '$slotLabel · empty',
            style: PixelText.style(
              fontSize: 10,
              color: c.textHint,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _PixelContributionTile extends StatelessWidget {
  const _PixelContributionTile({
    required this.row,
    required this.accentColor,
    this.isBonus = false,
  });

  final StatContributionRow row;
  final Color accentColor;
  final bool isBonus;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final prefix = isBonus ? '+' : '';
    final chips = <(String, Color)>[
      if (row.atk != 0) ('$prefix${row.atk} atk', c.roseText),
      if (row.hp != 0) ('$prefix${row.hp} hp', c.sageText),
      if (row.def != 0) ('$prefix${row.def} def', AppColors.skyDark),
      if (row.crit != 0) ('$prefix${row.crit}% crit', c.goldText),
      if (row.note != null && row.note!.isNotEmpty)
        (row.note!, c.lavenderText),
    ];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (row.spriteId != null) ...[
          PixelBox(
            color: accentColor.withAlpha(c.isDark ? 45 : 35),
            borderColor: accentColor,
            shadowOffset: 2,
            padding: const EdgeInsets.all(5),
            child: PixelSprite(spriteId: row.spriteId!, size: 24),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.label,
                style: PixelText.style(fontSize: 10.5, color: c.textPrimary),
              ),
              if (row.subtitle != null && row.subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  row.subtitle!,
                  style: PixelText.style(
                    fontSize: 8.5,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (chips.isNotEmpty) ...[
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: chips.map((chip) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: c.divider),
                      ),
                      child: Text(
                        chip.$1,
                        style: PixelText.style(
                          fontSize: 9,
                          color: isBonus ? chip.$2 : c.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
