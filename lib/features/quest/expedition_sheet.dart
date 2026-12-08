import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

/// Dispatch sheet for sending unequipped companions on offline AFK expeditions
/// (4h sakura woods, 6h honey meadow, 8h starlight peak).
class ExpeditionDispatchSheet extends StatefulWidget {
  const ExpeditionDispatchSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExpeditionDispatchSheet(),
    );
  }

  @override
  State<ExpeditionDispatchSheet> createState() =>
      _ExpeditionDispatchSheetState();
}

class _ExpeditionDispatchSheetState extends State<ExpeditionDispatchSheet> {
  String? _selectedCompanionId;
  String _selectedRouteId = kExpeditionRoutes.first.id;

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final c = context.daeriColors;
    final companions = rpg.availableExpeditionCompanions;
    if (_selectedCompanionId != null &&
        !companions.any((g) => g.id == _selectedCompanionId)) {
      _selectedCompanionId = null;
    }
    final activeCompanionId =
        _selectedCompanionId ?? (companions.isNotEmpty ? companions.first.id : null);
    final selectedRoute = findExpeditionRoute(_selectedRouteId);
    final canStart = activeCompanionId != null &&
        rpg.activeExpeditions.length < RpgProvider.maxConcurrentExpeditions;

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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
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
                  const PixelSprite(spriteId: 'mochi_bunny', size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'dispatch companion',
                      style: PixelText.style(fontSize: 13.5),
                    ),
                  ),
                  Text(
                    'slots ${rpg.activeExpeditions.length}/${RpgProvider.maxConcurrentExpeditions}',
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '1. pick unequipped companion',
                style: PixelText.style(fontSize: 10, color: c.textSecondary),
              ),
              const SizedBox(height: 6),
              if (companions.isEmpty)
                PixelBox(
                  color: c.surfaceAlt,
                  shadowOffset: 1,
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'no spare companions in bag — open companion crates in shop or unequip one',
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: companions.map((pet) {
                    final selected = activeCompanionId == pet.id;
                    final bondLv = rpg.companionBondLevel(pet.templateId);
                    return PixelBox(
                      onTap: () => setState(() => _selectedCompanionId = pet.id),
                      color: selected
                          ? AppColors.sage.withAlpha(c.isDark ? 60 : 85)
                          : c.cardBg,
                      borderColor: selected ? AppColors.sageDark : c.divider,
                      shadowOffset: selected ? 2 : 1,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PixelSprite(spriteId: pet.templateId, size: 22),
                          const SizedBox(width: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                pet.name,
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: c.textPrimary,
                                ),
                              ),
                              Text(
                                'bond lv.$bondLv',
                                style: PixelText.style(
                                  fontSize: 8,
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 14),
              Text(
                '2. pick expedition route',
                style: PixelText.style(fontSize: 10, color: c.textSecondary),
              ),
              const SizedBox(height: 6),
              ...kExpeditionRoutes.map((route) {
                final selected = _selectedRouteId == route.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PixelBox(
                    onTap: () => setState(() => _selectedRouteId = route.id),
                    color: selected
                        ? AppColors.lavender.withAlpha(c.isDark ? 55 : 65)
                        : c.cardBg,
                    borderColor: selected ? AppColors.lavenderDark : c.divider,
                    shadowOffset: selected ? 2 : 1,
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${route.name} (${route.durationHours}h)',
                                style: PixelText.style(
                                  fontSize: 10.5,
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              '+${route.bondExp} bond',
                              style: PixelText.style(
                                fontSize: 9,
                                color: c.roseText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${route.minShards}-${route.maxShards} shards · +${route.flowerTreats} treats · +${route.morningMist} mist · ${(route.starPrismChance * 100).round()}% prism',
                          style: PixelText.style(
                            fontSize: 8.5,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: PixelButton(
                  label: canStart
                      ? 'send to ${selectedRoute.name} (${selectedRoute.durationHours}h)'
                      : 'cannot dispatch right now',
                  backgroundColor:
                      canStart ? AppColors.sageDark : c.divider,
                  foregroundColor: canStart ? Colors.white : c.textSecondary,
                  enabled: canStart,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onTap: canStart
                      ? () async {
                          final res = await rpg.startExpedition(
                            companionGearId: activeCompanionId,
                            routeId: selectedRoute.id,
                          );
                          if (!context.mounted) return;
                          DaeriToast.show(
                            context,
                            message: res.message,
                            type: res.started
                                ? DaeriToastType.success
                                : DaeriToastType.info,
                          );
                          if (res.started) Navigator.of(context).pop();
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact Companion Expeditions section shown in QuestScreen's battle tab.
class CompanionExpeditionsSection extends StatelessWidget {
  const CompanionExpeditionsSection({super.key});

  String _formatRemaining(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    if (h > 0) return '${h}h ${m}m left';
    if (m > 0) return '${m}m left';
    return '<1m left';
  }

  Future<void> _claim(BuildContext context, ActiveExpedition exp) async {
    final rpg = context.read<RpgProvider>();
    final plant = context.read<PlantProvider>();
    final res = await rpg.claimExpedition(exp.id);
    if (!context.mounted) return;
    if (res.success && res.morningMistGained > 0) {
      await plant.grantMorningMist(res.morningMistGained);
      if (context.mounted) {
        await recordCodexItem(
          context,
          'morning_mist',
          amount: res.morningMistGained,
        );
      }
    }
    if (res.success && res.starPrismsGained > 0 && context.mounted) {
      await recordCodexItem(
        context,
        'star_prism',
        amount: res.starPrismsGained,
      );
    }
    if (!context.mounted) return;
    final extra = [
      if (res.morningMistGained > 0) '+${res.morningMistGained} mist',
      if (res.starPrismsGained > 0) '+${res.starPrismsGained} prism',
      if (res.bondLeveledUp) 'bond lv.${res.newBondLevel}!',
    ].join(' · ');
    DaeriToast.show(
      context,
      message: extra.isEmpty ? res.message : '${res.message} · $extra',
      type: res.success ? DaeriToastType.success : DaeriToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final c = context.daeriColors;
    final now = DateTime.now();
    final active = rpg.activeExpeditions;
    final canDispatch = active.length < RpgProvider.maxConcurrentExpeditions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'companion expeditions',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PixelText.style(fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            PixelButton(
              label: canDispatch ? '+ dispatch' : 'full (${active.length}/2)',
              backgroundColor: canDispatch ? AppColors.sageDark : c.divider,
              foregroundColor: canDispatch ? Colors.white : c.textSecondary,
              fontSize: 9.5,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              enabled: canDispatch,
              onTap: canDispatch
                  ? () => ExpeditionDispatchSheet.show(context)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (active.isEmpty)
          PixelBox(
            color: c.cardBg,
            shadowOffset: 2,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const PixelSprite(spriteId: 'mochi_bunny', size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'send spare companions on 4-8h offline walks for shards, treats, mist & bond exp',
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...active.map((exp) {
            final ready = exp.isReadyAt(now);
            final progress = exp.progressAt(now);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: PixelBox(
                color: ready
                    ? AppColors.sage.withAlpha(c.isDark ? 45 : 75)
                    : c.cardBg,
                borderColor: ready ? AppColors.sageDark : c.pixelBorder,
                shadowOffset: 2,
                padding: const EdgeInsets.all(11),
                child: Row(
                  children: [
                    PixelSprite(spriteId: exp.companionTemplateId, size: 30),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${exp.companionName} · ${exp.route.name}',
                            style: PixelText.style(
                              fontSize: 10,
                              color: c.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          PixelProgressBar(
                            value: progress,
                            fillColor: ready
                                ? AppColors.sageDark
                                : AppColors.lavenderDark,
                            height: 6,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            ready
                                ? 'returned! ready to claim loot'
                                : _formatRemaining(exp.remainingAt(now)),
                            style: PixelText.style(
                              fontSize: 8.5,
                              color: ready ? c.sageText : c.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (ready)
                      PixelButton(
                        label: 'claim',
                        backgroundColor: AppColors.sageDark,
                        fontSize: 9.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        onTap: () => _claim(context, exp),
                      )
                    else
                      PixelButton(
                        label: 'recall',
                        backgroundColor: c.surfaceAlt,
                        foregroundColor: c.textSecondary,
                        fontSize: 9,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 7,
                        ),
                        onTap: () async {
                          final ok = await showDaeriConfirmDialog(
                            context,
                            title: 'recall ${exp.companionName}?',
                            message:
                                'recalling early ends the expedition without loot.',
                            confirmLabel: 'recall',
                            isDestructive: true,
                            usePixelFont: true,
                          );
                          if (ok && context.mounted) {
                            await rpg.recallExpedition(exp.id);
                          }
                        },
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
