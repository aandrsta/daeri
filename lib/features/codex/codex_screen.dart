import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

enum CodexTab {
  plants,
  gear,
  companions,
  items,
  bosses;

  static CodexTab fromQuery(String? raw) => switch (raw) {
        'plants' => CodexTab.plants,
        'gear' => CodexTab.gear,
        'companions' => CodexTab.companions,
        'items' => CodexTab.items,
        'bosses' => CodexTab.bosses,
        _ => CodexTab.plants,
      };
}

class CodexScreen extends StatefulWidget {
  const CodexScreen({super.key, this.initialTab = CodexTab.plants});

  final CodexTab initialTab;

  @override
  State<CodexScreen> createState() => _CodexScreenState();
}

class _CodexScreenState extends State<CodexScreen> {
  late CodexTab _tab;
  GearSlot? _gearSlotFilter;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final codex = context.watch<CodexProvider>();
    final plant = context.watch<PlantProvider>();
    final rpg = context.watch<RpgProvider>();
    final c = context.daeriColors;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'codex',
          style: PixelText.style(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 44),
        children: [
          // ── Header Discovery Progress Card ──────────────────────────────
          PixelBox(
            color: AppColors.lavender.withAlpha(c.isDark ? 45 : 80),
            borderColor: c.pixelBorder,
            shadowColor: c.isDark
                ? c.pixelShadow
                : AppColors.lavenderDark.withAlpha(110),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${codex.discoveredCount} / ${codex.totalCatalogCount} discovered (${codex.discoveryPercent}%)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PixelText.style(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DaeriChip(
                      label: '${plant.totalHarvests} harvests',
                      color: AppColors.dustyRose.withAlpha(c.isDark ? 55 : 90),
                      textColor: c.roseText,
                      labelStyle: PixelText.style(fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                PixelProgressBar(
                  value: codex.discoveryProgress,
                  fillColor: AppColors.lavenderDark,
                  height: 9,
                ),
                const SizedBox(height: 8),
                Text(
                  'passive rpg bonus: +${rpg.passiveAtkBonus} atk · +${rpg.passiveHpBonus} hp · +${rpg.passiveDefBonus} def',
                  style: PixelText.style(
                    fontSize: 9.5,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── 5 Sub-Tab Pills (plants | gear | companions | items | bosses) ─
          DaeriSegmentBar<CodexTab>(
            options: const [
              DaeriSegmentOption(value: CodexTab.plants, label: 'plants'),
              DaeriSegmentOption(value: CodexTab.gear, label: 'gear'),
              DaeriSegmentOption(
                value: CodexTab.companions,
                label: 'pets',
              ),
              DaeriSegmentOption(value: CodexTab.items, label: 'items'),
              DaeriSegmentOption(value: CodexTab.bosses, label: 'bosses'),
            ],
            selected: _tab,
            activeColor: AppColors.lavender.withAlpha(135),
            labelStyle: PixelText.style(fontSize: 9.5),
            onChanged: (v) => setState(() => _tab = v),
          ),

          const SizedBox(height: 14),

          switch (_tab) {
            CodexTab.plants => _PlantsCodexSection(
                codex: codex,
                plant: plant,
                onTapSpecies: (species) => _showPlantDetail(
                  context,
                  species: species,
                  harvests: plant.harvests
                      .where((h) => h.speciesId == species.id)
                      .toList(),
                  discovery: codex.discoveryFor(
                    CodexEntryType.plant,
                    species.id,
                  ),
                ),
              ),
            CodexTab.gear => _GearCodexSection(
                codex: codex,
                slotFilter: _gearSlotFilter,
                onFilterChanged: (s) => setState(() => _gearSlotFilter = s),
                onTapTemplate: (t, d) => _showGearTemplateDetail(
                  context,
                  template: t,
                  discovery: d,
                ),
              ),
            CodexTab.companions => _CompanionsCodexSection(
                codex: codex,
                onTapTemplate: (t, d) => _showGearTemplateDetail(
                  context,
                  template: t,
                  discovery: d,
                ),
              ),
            CodexTab.items => _ItemsCodexSection(codex: codex),
            CodexTab.bosses => _BossesCodexSection(codex: codex),
          },
        ],
      ),
    );
  }

  void _showPlantDetail(
    BuildContext context, {
    required FlowerSpecies species,
    required List<HarvestedPlant> harvests,
    required CodexDiscovery? discovery,
  }) {
    final unlocked = harvests.isNotEmpty || discovery != null;
    final (rarityBg, rarityFg) = _flowerRarityColors(species.rarity);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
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
              const DaeriSheetHandle(),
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
                          c.textHint.withAlpha(130),
                          BlendMode.srcIn,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              DaeriChip(
                label: species.rarity.label,
                color: rarityBg.withAlpha(c.isDark ? 65 : 140),
                textColor: rarityFg,
                labelStyle: PixelText.style(fontSize: 10),
              ),
              const SizedBox(height: 8),
              Text(
                unlocked ? species.name : '???',
                style: PixelText.style(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                unlocked ? species.description : obtainHintForPlant(species),
                style: PixelText.style(
                  fontSize: 10.5,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (unlocked) ...[
                Text(
                  'harvested ${harvests.isNotEmpty ? harvests.length : (discovery?.timesObtained ?? 1)} time${(harvests.isNotEmpty ? harvests.length : (discovery?.timesObtained ?? 1)) == 1 ? '' : 's'}',
                  style: PixelText.style(
                    fontSize: 11,
                    color: c.sageText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (harvests.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...harvests.take(3).map(
                    (h) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${DateFormat('MMM d, yyyy').format(h.harvestedAt).toLowerCase()} · ${h.watersUsed} waters · ${h.streakAtHarvest}d streak',
                        style: PixelText.style(
                          fontSize: 9.5,
                          color: c.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ] else
                Text(
                  'harvest blooming flowers to unlock this species in your codex',
                  style: PixelText.style(
                    fontSize: 10,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        );
      },
    );
  }

  void _showGearTemplateDetail(
    BuildContext context, {
    required GearTemplate template,
    required CodexDiscovery? discovery,
  }) {
    final unlocked = discovery != null;
    final bestRarity = discovery?.bestRarity != null
        ? GearRarity.fromString(discovery!.bestRarity!)
        : null;
    final rColor = bestRarity != null
        ? _gearRarityColor(bestRarity)
        : context.daeriColors.textHint;
    final recipe = findFusionRecipeForResult(template.templateId);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final c = ctx.daeriColors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DaeriSheetHandle(),
              const SizedBox(height: 16),
              PixelBox(
                color: unlocked ? rColor.withAlpha(45) : c.surfaceAlt,
                borderColor: unlocked ? rColor : c.divider,
                shadowOffset: 2,
                padding: const EdgeInsets.all(14),
                child: PixelSprite(
                  spriteId: template.templateId,
                  size: 52,
                  flashColor: unlocked ? null : c.textHint.withAlpha(140),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                unlocked ? template.name : '???',
                style: PixelText.style(fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  DaeriChip(
                    label: template.slot.label,
                    color: c.surfaceAlt,
                    textColor: c.textSecondary,
                    labelStyle: PixelText.style(fontSize: 10),
                  ),
                  if (template.allowedJobs.isNotEmpty)
                    DaeriChip(
                      label: template.allowedJobsLabel,
                      color: AppColors.dustyRose.withAlpha(c.isDark ? 45 : 75),
                      textColor: c.roseText,
                      labelStyle: PixelText.style(fontSize: 10),
                    ),
                  if (template.setId != null)
                    DaeriChip(
                      label: '${template.setId} set',
                      color: AppColors.starGold.withAlpha(c.isDark ? 45 : 90),
                      textColor: c.goldText,
                      labelStyle: PixelText.style(fontSize: 10),
                    ),
                  if (template.isFusionExclusive)
                    DaeriChip(
                      label: 'fusion exclusive',
                      color: AppColors.lavender.withAlpha(c.isDark ? 55 : 100),
                      textColor: c.lavenderText,
                      labelStyle: PixelText.style(fontSize: 10),
                    ),
                  if (unlocked && bestRarity != null)
                    DaeriChip(
                      label:
                          'best: ${bestRarity.label} · ★${discovery.bestRating}',
                      color: rColor.withAlpha(45),
                      textColor: rColor,
                      labelStyle: PixelText.style(fontSize: 10),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (unlocked) ...[
                if (template.lore.isNotEmpty) ...[
                  Text(
                    template.lore,
                    style: PixelText.style(
                      fontSize: 10.5,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  'base stats: +${template.baseAtk} atk · +${template.baseHp} hp · +${template.baseDef} def · +${template.baseCrit}% crit',
                  style: PixelText.style(
                    fontSize: 10,
                    color: c.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'obtained ${discovery.timesObtained} time${discovery.timesObtained == 1 ? '' : 's'}',
                  style: PixelText.style(
                    fontSize: 9.5,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ] else ...[
                Text(
                  obtainHintForGear(template),
                  style: PixelText.style(
                    fontSize: 10.5,
                    color: c.textSecondary,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (recipe != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'cost: ${recipe.prismCost} star prism + ${recipe.shardCost} shards in forge',
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PlantsCodexSection extends StatelessWidget {
  const _PlantsCodexSection({
    required this.codex,
    required this.plant,
    required this.onTapSpecies,
  });

  final CodexProvider codex;
  final PlantProvider plant;
  final ValueChanged<FlowerSpecies> onTapSpecies;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'herbarium · ${codex.discoveredPlantsCount}/${kFlowerCatalog.length} species',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PixelText.style(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'tap for lore',
              style: PixelText.style(
                fontSize: 9.5,
                color: c.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: context.adaptiveAspectRatio(0.78),
          ),
          itemCount: CodexProvider.plantsByRarity.length,
          itemBuilder: (ctx, i) {
            final species = CodexProvider.plantsByRarity[i];
            final harvestCount = plant.harvestCountFor(species.id);
            final discovery = codex.discoveryFor(
              CodexEntryType.plant,
              species.id,
            );
            final unlocked = harvestCount > 0 || discovery != null;
            final displayCount =
                harvestCount > 0 ? harvestCount : (discovery?.timesObtained ?? 0);
            final (rarityBg, rarityFg) = _flowerRarityColors(species.rarity);

            return GestureDetector(
              onTap: () => onTapSpecies(species),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: unlocked ? c.cardBg : c.surfaceAlt,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: unlocked ? rarityFg.withAlpha(110) : c.divider,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SvgPicture.asset(
                          species.svgAsset,
                          width: 58,
                          height: 58,
                          colorFilter: unlocked
                              ? null
                              : ColorFilter.mode(
                                  c.textHint.withAlpha(135),
                                  BlendMode.srcIn,
                                ),
                        ),
                        if (displayCount > 0)
                          Positioned(
                            right: -6,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: rarityBg,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '×$displayCount',
                                style: PixelText.style(
                                  fontSize: 9,
                                  color: rarityFg,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      unlocked ? species.name : '???',
                      style: PixelText.style(
                        fontSize: 9.5,
                        color: unlocked ? c.textPrimary : c.textHint,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      species.rarity.label,
                      style: PixelText.style(
                        fontSize: 8.5,
                        color: unlocked ? rarityFg : c.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _GearCodexSection extends StatelessWidget {
  const _GearCodexSection({
    required this.codex,
    required this.slotFilter,
    required this.onFilterChanged,
    required this.onTapTemplate,
  });

  final CodexProvider codex;
  final GearSlot? slotFilter;
  final ValueChanged<GearSlot?> onFilterChanged;
  final void Function(GearTemplate, CodexDiscovery?) onTapTemplate;

  @override
  Widget build(BuildContext context) {
    final all = codex.gearByRarity();
    final filtered = slotFilter == null
        ? all
        : all.where((t) => t.slot == slotFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'gear · ${codex.discoveredGearCount}/${all.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PixelText.style(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'includes fusion gear',
              style: PixelText.style(
                fontSize: 9.5,
                color: context.daeriColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              DaeriFilterChip(
                label: 'all',
                selected: slotFilter == null,
                labelStyle: PixelText.style(fontSize: 10.5),
                onTap: () => onFilterChanged(null),
              ),
              const SizedBox(width: 6),
              for (final slot in const [
                GearSlot.weapon,
                GearSlot.armor,
                GearSlot.charm,
              ]) ...[
                DaeriFilterChip(
                  label: slot.label,
                  selected: slotFilter == slot,
                  labelStyle: PixelText.style(fontSize: 10.5),
                  onTap: () => onFilterChanged(slot),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        _GearTemplateGrid(
          templates: filtered,
          entryType: CodexEntryType.gear,
          codex: codex,
          onTapTemplate: onTapTemplate,
        ),
      ],
    );
  }
}

class _CompanionsCodexSection extends StatelessWidget {
  const _CompanionsCodexSection({
    required this.codex,
    required this.onTapTemplate,
  });

  final CodexProvider codex;
  final void Function(GearTemplate, CodexDiscovery?) onTapTemplate;

  @override
  Widget build(BuildContext context) {
    final all = codex.gearByRarity(companions: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'companions · ${codex.discoveredCompanionsCount}/${all.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PixelText.style(fontSize: 12),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'normal + fusion',
              style: PixelText.style(
                fontSize: 9.5,
                color: context.daeriColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _GearTemplateGrid(
          templates: all,
          entryType: CodexEntryType.companion,
          codex: codex,
          onTapTemplate: onTapTemplate,
        ),
      ],
    );
  }
}

class _GearTemplateGrid extends StatelessWidget {
  const _GearTemplateGrid({
    required this.templates,
    required this.entryType,
    required this.codex,
    required this.onTapTemplate,
  });

  final List<GearTemplate> templates;
  final CodexEntryType entryType;
  final CodexProvider codex;
  final void Function(GearTemplate, CodexDiscovery?) onTapTemplate;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: context.adaptiveAspectRatio(0.78),
      ),
      itemCount: templates.length,
      itemBuilder: (ctx, i) {
        final t = templates[i];
        final discovery = codex.discoveryFor(entryType, t.templateId);
        final unlocked = discovery != null;
        final bestRarity = discovery?.bestRarity != null
            ? GearRarity.fromString(discovery!.bestRarity!)
            : null;
        final borderColor = unlocked && bestRarity != null
            ? _gearRarityColor(bestRarity)
            : c.divider;

        return PixelBox(
          onTap: () => onTapTemplate(t, discovery),
          color: unlocked ? c.cardBg : c.surfaceAlt,
          borderColor: borderColor,
          shadowOffset: 2,
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PixelSprite(
                spriteId: t.templateId,
                size: 36,
                flashColor: unlocked ? null : c.textHint.withAlpha(130),
              ),
              const SizedBox(height: 8),
              Text(
                unlocked ? t.name : '???',
                style: PixelText.style(
                  fontSize: 9.5,
                  color: unlocked ? c.textPrimary : c.textHint,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 3),
              Text(
                unlocked
                    ? '${bestRarity?.label ?? ''} ★${discovery.bestRating}'
                    : (t.isFusionExclusive ? 'fusion' : t.slot.label),
                style: PixelText.style(
                  fontSize: 8.5,
                  color: unlocked ? borderColor : c.textHint,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ItemsCodexSection extends StatelessWidget {
  const _ItemsCodexSection({required this.codex});

  final CodexProvider codex;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'items & materials · ${codex.discoveredItemsCount}/${kCodexItems.length}',
          style: PixelText.style(fontSize: 12),
        ),
        const SizedBox(height: 10),
        ...kCodexItems.map((item) {
          final discovery = codex.discoveryFor(CodexEntryType.item, item.id);
          final unlocked = discovery != null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PixelBox(
              color: unlocked ? c.cardBg : c.surfaceAlt,
              borderColor: unlocked ? c.pixelBorder : c.divider,
              shadowOffset: 2,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  PixelBox(
                    color: unlocked
                        ? AppColors.lavender.withAlpha(c.isDark ? 45 : 65)
                        : c.scaffoldBg,
                    borderColor: unlocked ? AppColors.lavenderDark : c.divider,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(7),
                    child: PixelSprite(
                      spriteId: item.spriteId,
                      size: 26,
                      flashColor: unlocked ? null : c.textHint.withAlpha(130),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                unlocked ? item.name : '???',
                                style: PixelText.style(
                                  fontSize: 11,
                                  color: unlocked ? c.textPrimary : c.textHint,
                                ),
                              ),
                            ),
                            if (unlocked)
                              Text(
                                '×${discovery.timesObtained}',
                                style: PixelText.style(
                                  fontSize: 10,
                                  color: c.lavenderText,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          unlocked ? item.description : item.obtainHint,
                          style: PixelText.style(
                            fontSize: 9.5,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _BossesCodexSection extends StatelessWidget {
  const _BossesCodexSection({required this.codex});

  final CodexProvider codex;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'boss bestiary · ${codex.discoveredBossesCount}/${kCodexBosses.length}',
          style: PixelText.style(fontSize: 12),
        ),
        const SizedBox(height: 10),
        ...kCodexBosses.map((boss) {
          final discovery = codex.discoveryFor(CodexEntryType.boss, boss.id);
          final unlocked = discovery != null;
          final isTower = boss.id.startsWith('tower_');
          final accent = isTower ? AppColors.roseDark : AppColors.lavenderDark;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: PixelBox(
              color: unlocked ? c.cardBg : c.surfaceAlt,
              borderColor: unlocked ? accent : c.divider,
              shadowOffset: 2,
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelBox(
                    color: unlocked
                        ? accent.withAlpha(c.isDark ? 45 : 65)
                        : c.scaffoldBg,
                    borderColor: unlocked ? accent : c.divider,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(7),
                    child: PixelSprite(
                      spriteId: boss.spriteId,
                      size: 32,
                      flashColor: unlocked ? null : c.textHint.withAlpha(130),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                unlocked ? boss.name : '???',
                                style: PixelText.style(
                                  fontSize: 11,
                                  color: unlocked ? c.textPrimary : c.textHint,
                                ),
                              ),
                            ),
                            if (unlocked)
                              Text(
                                'defeated ×${discovery.timesObtained}',
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: isTower ? c.roseText : c.lavenderText,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          boss.modeLabel,
                          style: PixelText.style(
                            fontSize: 9,
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          unlocked ? boss.description : 'defeat this boss to unlock lore',
                          style: PixelText.style(
                            fontSize: 9.5,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'drops: ${boss.dropsSummary}',
                          style: PixelText.style(
                            fontSize: 9,
                            color: c.textHint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

(Color, Color) _flowerRarityColors(FlowerRarity rarity) => switch (rarity) {
      FlowerRarity.common => (AppColors.sage, AppColors.sageDark),
      FlowerRarity.rare => (AppColors.sky, AppColors.skyDark),
      FlowerRarity.epic => (AppColors.lavender, AppColors.lavenderDark),
      FlowerRarity.secret => (AppColors.dustyRose, AppColors.roseDark),
    };

Color _gearRarityColor(GearRarity rarity) => switch (rarity) {
      GearRarity.common => AppColors.sageDark,
      GearRarity.uncommon => AppColors.skyDark,
      GearRarity.rare => AppColors.lavenderDark,
      GearRarity.epic => AppColors.roseDark,
      GearRarity.legendary => AppColors.amberDark,
    };
