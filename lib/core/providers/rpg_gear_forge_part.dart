part of 'rpg_provider.dart';

extension RpgGearForgeActions on RpgProvider {
  /// Reforges an off-class weapon or armor into a same-slot piece compatible
  /// with the active [heroJob], preserving rarity, level, and star rating.
  Future<FusionResult> reforgeGearForJob(String gearId) async {
    final job = _heroJob;
    if (job == null) {
      return const FusionResult(
        success: false,
        message: 'unlock a hero job at lv. ${RpgProvider.jobUnlockLevel} first',
      );
    }
    final item = _gear.where((g) => g.id == gearId).firstOrNull;
    if (item == null) {
      return const FusionResult(success: false, message: 'gear not found');
    }
    if (item.isEquipped) {
      return const FusionResult(
        success: false,
        message: 'unequip gear before reforging',
      );
    }
    if (item.isCompatibleWith(job)) {
      return const FusionResult(
        success: false,
        message: 'this gear already matches your job',
      );
    }
    if (_starPrisms < RpgProvider.reforgeJobPrismCost) {
      return const FusionResult(
        success: false,
        message: 'need ${RpgProvider.reforgeJobPrismCost} star prism to reforge',
      );
    }
    if (_starShards < RpgProvider.reforgeJobShardCost) {
      return const FusionResult(
        success: false,
        message: 'need ${RpgProvider.reforgeJobShardCost} star shards to reforge',
      );
    }

    final slotTemplates = kGearTemplates
        .where(
          (t) =>
              t.slot == item.slot &&
              t.canRollAt(item.rarity) &&
              t.isCompatibleWith(job) &&
              t.templateId != item.templateId,
        )
        .toList();
    final sameTier = slotTemplates
        .where((t) => t.isFusionExclusive == item.isFusionExclusive)
        .toList();
    final pool = sameTier.isNotEmpty
        ? sameTier
        : slotTemplates.where((t) => !t.isFusionExclusive).toList();
    if (pool.isEmpty) {
      return const FusionResult(
        success: false,
        message: 'no compatible template found for this slot',
      );
    }

    final newTemplate = pool[_random.nextInt(pool.length)];
    var rebuilt = _instantiateTemplate(
      newTemplate,
      item.rarity,
      level: item.level,
      rating: 1,
      isEquipped: false,
    );
    for (var r = 1; r < item.rating; r++) {
      rebuilt = previewMergeDuplicate(rebuilt);
    }
    final reforged = RpgGear(
      id: item.id,
      templateId: newTemplate.templateId,
      name: newTemplate.name,
      slot: item.slot,
      rarity: item.rarity,
      level: item.level,
      rating: item.rating,
      atk: rebuilt.atk,
      hp: rebuilt.hp,
      def: rebuilt.def,
      crit: rebuilt.crit,
      perkId: item.perkId ?? rebuilt.perkId,
      isEquipped: false,
      obtainedAt: item.obtainedAt,
    );

    _starPrisms -= RpgProvider.reforgeJobPrismCost;
    _starShards -= RpgProvider.reforgeJobShardCost;
    await _updateGearItem(reforged);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();

    return FusionResult(
      success: true,
      message: 'reforged into [${reforged.rarity.label}] ${reforged.name}!',
      resultGear: reforged,
      shardsSpent: RpgProvider.reforgeJobShardCost,
      prismsSpent: RpgProvider.reforgeJobPrismCost,
    );
  }

  RpgGear previewNextUpgrade(RpgGear item) {
    final nextLevel = item.level + 1;
    return item.copyWith(
      level: nextLevel,
      atk: item.atk + math.max(1, (item.atk * 0.18).round()),
      hp: item.hp + math.max(2, (item.hp * 0.16).round()),
      def: item.def + (item.def > 0 ? math.max(1, (item.def * 0.18).round()) : 0),
      crit: item.crit + (nextLevel.isEven && item.crit > 0 ? 1 : 0),
    );
  }

  Future<bool> upgradeGear(String gearId) async {
    final idx = _gear.indexWhere((g) => g.id == gearId);
    if (idx < 0) return false;
    final item = _gear[idx];
    if (item.level >= RpgGear.maxLevel) return false;
    final cost = item.upgradeCostShards;
    if (_starShards < cost) return false;

    _starShards -= cost;
    final nextItem = previewNextUpgrade(item);

    await _updateGearItem(nextItem);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();
    return true;
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Duplicate Rating Merge (★1..★5) & Fusion Lab (Named Recipes + Forge Fuse)
  // ───────────────────────────────────────────────────────────────────────────

  List<RpgGear> mergeableDuplicatesFor(String gearId) {
    final main = _gear.where((g) => g.id == gearId).firstOrNull;
    if (main == null || main.rating >= RpgGear.maxRating) return const [];
    final dupes = _gear
        .where(
          (g) =>
              g.id != main.id &&
              !g.isEquipped &&
              !isGearOnExpedition(g.id) &&
              g.templateId == main.templateId,
        )
        .toList();
    dupes.sort((a, b) => a.powerScore.compareTo(b.powerScore));
    return dupes;
  }

  /// Returns one representative main item per templateId that can currently be
  /// merged with an unequipped duplicate in the bag.
  List<({RpgGear main, List<RpgGear> dupes})> get mergeableGroups {
    final byTemplate = <String, List<RpgGear>>{};
    for (final g in _gear) {
      byTemplate.putIfAbsent(g.templateId, () => []).add(g);
    }
    final groups = <({RpgGear main, List<RpgGear> dupes})>[];
    for (final list in byTemplate.values) {
      if (list.length < 2) continue;
      list.sort((a, b) {
        if (a.isEquipped != b.isEquipped) return a.isEquipped ? -1 : 1;
        if (a.rating != b.rating) return b.rating.compareTo(a.rating);
        return b.powerScore.compareTo(a.powerScore);
      });
      final main = list.first;
      if (main.rating >= RpgGear.maxRating) continue;
      final dupes = list
          .skip(1)
          .where((g) => !g.isEquipped && !isGearOnExpedition(g.id))
          .toList();
      if (dupes.isNotEmpty) {
        groups.add((main: main, dupes: dupes));
      }
    }
    return groups;
  }

  RpgGear previewMergeDuplicate(RpgGear mainItem, {RpgGear? sacrifice}) {
    final nextRating = (mainItem.rating + 1).clamp(1, RpgGear.maxRating);
    final nextRarity =
        sacrifice != null && sacrifice.rarity.index > mainItem.rarity.index
            ? sacrifice.rarity
            : mainItem.rarity;
    final rarityScale =
        nextRarity.statMultiplier / mainItem.rarity.statMultiplier;
    final totalMult = 1.15 * rarityScale;

    final nextPerkId =
        (nextRarity == GearRarity.epic || nextRarity == GearRarity.legendary)
            ? (mainItem.perkId ?? sacrifice?.perkId ?? _rollGearPerk().name)
            : mainItem.perkId;

    return mainItem.copyWith(
      rarity: nextRarity,
      rating: nextRating,
      atk: mainItem.atk > 0
          ? math.max(mainItem.atk + 1, (mainItem.atk * totalMult).round())
          : 0,
      hp: mainItem.hp > 0
          ? math.max(mainItem.hp + 2, (mainItem.hp * totalMult).round())
          : 0,
      def: mainItem.def > 0
          ? math.max(mainItem.def + 1, (mainItem.def * totalMult).round())
          : 0,
      crit: mainItem.crit + (nextRating.isEven ? 1 : 0),
      perkId: nextPerkId,
    );
  }

  Future<MergeResult> mergeDuplicateGear({
    required String mainGearId,
    String? sacrificeGearId,
  }) async {
    final main = _gear.where((g) => g.id == mainGearId).firstOrNull;
    if (main == null) {
      return const MergeResult(success: false, message: 'gear not found');
    }
    if (main.rating >= RpgGear.maxRating) {
      return const MergeResult(
        success: false,
        message: 'already at max rating (★5)',
      );
    }
    final dupes = mergeableDuplicatesFor(mainGearId);
    if (dupes.isEmpty) {
      return const MergeResult(
        success: false,
        message: 'no unequipped duplicate available',
      );
    }
    final sacrifice = sacrificeGearId != null
        ? dupes.where((d) => d.id == sacrificeGearId).firstOrNull
        : dupes.first;
    if (sacrifice == null) {
      return const MergeResult(
        success: false,
        message: 'selected duplicate is not available',
      );
    }

    final cost = main.mergeCostShards;
    if (_starShards < cost) {
      return MergeResult(
        success: false,
        message: 'need $cost star shards to merge',
      );
    }

    _starShards -= cost;
    final merged = previewMergeDuplicate(main, sacrifice: sacrifice);
    await _deleteGearItem(sacrifice.id);
    await _updateGearItem(merged);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();

    return MergeResult(
      success: true,
      message: 'merged ${merged.name} to ${merged.ratingLabel}!',
      mergedGear: merged,
      shardsSpent: cost,
    );
  }

  ({RpgGear? itemA, RpgGear? itemB}) findRecipeIngredients(
    FusionRecipe recipe,
  ) {
    RpgGear? pick(String templateId, {String? excludeId}) {
      final matches = _gear
          .where(
            (g) =>
                g.templateId == templateId &&
                g.id != excludeId &&
                !isGearOnExpedition(g.id),
          )
          .toList();
      if (matches.isEmpty) return null;
      // Prefer unequipped first, then lower rating/power so player keeps best copy if multiple
      matches.sort((a, b) {
        if (a.isEquipped != b.isEquipped) return a.isEquipped ? 1 : -1;
        return a.powerScore.compareTo(b.powerScore);
      });
      return matches.first;
    }

    final a = pick(recipe.ingredientAId);
    final b = pick(recipe.ingredientBId, excludeId: a?.id);
    return (itemA: a, itemB: b);
  }

  Future<FusionResult> fuseRecipe(
    FusionRecipe recipe, {
    String? gearAId,
    String? gearBId,
  }) async {
    final auto = findRecipeIngredients(recipe);
    final itemA = gearAId != null
        ? _gear.where((g) => g.id == gearAId).firstOrNull
        : auto.itemA;
    final itemB = gearBId != null
        ? _gear.where((g) => g.id == gearBId).firstOrNull
        : auto.itemB;

    if (itemA == null || itemB == null || itemA.id == itemB.id) {
      return const FusionResult(
        success: false,
        message: 'missing required ingredients in bag',
      );
    }
    if (itemA.templateId != recipe.ingredientAId ||
        itemB.templateId != recipe.ingredientBId) {
      return const FusionResult(
        success: false,
        message: 'ingredients do not match recipe',
      );
    }
    if (_starPrisms < recipe.prismCost) {
      return FusionResult(
        success: false,
        message: 'need ${recipe.prismCost} star prism to fuse',
      );
    }
    if (_starShards < recipe.shardCost) {
      return FusionResult(
        success: false,
        message: 'need ${recipe.shardCost} star shards to fuse',
      );
    }

    final resultTemplate = recipe.resultTemplate;
    final inheritedLevel = math.min(
      RpgGear.maxLevel,
      math.max(itemA.level, itemB.level) + 1,
    );
    final maxRarityIdx = math.max(itemA.rarity.index, itemB.rarity.index);
    final resultRarityIdx = math.min(
      GearRarity.legendary.index,
      math.max(GearRarity.rare.index, maxRarityIdx + 1),
    );
    final resultRarity = GearRarity.values[resultRarityIdx];

    final shouldReEquip =
        ((itemA.isEquipped && itemA.slot == resultTemplate.slot) ||
            (itemB.isEquipped && itemB.slot == resultTemplate.slot)) &&
            resultTemplate.isCompatibleWith(_heroJob);

    _starPrisms -= recipe.prismCost;
    _starShards -= recipe.shardCost;

    await _deleteGearItem(itemA.id);
    await _deleteGearItem(itemB.id);

    final fused = _instantiateTemplate(
      resultTemplate,
      resultRarity,
      level: inheritedLevel,
      rating: 1,
      isEquipped: shouldReEquip,
    );
    if (shouldReEquip) {
      for (final existing in List<RpgGear>.from(_gear)) {
        if (existing.isEquipped && existing.slot == fused.slot) {
          await _updateGearItem(existing.copyWith(isEquipped: false));
        }
      }
    }
    await _insertGearItem(fused);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();

    return FusionResult(
      success: true,
      message: 'fused [${fused.rarity.label}] ${fused.name} +${fused.level}!',
      resultGear: fused,
      shardsSpent: recipe.shardCost,
      prismsSpent: recipe.prismCost,
    );
  }

  /// Computes the resulting target gear when transferring `+Lv` from [source]
  /// to [target]. Tradeoff: source gear is consumed, costs [RpgProvider.transferUpgradeShardCost]
  /// shards, and target inherits `(source.level - 1)` clamped to `[target.level + 1, maxLevel]`.
  RpgGear previewTransferUpgrade(RpgGear source, RpgGear target) {
    final desiredLevel =
        (source.level - 1).clamp(target.level + 1, RpgGear.maxLevel);
    var result = target;
    for (var lv = target.level; lv < desiredLevel; lv++) {
      result = previewNextUpgrade(result);
    }
    return result;
  }

  Future<FusionResult> transferUpgradeLevel({
    required String sourceGearId,
    required String targetGearId,
  }) async {
    if (sourceGearId == targetGearId) {
      return const FusionResult(
        success: false,
        message: 'choose two different items',
      );
    }
    final source = _gear.where((g) => g.id == sourceGearId).firstOrNull;
    final target = _gear.where((g) => g.id == targetGearId).firstOrNull;
    if (source == null || target == null) {
      return const FusionResult(success: false, message: 'gear not found');
    }
    if (source.slot != target.slot) {
      return const FusionResult(
        success: false,
        message: 'both items must share the same slot',
      );
    }
    if (source.isEquipped || isGearOnExpedition(source.id)) {
      return const FusionResult(
        success: false,
        message: 'unequip source gear before transferring',
      );
    }
    if (source.level <= target.level) {
      return const FusionResult(
        success: false,
        message: 'source gear must have a higher +lv than target',
      );
    }
    if (target.level >= RpgGear.maxLevel) {
      return const FusionResult(
        success: false,
        message: 'target gear is already at max level',
      );
    }
    if (_starShards < RpgProvider.transferUpgradeShardCost) {
      return const FusionResult(
        success: false,
        message: 'need ${RpgProvider.transferUpgradeShardCost} star shards to transfer',
      );
    }

    _starShards -= RpgProvider.transferUpgradeShardCost;
    final upgraded = previewTransferUpgrade(source, target);
    await _deleteGearItem(source.id);
    await _updateGearItem(upgraded);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();

    return FusionResult(
      success: true,
      message: 'transferred +lv to ${upgraded.name} (+${upgraded.level})!',
      resultGear: upgraded,
      shardsSpent: RpgProvider.transferUpgradeShardCost,
    );
  }

  /// Rerolls the bonus perk on an Epic or Legendary gear (guaranteed different).
  List<RpgGear> get perkRerollableGear => _gear
      .where((g) => g.canHavePerk && !isGearOnExpedition(g.id))
      .toList(growable: false);

  Future<FusionResult> rerollGearPerk(String gearId) async {
    final item = _gear.where((g) => g.id == gearId).firstOrNull;
    if (item == null) {
      return const FusionResult(success: false, message: 'gear not found');
    }
    if (!item.canHavePerk) {
      return const FusionResult(
        success: false,
        message: 'only epic & legendary gear have bonus perks',
      );
    }
    if (isGearOnExpedition(item.id)) {
      return const FusionResult(
        success: false,
        message: 'companion is currently on expedition',
      );
    }
    final cost = item.perkRerollCostShards;
    if (_starShards < cost) {
      return FusionResult(
        success: false,
        message: 'need $cost star shards to reroll perk',
      );
    }

    final nextPerk = _rollGearPerk(exclude: item.perk);
    final updated = item.copyWith(perkId: nextPerk.name);
    _starShards -= cost;
    await _updateGearItem(updated);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    _notify();

    return FusionResult(
      success: true,
      message:
          'rerolled perk: ${nextPerk.label} (${nextPerk.effectLabelFor(updated.rarity)})',
      resultGear: updated,
      shardsSpent: cost,
    );
  }

  Future<int> dismantleGear(String gearId) async {
    final idx = _gear.indexWhere((g) => g.id == gearId);
    if (idx < 0) return 0;
    final item = _gear[idx];
    if (item.isEquipped || isGearOnExpedition(item.id)) return 0;

    final reward = item.dismantleRewardShards;
    await _deleteGearItem(item.id);
    _starShards += reward;
    await _savePrefs();
    _notify();
    return reward;
  }

  Future<int> autoEquipBest() async {
    var changed = 0;
    for (final slot in GearSlot.values) {
      final candidates =
          _gear.where((g) => g.slot == slot && canEquipGear(g)).toList();
      if (candidates.isEmpty) continue;
      candidates.sort((a, b) => b.powerScore.compareTo(a.powerScore));
      final best = candidates.first;
      if (!best.isEquipped) {
        for (final existing in List<RpgGear>.from(_gear)) {
          if (existing.isEquipped && existing.slot == slot) {
            await _updateGearItem(existing.copyWith(isEquipped: false));
          }
        }
        await _updateGearItem(best.copyWith(isEquipped: true));
        changed += 1;
      }
    }
    if (changed > 0) {
      _notify();
    }
    return changed;
  }

  Set<String> _mergeableTemplateIds() {
    final counts = <String, int>{};
    final hasUnderMax = <String, bool>{};
    for (final g in _gear) {
      counts[g.templateId] = (counts[g.templateId] ?? 0) + 1;
      if (g.rating < RpgGear.maxRating) {
        hasUnderMax[g.templateId] = true;
      }
    }
    return counts.entries
        .where((e) => e.value >= 2 && (hasUnderMax[e.key] ?? false))
        .map((e) => e.key)
        .toSet();
  }

  ({int count, int totalShards, int protectedDupes}) salvageExtrasPreview({
    bool protectMergeableDupes = true,
  }) {
    final mergeableTemplates =
        protectMergeableDupes ? _mergeableTemplateIds() : const <String>{};
    var count = 0;
    var totalShards = 0;
    var protectedDupes = 0;
    for (final g in _gear) {
      if (g.isEquipped || isGearOnExpedition(g.id)) continue;
      if (g.rarity != GearRarity.common && g.rarity != GearRarity.uncommon) {
        continue;
      }
      if (mergeableTemplates.contains(g.templateId)) {
        protectedDupes += 1;
        continue;
      }
      count += 1;
      totalShards += g.dismantleRewardShards;
    }
    return (
      count: count,
      totalShards: totalShards,
      protectedDupes: protectedDupes,
    );
  }

  Future<({int count, int totalShards})> salvageExtras({
    bool protectMergeableDupes = true,
  }) async {
    final mergeableTemplates =
        protectMergeableDupes ? _mergeableTemplateIds() : const <String>{};
    final targets = _gear
        .where(
          (g) =>
              !g.isEquipped &&
              !isGearOnExpedition(g.id) &&
              (g.rarity == GearRarity.common ||
                  g.rarity == GearRarity.uncommon) &&
              !mergeableTemplates.contains(g.templateId),
        )
        .toList();
    if (targets.isEmpty) return (count: 0, totalShards: 0);

    var totalShards = 0;
    for (final item in targets) {
      totalShards += item.dismantleRewardShards;
      await _deleteGearItem(item.id);
    }
    _starShards += totalShards;
    await _savePrefs();
    _notify();
    return (count: targets.length, totalShards: totalShards);
  }

  GearRarity _rollShopRarity(ShopItemType type) {
    final roll = _random.nextInt(1000);
    if (type == ShopItemType.royalStarChest) {
      // Hard Mode Royal Star Chest (min Rare): R 70%, E 24%, L 6%
      if (roll < 700) return GearRarity.rare;
      if (roll < 940) return GearRarity.epic;
      return GearRarity.legendary;
    }
    // Hard Mode Mystery Box / Slot Crates (min Uncommon): U 64%, R 27%, E 7.5%, L 1.5%
    if (roll < 640) return GearRarity.uncommon;
    if (roll < 910) return GearRarity.rare;
    if (roll < 985) return GearRarity.epic;
    return GearRarity.legendary;
  }

  RpgGear _generateGearWithRarity(
    GearRarity rarity, {
    List<GearSlot>? allowedSlots,
  }) {
    final pool = kNormalGearTemplates.where((t) {
      if (!t.canRollAt(rarity)) return false;
      return allowedSlots == null ||
          allowedSlots.isEmpty ||
          allowedSlots.contains(t.slot);
    }).toList();
    final template = _pickTemplateFromPool(pool);
    return _instantiateTemplate(template, rarity);
  }
}
