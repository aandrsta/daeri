import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Modal bottom sheet showing a transparent, source-by-source breakdown of
/// hero stats (`base`, `job & awakening`, `equipped gear`, `set bonuses`, and
/// `passive & cozy buffs`) matching [RpgProvider.statBreakdown] 1:1.
class HeroStatsBreakdownSheet extends StatelessWidget {
  const HeroStatsBreakdownSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HeroStatsBreakdownSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final bd = rpg.statBreakdown;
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.82,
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
                Row(
                  children: [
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
                    Text(
                      '${bd.totalPower} pwr',
                      style: PixelText.style(
                        fontSize: 12,
                        color: c.lavenderText,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Total Summary Banner ─────────────────────────────────
                PixelBox(
                  color: AppColors.lavender.withAlpha(c.isDark ? 45 : 80),
                  borderColor: AppColors.lavenderDark,
                  shadowOffset: 2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _TotalStatCol(
                              label: 'atk',
                              value: '${bd.totalAtk}',
                            ),
                          ),
                          Expanded(
                            child: _TotalStatCol(
                              label: 'hp',
                              value: '${bd.totalHp}',
                            ),
                          ),
                          Expanded(
                            child: _TotalStatCol(
                              label: 'def',
                              value: '${bd.totalDef}',
                            ),
                          ),
                          Expanded(
                            child: _TotalStatCol(
                              label: 'crit',
                              value: '${bd.totalCrit}%',
                            ),
                          ),
                        ],
                      ),
                      if (bd.isCritCapped) ...[
                        const SizedBox(height: 5),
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
                      _ContributionTile(row: bd.baseRow),
                      if (bd.jobRow != null) ...[
                        const SizedBox(height: 8),
                        Divider(color: c.divider, height: 1),
                        const SizedBox(height: 8),
                        _ContributionTile(row: bd.jobRow!, isBonus: true),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // ── Equipped Gear ────────────────────────────────────────
                const _SectionHeading('equipped gear'),
                const SizedBox(height: 6),
                if (bd.gearRows.isEmpty)
                  _EmptyBreakdownBox(message: 'no gear equipped yet')
                else
                  PixelBox(
                    color: c.cardBg,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      children: bd.gearRows.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final row = entry.value;
                        return Column(
                          children: [
                            if (idx > 0) ...[
                              const SizedBox(height: 8),
                              Divider(color: c.divider, height: 1),
                              const SizedBox(height: 8),
                            ],
                            _ContributionTile(row: row, isBonus: true),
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
                  _EmptyBreakdownBox(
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
                            _ContributionTile(row: row, isBonus: true),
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
                  _EmptyBreakdownBox(
                    message: 'unlock flowers, badges, bouquets, or bond lv.8+',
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
                            _ContributionTile(row: row, isBonus: true),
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

class _TotalStatCol extends StatelessWidget {
  const _TotalStatCol({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: PixelText.style(fontSize: 12.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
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

class _EmptyBreakdownBox extends StatelessWidget {
  const _EmptyBreakdownBox({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return PixelBox(
      color: c.surfaceAlt,
      borderColor: c.divider,
      shadowOffset: 1,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          message,
          style: PixelText.style(
            fontSize: 9.5,
            color: c.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ContributionTile extends StatelessWidget {
  const _ContributionTile({required this.row, this.isBonus = false});

  final StatContributionRow row;
  final bool isBonus;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final prefix = isBonus ? '+' : '';
    final chips = <String>[
      if (row.atk != 0) '$prefix${row.atk} atk',
      if (row.hp != 0) '$prefix${row.hp} hp',
      if (row.def != 0) '$prefix${row.def} def',
      if (row.crit != 0) '$prefix${row.crit}% crit',
      if (row.note != null && row.note!.isNotEmpty) row.note!,
    ];

    return Column(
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
            spacing: 6,
            runSpacing: 4,
            children: chips.map((chip) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: c.divider),
                ),
                child: Text(
                  chip,
                  style: PixelText.style(
                    fontSize: 9,
                    color: isBonus ? c.sageText : c.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
