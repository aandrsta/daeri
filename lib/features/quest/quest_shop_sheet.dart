import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class QuestShopSheet extends StatefulWidget {
  const QuestShopSheet({super.key});

  @override
  State<QuestShopSheet> createState() => _QuestShopSheetState();
}

class _QuestShopSheetState extends State<QuestShopSheet> {
  bool _showInfo = false;

  String _spriteForItem(ShopItemType type) => switch (type) {
        ShopItemType.mysteryGearBox => 'mystery_box',
        ShopItemType.royalStarChest => 'royal_chest',
        ShopItemType.weaponCrate => 'weapon_crate',
        ShopItemType.armorCrate => 'armor_crate',
        ShopItemType.charmCrate => 'charm_crate',
        ShopItemType.companionCrate => 'companion_crate',
        ShopItemType.starPrism => 'star_prism',
        ShopItemType.dungeonKey => 'dungeon_key',
        ShopItemType.raidKey => 'raid_key',
        ShopItemType.fertilizerTicket => 'fertilizer',
        ShopItemType.expPotion => 'exp_potion',
        ShopItemType.grandExpElixir => 'grand_exp_elixir',
        ShopItemType.flowerTreatPack => 'flower_treat',
        ShopItemType.jobScroll => 'job_scroll',
      };

  Future<void> _buy(BuildContext context, ShopItemDefinition item) async {
    final rpg = context.read<RpgProvider>();
    final plant = context.read<PlantProvider>();
    final res = await rpg.buyShopItem(item.type);
    if (!context.mounted) return;

    if (!res.success) {
      DaeriToast.show(
        context,
        message: res.message,
        type: DaeriToastType.info,
      );
      return;
    }

    if (res.fertilizerTicketsGained > 0) {
      await plant.grantFertilizerTickets(res.fertilizerTicketsGained);
    }
    if (context.mounted) {
      await recordCodexItem(context, _spriteForItem(item.type));
      if (res.droppedGear != null && context.mounted) {
        await recordCodexGear(context, res.droppedGear!);
      }
      if (context.mounted) {
        await syncAndEvaluateBadges(context);
      }
    }
    if (!context.mounted) return;

    if (res.droppedGear != null) {
      final g = res.droppedGear!;
      await showDialog<void>(
        context: context,
        builder: (dlgCtx) {
          final c = dlgCtx.daeriColors;
          return Dialog(
            backgroundColor: Colors.transparent,
            child: PixelBox(
              color: c.cardBg,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'new gear unlocked',
                    style: PixelText.style(
                      fontSize: 12,
                      color: c.roseText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PixelBox(
                    color: AppColors.lavender.withAlpha(c.isDark ? 45 : 70),
                    borderColor: AppColors.lavenderDark,
                    padding: const EdgeInsets.all(14),
                    child: PixelSprite(spriteId: g.templateId, size: 48),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '[${g.rarity.label}] ${g.name}',
                    style: PixelText.style(fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${g.slot.label} · ${g.summaryBonus}',
                    style: PixelText.style(
                      fontSize: 10.5,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: PixelButton(
                      label: 'awesome',
                      backgroundColor: AppColors.sageDark,
                      onTap: () => Navigator.of(dlgCtx).pop(),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else {
      DaeriToast.show(context, message: res.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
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
                const PixelSprite(spriteId: 'star_shard', size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'star shard shop',
                    style: PixelText.style(fontSize: 14),
                  ),
                ),
                PixelBox(
                  color: c.isDark
                      ? AppColors.starGold.withAlpha(45)
                      : AppColors.study.withAlpha(170),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  shadowOffset: 2,
                  child: Text(
                    '${rpg.starShards} shards',
                    style: PixelText.style(
                      fontSize: 11.5,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _showInfo = !_showInfo),
              child: Text(
                _showInfo
                    ? 'hide: what are star shards?'
                    : 'info: what are star shards?',
                style: PixelText.style(
                  fontSize: 10.5,
                  color: c.lavenderText,
                ),
              ),
            ),
            if (_showInfo) ...[
              const SizedBox(height: 8),
              PixelBox(
                color: c.cardBg,
                borderColor: AppColors.lavenderDark,
                shadowOffset: 2,
                padding: const EdgeInsets.all(10),
                child: Text(
                  'star shards are daeri quest currency. earn them by finishing to-dos & habits (+7), daily bounties, unlocking achievements, beating bosses, and salvaging extra gear. spend them on chests, star prisms, keys, & garden items.',
                  style: PixelText.style(
                    fontSize: 10,
                    color: c.textPrimary,
                    fontWeight: FontWeight.w500,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),

            // Key Exchange Card: 5 Dungeon Keys -> 1 Raid Key
            PixelBox(
              color: AppColors.lavender.withAlpha(55),
              borderColor: AppColors.lavenderDark,
              shadowOffset: 2,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  const PixelSprite(spriteId: 'raid_key', size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'craft raid key',
                          style: PixelText.style(fontSize: 11.5),
                        ),
                        Text(
                          'exchange 5 dungeon keys (${rpg.dungeonKeys} owned) -> 1 raid key',
                          style: PixelText.style(
                            fontSize: 9.5,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 112,
                    child: PixelButton(
                      label: 'craft',
                      backgroundColor: AppColors.lavenderDark,
                      fontSize: 10.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      enabled: rpg.canCraftRaidKey,
                      onTap: rpg.canCraftRaidKey
                          ? () async {
                              final ok =
                                  await rpg.craftRaidKeyFromDungeonKeys();
                              if (ok && context.mounted) {
                                DaeriToast.show(
                                  context,
                                  message: 'crafted +1 raid key',
                                );
                              }
                            }
                          : null,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.48,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: kShopItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = kShopItems[index];
                  final remainingToday = rpg.shopRemainingToday(item.type);
                  final soldOutToday = remainingToday <= 0;
                  final canAfford = rpg.starShards >= item.costShards;
                  final keysFull = (item.type == ShopItemType.raidKey &&
                          rpg.raidKeys >= RpgProvider.maxRaidKeys) ||
                      (item.type == ShopItemType.dungeonKey &&
                          rpg.dungeonKeys >= RpgProvider.maxDungeonKeys);
                  final jobLocked =
                      item.type == ShopItemType.jobScroll && !rpg.isJobUnlocked;
                  final enabled =
                      canAfford && !soldOutToday && !keysFull && !jobLocked;

                  return PixelBox(
                    color: c.cardBg,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        PixelBox(
                          color: AppColors.lavender.withAlpha(c.isDark ? 45 : 65),
                          borderColor: AppColors.lavenderDark,
                          shadowOffset: 2,
                          padding: const EdgeInsets.all(8),
                          child: PixelSprite(
                            spriteId: _spriteForItem(item.type),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: PixelText.style(fontSize: 12),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.description,
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w500,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'daily: $remainingToday/${item.dailyLimit} left',
                                style: PixelText.style(
                                  fontSize: 9,
                                  color: soldOutToday
                                      ? AppColors.roseDark
                                      : c.textHint,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 112,
                          child: PixelButton(
                            label: soldOutToday
                                ? 'sold out'
                                : (keysFull
                                      ? 'maxed'
                                      : (jobLocked
                                            ? 'lv. ${RpgProvider.jobUnlockLevel}+'
                                            : '${item.costShards} shards')),
                            backgroundColor: enabled
                                ? AppColors.roseDark
                                : c.divider,
                            fontSize: 10.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            enabled: enabled,
                            onTap: enabled ? () => _buy(context, item) : null,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
