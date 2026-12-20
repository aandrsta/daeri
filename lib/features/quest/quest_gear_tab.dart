part of 'quest_screen.dart';

extension _QuestGearTab on _QuestScreenState {
  List<Widget> _buildGearTab(
    BuildContext context,
    RpgProvider rpg,
    Map<GearSlot, RpgGear?> equipped,
    List<RpgGear> filteredGear,
    ({int count, int protectedDupes, int totalShards}) extrasPreview,
  ) {
    return [
            // ── Equipped Gear (4 Slots) ────────────────────────────────────
            Text(
              'equipped',
              style: PixelText.style(fontSize: 13),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              padding: EdgeInsets.zero,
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
                    onTap: () => _setSlotFilter(null),
                  ),
                  const SizedBox(width: 6),
                  ...GearSlot.values.map(
                    (slot) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _SlotChip(
                        label: slot.label,
                        selected: _slotFilter == slot,
                        onTap: () => _setSlotFilter(slot),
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
                final onExpedition = rpg.isGearOnExpedition(item.id);
                final jobCompatible = item.isCompatibleWith(rpg.heroJob);
                final canEquip = rpg.canEquipGear(item);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PixelBox(
                    onTap: () => _openGearDetail(context, item),
                    color: canEquip ? c.cardBg : c.surfaceAlt,
                    borderColor: item.isEquipped
                        ? AppColors.sageDark
                        : (onExpedition
                              ? AppColors.skyDark
                              : (canEquip ? c.pixelBorder : c.divider)),
                    shadowOffset: canEquip ? 2 : 1,
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Opacity(
                          opacity: canEquip ? 1.0 : 0.65,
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
                                        color: canEquip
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
                              if (onExpedition) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'on expedition',
                                  style: PixelText.style(
                                    fontSize: 8.5,
                                    color: c.skyText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ] else if (!jobCompatible) ...[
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
                              : (onExpedition
                                    ? 'exploring'
                                    : (canEquip ? 'equip' : 'locked')),
                          backgroundColor: item.isEquipped
                              ? AppColors.sageDark
                              : (onExpedition
                                    ? AppColors.sky.withAlpha(
                                        c.isDark ? 45 : 75,
                                      )
                                    : (canEquip
                                          ? AppColors.dustyRose.withAlpha(110)
                                          : c.divider)),
                          foregroundColor: item.isEquipped
                              ? Colors.white
                              : (onExpedition
                                    ? c.skyText
                                    : (canEquip
                                          ? AppColors.roseDark
                                          : c.textSecondary)),
                          borderColor: item.isEquipped
                              ? AppColors.sageDark
                              : (onExpedition
                                    ? AppColors.skyDark
                                    : (canEquip
                                          ? AppColors.roseDark
                                          : c.divider)),
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          onTap: () async {
                            if (!item.isEquipped && onExpedition) {
                              DaeriToast.show(
                                context,
                                message:
                                    'on expedition — claim or recall in expedition panel first',
                                type: DaeriToastType.info,
                              );
                              return;
                            }
                            if (!item.isEquipped && !jobCompatible) {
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
    ];
  }
}
