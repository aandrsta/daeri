part of 'rpg_provider.dart';

extension RpgJobShopActions on RpgProvider {
  Future<bool> equipGear(String gearId) async {
    final targetIdx = _gear.indexWhere((g) => g.id == gearId);
    if (targetIdx < 0) return false;
    final target = _gear[targetIdx];

    if (target.isEquipped) {
      await _updateGearItem(target.copyWith(isEquipped: false));
      _notify();
      return true;
    }

    if (!canEquipGear(target)) {
      return false;
    }

    for (final existing in List<RpgGear>.from(_gear)) {
      if (existing.isEquipped && existing.slot == target.slot) {
        await _updateGearItem(existing.copyWith(isEquipped: false));
      }
    }
    await _updateGearItem(target.copyWith(isEquipped: true));
    _notify();
    return true;
  }

  /// Rolls a hero job at Lv. 5+ (first awakening is free + grants 1 Rare
  /// starter weapon; subsequent rerolls use either the 1× free reroll or a
  /// `jobScroll`, guaranteed to roll a different job).
  Future<JobRollResult> rollJob({
    bool isFreeReroll = false,
    bool useScroll = false,
  }) async {
    if (!isJobUnlocked) {
      return const JobRollResult(
        success: false,
        message: 'reach lv. ${RpgProvider.jobUnlockLevel} to unlock hero jobs',
      );
    }

    final isFirstAwakening = _heroJob == null;
    if (!isFirstAwakening) {
      if (isFreeReroll) {
        if (_jobFreeRerollUsed) {
          return const JobRollResult(
            success: false,
            message: 'free reroll already used — use a job scroll',
          );
        }
      } else if (useScroll) {
        if (_jobScrolls <= 0) {
          return const JobRollResult(
            success: false,
            message: 'need 1 job awakening scroll from shop',
          );
        }
      } else {
        return const JobRollResult(
          success: false,
          message: 'already awakened — use free reroll or job scroll',
        );
      }
    }

    final candidates = isFirstAwakening
        ? HeroJob.values
        : HeroJob.values.where((j) => j != _heroJob).toList();
    final rolled = candidates[_random.nextInt(candidates.length)];

    if (!isFirstAwakening) {
      if (isFreeReroll) {
        _jobFreeRerollUsed = true;
      } else if (useScroll) {
        _jobScrolls -= 1;
      }
    }
    _heroJob = rolled;
    _jobTier = 1;
    _jobBranch = null;

    // Safely unequip any equipped weapon/armor incompatible with the new job.
    var unequippedCount = 0;
    for (final existing in List<RpgGear>.from(_gear)) {
      if (existing.isEquipped && !existing.isCompatibleWith(rolled)) {
        await _updateGearItem(existing.copyWith(isEquipped: false));
        unequippedCount += 1;
      }
    }

    // Grant 1 Rare starter weapon on first awakening, or if player owns zero
    // compatible weapons for the newly rolled job.
    RpgGear? starterWeapon;
    final hasCompatibleWeapon = _gear.any(
      (g) => g.slot == GearSlot.weapon && g.isCompatibleWith(rolled),
    );
    if (isFirstAwakening || !hasCompatibleWeapon) {
      final starterTpl = findGearTemplate(rolled.starterWeaponId);
      if (starterTpl != null) {
        final weaponEmpty = equippedBySlot[GearSlot.weapon] == null;
        starterWeapon = _instantiateTemplate(
          starterTpl,
          GearRarity.rare,
          isEquipped: weaponEmpty,
        );
        await _insertGearItem(starterWeapon);
      }
    } else if (equippedBySlot[GearSlot.weapon] == null) {
      // Auto-equip best compatible weapon if slot became empty after unequip.
      final compatibleWeapons = _gear
          .where((g) => g.slot == GearSlot.weapon && g.isCompatibleWith(rolled))
          .toList()
        ..sort((a, b) => b.powerScore.compareTo(a.powerScore));
      if (compatibleWeapons.isNotEmpty) {
        await _updateGearItem(compatibleWeapons.first.copyWith(isEquipped: true));
      }
    }

    await _savePrefs();
    _notify();

    return JobRollResult(
      success: true,
      message: isFirstAwakening
          ? 'awakened as ${rolled.label}!'
          : 'job changed to ${rolled.label}!',
      newJob: rolled,
      starterWeapon: starterWeapon,
      unequippedCount: unequippedCount,
    );
  }

  /// Advances Hero Job Awakening through staged tiers:
  /// - Tier 2 (Lv. 30): requires picking 1 of 2 prestige branches for [heroJob]
  /// - Tier 3 (Lv. 60): ascends the chosen branch
  /// - Tier 4 (Lv. 99): transcends into final mastery class + radiant aura
  Future<({bool success, String message, int newTier})> awakenNextJobTier({
    HeroJobBranch? branch,
  }) async {
    final job = _heroJob;
    if (job == null) {
      return (
        success: false,
        message: 'roll a base job at lv. ${RpgProvider.jobUnlockLevel} first',
        newTier: 0,
      );
    }
    final reqLevel = nextJobTierRequiredLevel;
    if (reqLevel == null) {
      return (
        success: false,
        message: 'already at max job tier (tier 4 mastery)',
        newTier: jobTier,
      );
    }
    if (_level < reqLevel) {
      return (
        success: false,
        message: 'reach lv. $reqLevel to awaken tier $nextJobTierTarget',
        newTier: jobTier,
      );
    }

    if (jobTier == 1) {
      if (branch == null || branch.parentJob != job) {
        return (
          success: false,
          message: 'choose a valid prestige branch for ${job.label}',
          newTier: jobTier,
        );
      }
      _jobBranch = branch;
      _jobTier = 2;
      await _savePrefs();
      _notify();
      return (
        success: true,
        message: 'awakened tier 2: ${branch.titleForTier(2)}!',
        newTier: 2,
      );
    }

    final currentBranch = _jobBranch;
    if (currentBranch == null) {
      return (
        success: false,
        message: 'choose a tier 2 prestige branch first',
        newTier: jobTier,
      );
    }

    final targetTier = jobTier + 1;
    _jobTier = targetTier;
    await _savePrefs();
    _notify();
    return (
      success: true,
      message:
          'awakened tier $targetTier: ${currentBranch.titleForTier(targetTier)}!',
      newTier: targetTier,
    );
  }

  Future<bool> craftRaidKeyFromDungeonKeys() async {
    if (!canCraftRaidKey) return false;
    _dungeonKeys -= RpgProvider.dungeonKeysPerRaidKey;
    _raidKeys += 1;
    await _savePrefs();
    _notify();
    return true;
  }

  Future<ShopPurchaseResult> buyShopItem(ShopItemType type) async {
    _syncShopDailyCycle();
    final def = kShopItems.firstWhere((item) => item.type == type);
    if (shopRemainingToday(type) <= 0) {
      return ShopPurchaseResult(
        success: false,
        message: 'daily limit reached (${def.dailyLimit}/${def.dailyLimit} today)',
      );
    }
    if (_starShards < def.costShards) {
      return ShopPurchaseResult(
        success: false,
        message: 'need ${def.costShards} star shards',
      );
    }
    if (type == ShopItemType.dungeonKey && _dungeonKeys >= RpgProvider.maxDungeonKeys) {
      return const ShopPurchaseResult(
        success: false,
        message: 'dungeon keys are already full (${RpgProvider.maxDungeonKeys}/${RpgProvider.maxDungeonKeys})',
      );
    }
    if (type == ShopItemType.raidKey && _raidKeys >= RpgProvider.maxRaidKeys) {
      return const ShopPurchaseResult(
        success: false,
        message: 'raid keys are already full (${RpgProvider.maxRaidKeys}/${RpgProvider.maxRaidKeys})',
      );
    }
    if (type == ShopItemType.jobScroll && !isJobUnlocked) {
      return const ShopPurchaseResult(
        success: false,
        message: 'reach lv. ${RpgProvider.jobUnlockLevel} to unlock job scrolls',
      );
    }

    _starShards -= def.costShards;
    _shopDailyPurchases[type.name] = (_shopDailyPurchases[type.name] ?? 0) + 1;

    switch (type) {
      case ShopItemType.mysteryGearBox:
      case ShopItemType.royalStarChest:
        final gear = _generateGearWithRarity(_rollShopRarity(type));
        await _insertGearItem(gear);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.weaponCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          allowedSlots: const [GearSlot.weapon],
        );
        await _insertGearItem(gear);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.armorCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          allowedSlots: const [GearSlot.armor],
        );
        await _insertGearItem(gear);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.charmCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          allowedSlots: const [GearSlot.charm],
        );
        await _insertGearItem(gear);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.companionCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          allowedSlots: const [GearSlot.companion],
        );
        await _insertGearItem(gear);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.starPrism:
        _starPrisms += 1;
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 star prism',
          starPrismsGained: 1,
        );
      case ShopItemType.dungeonKey:
        _dungeonKeys = (_dungeonKeys + 1).clamp(0, RpgProvider.maxDungeonKeys);
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 dungeon key',
          dungeonKeysGained: 1,
        );
      case ShopItemType.raidKey:
        _raidKeys = (_raidKeys + 1).clamp(0, RpgProvider.maxRaidKeys);
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 raid key',
          raidKeysGained: 1,
        );
      case ShopItemType.fertilizerTicket:
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 garden fertilizer ticket',
          fertilizerTicketsGained: 1,
        );
      case ShopItemType.expPotion:
        const expAmount = 60;
        final leveledUp = _grantExp(expAmount);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: leveledUp
              ? '+$expAmount exp · level up!'
              : '+$expAmount exp gained',
          expGained: expAmount,
          leveledUp: leveledUp,
        );
      case ShopItemType.grandExpElixir:
        const expAmount = 150;
        final leveledUp = _grantExp(expAmount);
        await _savePrefs();
        _notify();
        return ShopPurchaseResult(
          success: true,
          message: leveledUp
              ? '+$expAmount exp · level up!'
              : '+$expAmount exp gained',
          expGained: expAmount,
          leveledUp: leveledUp,
        );
      case ShopItemType.flowerTreatPack:
        _flowerTreats += 1;
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 flower petal treat',
        );
      case ShopItemType.jobScroll:
        _jobScrolls += 1;
        await _savePrefs();
        _notify();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 job awakening scroll',
          jobScrollsGained: 1,
        );
    }
  }
}
