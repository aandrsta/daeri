part of 'rpg_provider.dart';

extension RpgBountyExpeditionActions on RpgProvider {
  Future<void> _saveBountyPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(RpgProvider._kBountyDate, _todayDateKey);
    await prefs.setString(
      RpgProvider._kBountyState,
      jsonEncode({
        'progress': _bountyProgress,
        'claimed': _bountyClaimed.toList(),
        'rerolled': _bountyRerolled,
        'assigned': _bountyAssigned
            .map((a) => {'id': a.id, 'target': a.target})
            .toList(),
      }),
    );
  }

  ({String id, int target}) _pickEligibleFromTier(
    int tierIndex,
    math.Random rng, {
    required Set<BountyType> usedTypes,
    Set<String> excludeIds = const {},
  }) {
    final pool = RpgProvider._allBountyPools[tierIndex.clamp(0, RpgProvider._allBountyPools.length - 1)];
    var candidates = pool
        .where(
          (s) =>
              _isBountySpecEligible(s.id) &&
              !usedTypes.contains(s.type) &&
              !excludeIds.contains(s.id),
        )
        .toList();
    if (candidates.isEmpty) {
      candidates = pool
          .where((s) => _isBountySpecEligible(s.id) && !usedTypes.contains(s.type))
          .toList();
    }
    if (candidates.isEmpty) {
      candidates = pool.where((s) => _isBountySpecEligible(s.id)).toList();
    }
    if (candidates.isEmpty) {
      candidates = pool.toList();
    }
    final picked = candidates[rng.nextInt(candidates.length)];
    return (
      id: picked.id,
      target: _resolveDynamicTarget(picked.id, picked.target),
    );
  }

  bool _reconcileDailyBounties() {
    final today = _todayDateKey;
    var changed = false;
    if (_bountyDate != today) {
      _bountyDate = today;
      _bountyProgress = {};
      _bountyClaimed = {};
      _bountyAssigned = [];
      _bountyRerolled = false;
      changed = true;
    }

    final baseSeed = today.codeUnits.fold<int>(0, (s, c) => s * 31 + c);

    if (_bountyAssigned.length != 3) {
      final rng = math.Random(baseSeed);
      final usedTypes = <BountyType>{};
      final next = <({String id, int target})>[];
      for (var tier = 0; tier < 3; tier++) {
        final pick = _pickEligibleFromTier(tier, rng, usedTypes: usedTypes);
        final spec = _findBountySpec(pick.id);
        if (spec != null) usedTypes.add(spec.type);
        next.add(pick);
      }
      _bountyAssigned = next;
      return true;
    }

    // Keep any bounty that already has progress > 0 or is claimed so the user
    // can still claim it even if completing their last high-priority task drops
    // the pending count to 0. Auto-swap unstarted bounties that are no longer
    // eligible (or scale their dynamic target).
    final updated = List<({String id, int target})>.from(_bountyAssigned);
    for (var i = 0; i < updated.length; i++) {
      final slot = updated[i];
      final spec = _findBountySpec(slot.id);
      if (spec == null) continue;
      final progress = _bountyProgress[slot.id] ?? 0;
      final claimed = _bountyClaimed.contains(slot.id);
      if (progress > 0 || claimed) continue;

      final tier = _tierIndexForBountyId(slot.id);
      final otherTypes = <BountyType>{};
      for (var j = 0; j < updated.length; j++) {
        if (j == i) continue;
        final otherSpec = _findBountySpec(updated[j].id);
        if (otherSpec != null) otherTypes.add(otherSpec.type);
      }

      if (!_isBountySpecEligible(slot.id) || otherTypes.contains(spec.type)) {
        final swapRng = math.Random(baseSeed ^ ((i + 1) * 7919));
        final replacement = _pickEligibleFromTier(
          tier,
          swapRng,
          usedTypes: otherTypes,
          excludeIds: {slot.id},
        );
        if (replacement.id != slot.id || replacement.target != slot.target) {
          updated[i] = replacement;
          changed = true;
        }
      } else {
        final dynamicTarget = _resolveDynamicTarget(slot.id, spec.target);
        if (dynamicTarget != slot.target) {
          updated[i] = (id: slot.id, target: dynamicTarget);
          changed = true;
        }
      }
    }

    if (changed) {
      _bountyAssigned = updated;
    }
    return changed;
  }

  /// Syncs the user's real-time tasks, habits, and garden state so Daily
  /// Bounties remain context-aware and completable.
  void updateBountyContext(BountyContextSnapshot snapshot) {
    _bountyContext = snapshot;
    final bountiesChanged = _reconcileDailyBounties();
    if (bountiesChanged) {
      _saveBountyPrefs();
      _notify();
    }
  }

  bool get canRerollDailyBounties {
    _reconcileDailyBounties();
    if (_bountyRerolled) return false;
    return dailyBounties.any((b) => b.progress == 0 && !b.claimed);
  }

  /// Rerolls unstarted daily bounties (`progress == 0 && !claimed`) once per
  /// day from eligible candidates without duplicating `BountyType`.
  Future<bool> rerollDailyBounties() async {
    _reconcileDailyBounties();
    if (_bountyRerolled) return false;

    final updated = List<({String id, int target})>.from(_bountyAssigned);
    final lockedTypes = <BountyType>{};
    var hasUnstarted = false;
    for (final slot in updated) {
      final progress = _bountyProgress[slot.id] ?? 0;
      final claimed = _bountyClaimed.contains(slot.id);
      if (progress > 0 || claimed) {
        final spec = _findBountySpec(slot.id);
        if (spec != null) lockedTypes.add(spec.type);
      } else {
        hasUnstarted = true;
      }
    }
    if (!hasUnstarted) return false;

    final usedTypes = Set<BountyType>.from(lockedTypes);
    final seed =
        _todayDateKey.codeUnits.fold<int>(0, (s, c) => s * 31 + c) ^ 0x5A17;
    final rng = math.Random(seed);

    for (var i = 0; i < updated.length; i++) {
      final slot = updated[i];
      final progress = _bountyProgress[slot.id] ?? 0;
      final claimed = _bountyClaimed.contains(slot.id);
      if (progress > 0 || claimed) continue;
      final tier = _tierIndexForBountyId(slot.id);
      final replacement = _pickEligibleFromTier(
        tier,
        rng,
        usedTypes: usedTypes,
        excludeIds: {slot.id},
      );
      final spec = _findBountySpec(replacement.id);
      if (spec != null) usedTypes.add(spec.type);
      updated[i] = replacement;
    }

    _bountyAssigned = updated;
    _bountyRerolled = true;
    await _saveBountyPrefs();
    _notify();
    return true;
  }

  /// 3 context-aware daily bounties selected for today: 1 easy, 1 medium, 1 hard.
  List<DailyBounty> get dailyBounties {
    _reconcileDailyBounties();
    final result = <DailyBounty>[];
    for (final slot in _bountyAssigned) {
      final spec = _findBountySpec(slot.id);
      if (spec == null) continue;
      final target = math.max(1, slot.target);
      final p = (_bountyProgress[spec.id] ?? 0).clamp(0, target);
      result.add(
        DailyBounty(
          id: spec.id,
          title: _resolveBountyTitle(spec.id, spec.title, target),
          type: spec.type,
          target: target,
          progress: p,
          rewardExp: spec.exp,
          rewardShards: spec.shards,
          claimed: _bountyClaimed.contains(spec.id),
        ),
      );
    }
    return result;
  }

  Future<void> incrementBountyProgress(BountyType type, {int amount = 1}) async {
    if (amount <= 0) return;
    var changed = false;
    for (final b in dailyBounties) {
      if (b.type == type && b.progress < b.target) {
        _bountyProgress[b.id] = (b.progress + amount).clamp(0, b.target);
        changed = true;
      }
    }
    if (changed) {
      await _saveBountyPrefs();
      _notify();
    }
  }

  Future<RpgRewardResult> claimBounty(String bountyId) async {
    final match = dailyBounties.where((b) => b.id == bountyId);
    if (match.isEmpty) return const RpgRewardResult(claimed: false);
    final bounty = match.first;
    if (!bounty.canClaim) return const RpgRewardResult(claimed: false);

    _bountyClaimed.add(bountyId);
    final leveledUp = _grantExp(bounty.rewardExp);
    _starShards += bounty.rewardShards;

    var dungeonKeysGained = 0;
    final isHardBounty = bounty.rewardExp >= 44;
    if (_dungeonKeys < RpgProvider.maxDungeonKeys &&
        (isHardBounty || _random.nextDouble() < RpgProvider.bountyDungeonKeyDropChance)) {
      _dungeonKeys += 1;
      dungeonKeysGained = 1;
    }

    var starPrisms = 0;
    if (_random.nextDouble() < RpgProvider.bountyBonusItemChance) {
      starPrisms = 1;
      _starPrisms += 1;
    }

    await _savePrefs();
    await _saveBountyPrefs();
    _notify();
    return RpgRewardResult(
      claimed: true,
      expGained: bounty.rewardExp,
      shardsGained: bounty.rewardShards,
      dungeonKeysGained: dungeonKeysGained,
      starPrismsGained: starPrisms,
      leveledUp: leveledUp,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Companion Expeditions (AFK Dispatch)
  // ───────────────────────────────────────────────────────────────────────────
  Future<({bool started, String message})> startExpedition({
    required String companionGearId,
    required String routeId,
  }) async {
    if (_activeExpeditions.length >= RpgProvider.maxConcurrentExpeditions) {
      return (
        started: false,
        message: 'max ${RpgProvider.maxConcurrentExpeditions} active expeditions at once',
      );
    }
    final companion = _gear.where((g) => g.id == companionGearId).firstOrNull;
    if (companion == null || companion.slot != GearSlot.companion) {
      return (started: false, message: 'select a companion from your bag');
    }
    if (companion.isEquipped) {
      return (
        started: false,
        message: 'unequip companion before sending on expedition',
      );
    }
    if (isGearOnExpedition(companion.id)) {
      return (started: false, message: 'companion is already on expedition');
    }
    final route = findExpeditionRoute(routeId);
    final exp = ActiveExpedition(
      id: _uuid.v4(),
      routeId: route.id,
      companionGearId: companion.id,
      companionTemplateId: companion.templateId,
      companionName: companion.name,
      startedAt: _now(),
      durationHours: route.durationHours,
    );
    _activeExpeditions.add(exp);
    await _savePrefs();
    _notify();
    return (
      started: true,
      message: '${companion.name} departed for ${route.name} (${route.durationHours}h)',
    );
  }

  Future<ExpeditionClaimResult> claimExpedition(String expeditionId) async {
    final idx = _activeExpeditions.indexWhere((e) => e.id == expeditionId);
    if (idx < 0) {
      return const ExpeditionClaimResult(
        success: false,
        message: 'expedition not found',
      );
    }
    final exp = _activeExpeditions[idx];
    if (!exp.isReadyAt(_now())) {
      return const ExpeditionClaimResult(
        success: false,
        message: 'expedition is still in progress',
      );
    }
    final route = exp.route;
    final bondLv = companionBondLevel(exp.companionTemplateId);
    final bondMult = 1.0 + ((bondLv - 1) * 0.03);
    final shardSpan = math.max(1, route.maxShards - route.minShards + 1);
    var shards = ((route.minShards + _random.nextInt(shardSpan)) * bondMult)
        .round();
    if (_heroJob == HeroJob.cloverRanger &&
        jobTier >= 2 &&
        _jobBranch == HeroJobBranch.treasureHunter) {
      shards = (shards * 1.15).round();
    }
    final treats = route.flowerTreats;
    final prismChance = (route.starPrismChance + (bondLv >= 5 ? 0.05 : 0.0))
        .clamp(0.0, 0.85);
    final prisms = _random.nextDouble() < prismChance ? 1 : 0;

    _activeExpeditions.removeAt(idx);
    _starShards += shards;
    _flowerTreats += treats;
    _starPrisms += prisms;
    final leveledUp =
        _grantCompanionBondExp(exp.companionTemplateId, route.bondExp);

    await _savePrefs();
    _notify();

    return ExpeditionClaimResult(
      success: true,
      message:
          '${exp.companionName} returned with +$shards shards & +$treats treats!',
      shardsGained: shards,
      flowerTreatsGained: treats,
      starPrismsGained: prisms,
      bondExpGained: route.bondExp,
      bondLeveledUp: leveledUp,
      newBondLevel: companionBondLevel(exp.companionTemplateId),
    );
  }

  Future<bool> recallExpedition(String expeditionId) async {
    final idx = _activeExpeditions.indexWhere((e) => e.id == expeditionId);
    if (idx < 0) return false;
    _activeExpeditions.removeAt(idx);
    await _savePrefs();
    _notify();
    return true;
  }
}
