import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

/// Displays the arranged 3-flower Cozy Bouquet in Garden and optionally in Profile.
class CozyBouquetShelfCard extends StatelessWidget {
  const CozyBouquetShelfCard({
    super.key,
    this.compact = false,
    this.onTapArrange,
  });

  final bool compact;
  final VoidCallback? onTapArrange;

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final c = context.daeriColors;
    final bouquet = plant.bouquet;
    final unlockedCount = plant.unlockedSpeciesCount;

    if (compact && !bouquet.isComplete) {
      return const SizedBox.shrink();
    }

    return DaeriCard(
      onTap: onTapArrange ?? () => BouquetBuilderSheet.show(context),
      color: AppColors.dustyRose.withAlpha(c.isDark ? 35 : 55),
      padding: EdgeInsets.all(compact ? 12 : 16),
      child: Row(
        children: [
          _BouquetClusterPreview(
            flowers: bouquet.flowers,
            size: compact ? 42 : 52,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'cozy flower bouquet',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    if (bouquet.isComplete)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sage.withAlpha(c.isDark ? 60 : 120),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          bouquet.buff.shortLabel,
                          style: AppTextStyles.caption.copyWith(
                            color: c.sageText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  bouquet.isComplete
                      ? bouquet.flowers.map((f) => f.name).join(' · ')
                      : (unlockedCount > 0
                            ? 'arrange 3 harvested flowers for a cozy buff'
                            : 'harvest your first flower in herbarium to craft a bouquet'),
                  style: AppTextStyles.caption.copyWith(
                    color: c.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            CupertinoIcons.chevron_right,
            size: 16,
            color: c.roseText,
          ),
        ],
      ),
    );
  }
}

class _BouquetClusterPreview extends StatelessWidget {
  const _BouquetClusterPreview({
    required this.flowers,
    required this.size,
  });

  final List<FlowerSpecies> flowers;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    if (flowers.length < 3) {
      return Container(
        width: size + 16,
        height: size,
        decoration: BoxDecoration(
          color: c.cardBg.withAlpha(200),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: const Center(
          child: Text('💐', style: TextStyle(fontSize: 24)),
        ),
      );
    }

    final flowerSize = size * 0.72;
    return SizedBox(
      width: size + 22,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            bottom: 2,
            child: Transform.rotate(
              angle: -0.18,
              child: SvgPicture.asset(
                flowers[0].svgAsset,
                width: flowerSize,
                height: flowerSize,
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 2,
            child: Transform.rotate(
              angle: 0.18,
              child: SvgPicture.asset(
                flowers[2].svgAsset,
                width: flowerSize,
                height: flowerSize,
              ),
            ),
          ),
          Positioned(
            top: 0,
            child: SvgPicture.asset(
              flowers[1].svgAsset,
              width: flowerSize * 1.08,
              height: flowerSize * 1.08,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive bottom sheet to arrange 3 harvested flowers into a bouquet
/// and pick its passive buff (`+2% crit` or `+5% exp`).
class BouquetBuilderSheet extends StatefulWidget {
  const BouquetBuilderSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => const BouquetBuilderSheet(),
    );
  }

  @override
  State<BouquetBuilderSheet> createState() => _BouquetBuilderSheetState();
}

class _BouquetBuilderSheetState extends State<BouquetBuilderSheet> {
  final List<String> _picked = [];
  BouquetBuffType _buff = BouquetBuffType.crit;

  @override
  void initState() {
    super.initState();
    final plant = context.read<PlantProvider>();
    _picked.addAll(plant.bouquet.speciesIds);
    _buff = plant.bouquet.buff;
  }

  void _toggleFlower(String speciesId) {
    setState(() {
      if (_picked.length < 3) {
        _picked.add(speciesId);
      } else {
        _picked.removeAt(0);
        _picked.add(speciesId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final c = context.daeriColors;
    final unlocked = plant.unlockedSpecies;
    final canSave = _picked.length == 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'arrange flower bouquet',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (_picked.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => _picked.clear()),
                    child: const Text('clear'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'pick 3 harvested flowers (repeats allowed) to display in garden & profile',
              style: AppTextStyles.caption.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 14),

            // Live 3-slot bouquet preview
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final hasFlower = i < _picked.length;
                  final species =
                      hasFlower ? findFlowerSpecies(_picked[i]) : null;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: GestureDetector(
                      onTap: hasFlower
                          ? () => setState(() => _picked.removeAt(i))
                          : null,
                      child: Container(
                        width: 72,
                        height: 78,
                        decoration: BoxDecoration(
                          color: hasFlower
                              ? AppColors.dustyRose.withAlpha(
                                  c.isDark ? 45 : 70,
                                )
                              : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: hasFlower ? AppColors.roseDark : c.divider,
                          ),
                        ),
                        child: hasFlower && species != null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SvgPicture.asset(
                                    species.svgAsset,
                                    width: 40,
                                    height: 40,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    species.name.split(' ').first,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 10,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              )
                            : Center(
                                child: Text(
                                  'slot ${i + 1}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: c.textHint,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),

            // Cozy Buff Choice
            Text(
              'cozy passive buff',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            DaeriSegmentBar<BouquetBuffType>(
              options: const [
                DaeriSegmentOption(
                  value: BouquetBuffType.crit,
                  label: '+2% crit',
                ),
                DaeriSegmentOption(
                  value: BouquetBuffType.exp,
                  label: '+5% exp',
                ),
              ],
              selected: _buff,
              activeColor: AppColors.sage.withAlpha(150),
              onChanged: (v) => setState(() => _buff = v),
            ),
            const SizedBox(height: 16),

            // Harvested Flower Palette
            Text(
              'harvested flowers (${unlocked.length}/${kFlowerCatalog.length})',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (unlocked.isEmpty)
              DaeriEmptyState(
                emoji: '💐',
                title: 'no harvested flowers yet',
                subtitle: 'water your plant to 30 and harvest to unlock flowers',
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: unlocked.map((f) {
                  final countInBouquet =
                      _picked.where((id) => id == f.id).length;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _toggleFlower(f.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: countInBouquet > 0
                            ? AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95)
                            : c.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: countInBouquet > 0
                              ? AppColors.roseDark
                              : c.divider,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(f.svgAsset, width: 22, height: 22),
                          const SizedBox(width: 6),
                          Text(
                            countInBouquet > 0
                                ? '${f.name} (x$countInBouquet)'
                                : f.name,
                            style: AppTextStyles.caption.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: canSave
                    ? () async {
                        final ok = await plant.setBouquet(_picked, _buff);
                        if (!context.mounted) return;
                        if (ok) {
                          await syncAndEvaluateBadges(context, showToast: false);
                          if (!context.mounted) return;
                          DaeriToast.show(
                            context,
                            message:
                                'bouquet displayed! active buff: ${_buff.label}',
                          );
                          Navigator.of(context).pop();
                        }
                      }
                    : null,
                child: Text(
                  canSave
                      ? 'save bouquet (${_buff.shortLabel})'
                      : 'pick ${3 - _picked.length} more flower${3 - _picked.length == 1 ? '' : 's'}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
