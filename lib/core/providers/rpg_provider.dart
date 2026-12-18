import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/rpg_models.dart';

export '../models/rpg_models.dart';

part 'rpg_results_part.dart';
part 'rpg_bounty_expedition_part.dart';
part 'rpg_job_shop_part.dart';
part 'rpg_gear_forge_part.dart';
part 'rpg_combat_part.dart';

class RpgProvider extends ChangeNotifier {
  RpgProvider({
    math.Random? random,
    DateTime Function()? clock,
    DatabaseHelper? dbHelper,
    LoadGearFn? loadGear,
    InsertGearFn? insertGear,
    UpdateGearFn? updateGear,
    DeleteGearFn? deleteGear,
    HasClaimFn? hasClaim,
    InsertClaimFn? insertClaim,
  })  : _random = random ?? math.Random(),
        _now = clock ?? DateTime.now,
        _db = dbHelper ?? DatabaseHelper(),
        _loadGearOverride = loadGear,
        _insertGearOverride = insertGear,
        _updateGearOverride = updateGear,
        _deleteGearOverride = deleteGear,
        _hasClaimOverride = hasClaim,
        _insertClaimOverride = insertClaim;

  static const int maxDungeonKeys = 20;
  static const int maxRaidKeys = 10;
  static const int dungeonKeysPerRaidKey = 5;
  static const int taskRewardExp = 12;
  static const int taskRewardShards = 7;
  static const double taskGearDropChance = 0.12;
  static const double taskDungeonKeyDropChance = 0.45;
  static const int dungeonKeyPityThreshold = 3;
  static const double taskRaidKeyDropChance = 0.06;
  static const double weeklyFirstClearGearDropChance = 0.45;
  static const double dailyFirstClearGearDropChance =
      weeklyFirstClearGearDropChance;
  static const double repeatBossGearDropChance = 0.25;
  static const double repeatBossBonusItemChance = 0.20;
  static const double bossStarPrismDropChance = 0.10;
  static const double bountyBonusItemChance = 0.18;
  static const double bountyDungeonKeyDropChance = 0.35;
  static const int transferUpgradeShardCost = 35;
  static const int jobUnlockLevel = 5;
  static const int jobTier2UnlockLevel = 30;
  static const int jobTier3UnlockLevel = 60;
  static const int jobTier4UnlockLevel = 99;
  static const double jobSmartLootBias = 0.65;
  static const int reforgeJobShardCost = 45;
  static const int reforgeJobPrismCost = 1;
  static const int maxDailyTowerAttempts = 3;
  static const int maxWeeklyDungeonAttempts = 10;
  static const int maxWeeklyRaidAttempts = 5;
  static const int maxWeeklyTowerAttempts = 12;
  static const int flowerTreatBondExp = 35;
  static const int maxConcurrentExpeditions = 2;

  static const _kExp = 'rpg_exp';
  static const _kLevel = 'rpg_level';
  static const _kStarShards = 'rpg_star_shards';
  static const _kStarPrisms = 'rpg_star_prisms';
  static const _kDungeonKeys = 'rpg_dungeon_keys';
  static const _kRaidKeys = 'rpg_raid_keys';
  static const _kHighestStage = 'rpg_highest_stage';
  static const _kDailyDungeonStage = 'rpg_daily_dungeon_stage';
  static const _kWeeklyDungeonStage = 'rpg_weekly_dungeon_stage';
  static const _kWeeklyDungeonWeek = 'rpg_weekly_dungeon_week';
  static const _kWeeklyDungeonAttempts = 'rpg_weekly_dungeon_attempts';
  static const _kWeeklyClearedStages = 'rpg_weekly_cleared_stages';
  static const _kWeeklyPowerSnapshot = 'rpg_weekly_power_snapshot';
  static const _kWeeklyRollSeed = 'rpg_weekly_roll_seed';
  static const _kTasksSinceDungeonKey = 'rpg_tasks_since_dungeon_key';
  static const _kWeeklyBossId = 'rpg_weekly_boss_id';
  static const _kWeeklyBossHp = 'rpg_weekly_boss_hp';
  static const _kWeeklyBossDefeats = 'rpg_weekly_boss_defeats';
  static const _kWeeklyRaidWeek = 'rpg_weekly_raid_week';
  static const _kWeeklyRaidAttempts = 'rpg_weekly_raid_attempts';
  static const _kWeeklyRaidClears = 'rpg_weekly_raid_clears';
  static const _kBountyDate = 'rpg_bounty_date';
  static const _kBountyState = 'rpg_bounty_state';
  static const _kHeroJob = 'rpg_hero_job';
  static const _kJobBranch = 'rpg_job_branch';
  static const _kJobTier = 'rpg_job_tier';
  static const _kJobScrolls = 'rpg_job_scrolls';
  static const _kJobFreeRerollUsed = 'rpg_job_free_reroll_used';
  static const _kFlowerTreats = 'rpg_flower_treats';
  static const _kCompanionBonds = 'rpg_companion_bonds';
  static const _kTowerFloor = 'rpg_tower_floor';
  static const _kTowerBestFloor = 'rpg_tower_best_floor';
  static const _kTowerMonth = 'rpg_tower_month';
  static const _kTowerAttemptsUsed = 'rpg_tower_attempts_used';
  static const _kTowerAttemptsDate = 'rpg_tower_attempts_date';
  static const _kTowerWeeklyAttemptsUsed = 'rpg_tower_weekly_attempts_used';
  static const _kTowerWeeklyAttemptsWeek = 'rpg_tower_weekly_attempts_week';
  static const _kShopPurchaseDate = 'rpg_shop_purchase_date';
  static const _kShopDailyPurchases = 'rpg_shop_daily_purchases';
  static const _kActiveExpeditions = 'rpg_active_expeditions';

  final math.Random _random;
  final DateTime Function() _now;
  final DatabaseHelper _db;
  final LoadGearFn? _loadGearOverride;
  final InsertGearFn? _insertGearOverride;
  final UpdateGearFn? _updateGearOverride;
  final DeleteGearFn? _deleteGearOverride;
  final HasClaimFn? _hasClaimOverride;
  final InsertClaimFn? _insertClaimOverride;
  final _uuid = const Uuid();

  int _exp = 0;
  int _level = 1;
  int _starShards = 0;
  int _starPrisms = 0;
  int _dungeonKeys = 3;
  int _raidKeys = 1;
  int _highestStage = 0;
  int _weeklyDungeonStage = 0;
  String _weeklyDungeonWeek = '';
  int _weeklyDungeonAttempts = 0;
  Set<int> _weeklyClearedStages = {};
  int _weeklyPowerSnapshot = 0;
  int _weeklyRollSeed = 0;
  int _tasksSinceDungeonKey = 0;
  String _weeklyBossId = kWeeklyRaidBoss.id;
  int _weeklyBossHp = kWeeklyRaidBoss.maxHp;
  int _weeklyBossDefeats = 0;
  String _weeklyRaidWeek = '';
  int _weeklyRaidAttempts = 0;
  int _weeklyRaidClears = 0;
  HeroJob? _heroJob;
  HeroJobBranch? _jobBranch;
  int _jobTier = 0;
  int _jobScrolls = 0;
  bool _jobFreeRerollUsed = false;
  int _flowerTreats = 0;
  Map<String, int> _companionBondLevels = {};
  Map<String, int> _companionBondExp = {};
  int _towerFloor = 0;
  int _towerBestFloor = 0;
  String _towerMonth = '';
  int _towerAttemptsUsed = 0;
  String _towerAttemptsDate = '';
  int _towerWeeklyAttemptsUsed = 0;
  String _towerWeeklyAttemptsWeek = '';
  String _shopPurchaseDate = '';
  Map<String, int> _shopDailyPurchases = {};
  List<ActiveExpedition> _activeExpeditions = [];

  int _unlockedSpeciesBonusCount = 0;
  int _unlockedBadgeBonusCount = 0;

  List<RpgGear> _gear = [];
  String _bountyDate = '';
  Map<String, int> _bountyProgress = {};
  Set<String> _bountyClaimed = {};
  List<({String id, int target})> _bountyAssigned = [];
  bool _bountyRerolled = false;
  BountyContextSnapshot _bountyContext = const BountyContextSnapshot();

  int get exp => _exp;
  int get level => _level;
  int get expToNextLevel => expNeededForLevel(_level);
  static int expNeededForLevel(int lv) =>
      120 * lv + 20 * (lv - 1) * (lv - 1);
  double get expProgress => (_exp / expToNextLevel).clamp(0.0, 1.0);
  int get starShards => _starShards;
  int get starPrisms => _starPrisms;
  int get dungeonKeys => _dungeonKeys;
  int get raidKeys => _raidKeys;
  bool get canCraftRaidKey =>
      _dungeonKeys >= dungeonKeysPerRaidKey && _raidKeys < maxRaidKeys;
  int get highestStage => _highestStage;

  /// Monday-anchored week key (`YYYY-MM-DD` of that week's Monday) so dungeon
  /// stages and weekly raid counters reset cleanly every Monday at 00:00.
  String get _currentWeekKey {
    final now = _now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
  }

  int get weeklyDungeonStage {
    _syncWeeklyDungeonCycle();
    return _weeklyDungeonStage;
  }

  /// Backward-compatible alias pointing to [weeklyDungeonStage].
  int get dailyDungeonStage => weeklyDungeonStage;

  int get tasksSinceDungeonKey => _tasksSinceDungeonKey;

  static int _seedForWeekKey(String weekKey) {
    var hash = 0x811c9dc5;
    for (var i = 0; i < weekKey.length; i++) {
      hash ^= weekKey.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }

  void _ensureWeeklyRollInitialized() {
    if (_weeklyPowerSnapshot <= 0) {
      _weeklyPowerSnapshot = math.max(115, totalPower);
    }
    if (_weeklyRollSeed <= 0) {
      final week =
          _weeklyDungeonWeek.isEmpty ? _currentWeekKey : _weeklyDungeonWeek;
      _weeklyRollSeed = _seedForWeekKey(week);
    }
  }

  void _syncWeeklyDungeonCycle() {
    final week = _currentWeekKey;
    if (_weeklyDungeonWeek != week) {
      _weeklyDungeonWeek = week;
      _weeklyDungeonStage = 0;
      _weeklyDungeonAttempts = 0;
      _weeklyClearedStages = {};
      _weeklyPowerSnapshot = math.max(115, totalPower);
      _weeklyRollSeed = _seedForWeekKey(week);
    }
  }

  int get weeklyDungeonAttempts {
    _syncWeeklyDungeonCycle();
    return _weeklyDungeonAttempts;
  }

  int get weeklyDungeonAttemptsRemaining =>
      (maxWeeklyDungeonAttempts - weeklyDungeonAttempts)
          .clamp(0, maxWeeklyDungeonAttempts);

  bool get canEnterWeeklyDungeon => weeklyDungeonAttemptsRemaining > 0;

  BossDefinition _buildWeeklyRaidBoss() {
    _ensureWeeklyRollInitialized();
    final rng = math.Random(_weeklyRollSeed ^ 0x5A17D29);
    final roll = rng.nextDouble();
    final double mult;
    if (roll < 0.20) {
      mult = 0.95 + rng.nextDouble() * 0.19; // fair
    } else if (roll < 0.55) {
      mult = 1.18 + rng.nextDouble() * 0.30; // hard
    } else if (roll < 0.85) {
      mult = 1.55 + rng.nextDouble() * 0.40; // deadly
    } else {
      mult = 2.15 + rng.nextDouble() * 0.60; // impossible
    }
    final tier = BossThreatTier.fromMultiplier(mult);
    final targetPower = math.max(220, (_weeklyPowerSnapshot * mult).round());
    return kWeeklyRaidBoss.scaleToPower(
      targetPower: targetPower,
      tier: tier,
      multiplier: mult,
    );
  }

  void _syncWeeklyRaidCycle() {
    final week = _currentWeekKey;
    if (_weeklyRaidWeek != week) {
      _syncWeeklyDungeonCycle();
      _weeklyRaidWeek = week;
      _weeklyRaidAttempts = 0;
      _weeklyRaidClears = 0;
      _weeklyBossHp = _buildWeeklyRaidBoss().maxHp;
    }
  }

  int get weeklyPowerSnapshot {
    _syncWeeklyDungeonCycle();
    _ensureWeeklyRollInitialized();
    return _weeklyPowerSnapshot;
  }

  Set<int> get weeklyClearedStages {
    _syncWeeklyDungeonCycle();
    return Set.unmodifiable(_weeklyClearedStages);
  }

  bool isWeeklyStageCleared(int stage) {
    _syncWeeklyDungeonCycle();
    return _weeklyClearedStages.contains(stage);
  }

  /// Dynamically rolled 5 weekly dungeon bosses anchored to this week's hero
  /// power snapshot. Scales progressively from Stage 1 (below hero power) up
  /// to Stage 5 (tough or occasionally unbeatable) with weekly random variance.
  List<BossDefinition> get weeklyDungeonBosses {
    _syncWeeklyDungeonCycle();
    _ensureWeeklyRollInitialized();
    final rng = math.Random(_weeklyRollSeed);
    final multipliers = <double>[
      // Stage 1: below hero power (0.60x - 0.80x)
      0.60 + rng.nextDouble() * 0.20,
      // Stage 2: slightly below to matched (0.82x - 1.02x)
      0.82 + rng.nextDouble() * 0.20,
      // Stage 3: matched to challenging (1.04x - 1.28x)
      1.04 + rng.nextDouble() * 0.24,
      // Stage 4: above hero power (1.30x - 1.65x)
      1.30 + rng.nextDouble() * 0.35,
      // Stage 5: severe to occasionally unbeatable (1.70x - 2.55x)
      1.70 + rng.nextDouble() * 0.85,
    ];

    return [
      for (var i = 0; i < kDungeonBosses.length; i++)
        kDungeonBosses[i].scaleToPower(
          targetPower: math.max(
            75,
            (_weeklyPowerSnapshot * multipliers[i]).round(),
          ),
          tier: BossThreatTier.fromMultiplier(multipliers[i]),
          multiplier: multipliers[i],
        ),
    ];
  }

  /// Dynamically rolled weekly raid boss anchored to this week's hero power snapshot.
  BossDefinition get weeklyRaidBoss {
    _syncWeeklyDungeonCycle();
    _syncWeeklyRaidCycle();
    return _buildWeeklyRaidBoss();
  }

  String get weeklyBossId => _weeklyBossId;
  int get weeklyBossHp {
    _syncWeeklyRaidCycle();
    return _weeklyBossHp;
  }

  int get weeklyBossDefeats => _weeklyBossDefeats;

  int get weeklyRaidAttempts {
    _syncWeeklyRaidCycle();
    return _weeklyRaidAttempts;
  }

  int get weeklyRaidAttemptsRemaining =>
      (maxWeeklyRaidAttempts - weeklyRaidAttempts)
          .clamp(0, maxWeeklyRaidAttempts);

  bool get canEnterWeeklyRaid => weeklyRaidAttemptsRemaining > 0;

  int get weeklyRaidClears {
    _syncWeeklyRaidCycle();
    return _weeklyRaidClears;
  }
  HeroJob? get heroJob => _heroJob;
  HeroJobBranch? get jobBranch => _jobBranch;
  int get jobTier => _heroJob == null ? 0 : _jobTier.clamp(1, 4);
  int get jobScrolls => _jobScrolls;
  bool get jobFreeRerollUsed => _jobFreeRerollUsed;
  bool get isJobUnlocked => _level >= jobUnlockLevel;
  bool get canAwakenJob => isJobUnlocked && _heroJob == null;
  bool get canFreeRerollJob => _heroJob != null && !_jobFreeRerollUsed;

  /// Required level for the next Job Awakening tier (`5 / 30 / 60 / 99`),
  /// or `null` when already at Tier 4 Mastery.
  int? get nextJobTierRequiredLevel {
    if (_heroJob == null) return jobUnlockLevel;
    return switch (jobTier) {
      1 => jobTier2UnlockLevel,
      2 => jobTier3UnlockLevel,
      3 => jobTier4UnlockLevel,
      _ => null,
    };
  }

  int get nextJobTierTarget => (jobTier + 1).clamp(1, 4);

  bool get canAdvanceJobTier {
    final req = nextJobTierRequiredLevel;
    return _heroJob != null && req != null && _level >= req;
  }

  String get activeJobDisplayName {
    if (_heroJob == null) return 'novice';
    if (jobTier >= 2 && _jobBranch != null) {
      return _jobBranch!.titleForTier(jobTier);
    }
    return _heroJob!.label;
  }

  String get activeJobTierBadge =>
      _heroJob == null ? 'novice' : 't$jobTier · $activeJobDisplayName';

  // ── Companion Expeditions ─────────────────────────────────────────────────
  List<ActiveExpedition> get activeExpeditions =>
      List.unmodifiable(_activeExpeditions);

  bool isGearOnExpedition(String gearId) =>
      _activeExpeditions.any((e) => e.companionGearId == gearId);

  int get readyExpeditionsCount {
    final now = _now();
    return _activeExpeditions.where((e) => e.isReadyAt(now)).length;
  }

  List<RpgGear> get availableExpeditionCompanions => _gear
      .where(
        (g) =>
            g.slot == GearSlot.companion &&
            !g.isEquipped &&
            !isGearOnExpedition(g.id),
      )
      .toList(growable: false);

  bool canEquipGear(RpgGear item) =>
      item.isCompatibleWith(_heroJob) && !isGearOnExpedition(item.id);
  List<RpgGear> get reforgableOffClassGear => _heroJob == null
      ? const []
      : _gear
          .where(
            (g) =>
                !g.isEquipped &&
                !isGearOnExpedition(g.id) &&
                !g.isCompatibleWith(_heroJob),
          )
          .toList(growable: false);
  List<RpgGear> get gear => List.unmodifiable(_gear);

  // ── Companion Bond / Affinity ─────────────────────────────────────────────
  int get flowerTreats => _flowerTreats;

  int companionBondLevel(String templateId) =>
      (_companionBondLevels[templateId] ?? 1).clamp(1, kMaxCompanionBondLevel);

  int companionBondExp(String templateId) => _companionBondExp[templateId] ?? 0;

  double companionBondProgress(String templateId) {
    final lv = companionBondLevel(templateId);
    if (lv >= kMaxCompanionBondLevel) return 1.0;
    final needed = bondExpNeededForLevel(lv);
    return (companionBondExp(templateId) / needed).clamp(0.0, 1.0);
  }

  RpgGear? get equippedCompanion => equippedBySlot[GearSlot.companion];

  int get activeCompanionBondLevel => equippedCompanion == null
      ? 0
      : companionBondLevel(equippedCompanion!.templateId);

  bool get hasMaxBondAura => activeCompanionBondLevel >= kMaxCompanionBondLevel;

  String? get activeCompanionQuote =>
      equippedCompanion != null && activeCompanionBondLevel >= 3
          ? companionQuoteFor(equippedCompanion!.templateId)
          : null;

  CompanionSupportType? get activeCompanionSupport =>
      equippedCompanion != null && activeCompanionBondLevel >= 8
          ? companionSupportFor(equippedCompanion!.templateId)
          : null;

  // ── Weekly Modifier & Endless Starlight Tower ─────────────────────────────
  WeeklyModifierDefinition get activeWeeklyModifier =>
      weeklyModifierForDate(_now());

  String get _currentMonthKey {
    final now = _now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  void _syncTowerCycles() {
    final month = _currentMonthKey;
    if (_towerMonth != month) {
      _towerMonth = month;
      _towerFloor = 0;
    }
    final today = _todayDateKey;
    if (_towerAttemptsDate != today) {
      _towerAttemptsDate = today;
      _towerAttemptsUsed = 0;
    }
    final week = _currentWeekKey;
    if (_towerWeeklyAttemptsWeek != week) {
      _towerWeeklyAttemptsWeek = week;
      _towerWeeklyAttemptsUsed = 0;
    }
  }

  int get towerFloor {
    _syncTowerCycles();
    return _towerFloor;
  }

  int get towerBestFloor => _towerBestFloor;

  int get towerDailyAttemptsRemaining {
    _syncTowerCycles();
    return (maxDailyTowerAttempts - _towerAttemptsUsed)
        .clamp(0, maxDailyTowerAttempts);
  }

  int get towerWeeklyAttemptsUsed {
    _syncTowerCycles();
    return _towerWeeklyAttemptsUsed;
  }

  int get towerWeeklyAttemptsRemaining {
    _syncTowerCycles();
    return (maxWeeklyTowerAttempts - _towerWeeklyAttemptsUsed)
        .clamp(0, maxWeeklyTowerAttempts);
  }

  bool get isTowerWeeklyLimitReached => towerWeeklyAttemptsRemaining <= 0;

  int get towerAttemptsRemaining =>
      math.min(towerDailyAttemptsRemaining, towerWeeklyAttemptsRemaining);

  void _syncShopDailyCycle() {
    final today = _todayDateKey;
    if (_shopPurchaseDate != today) {
      _shopPurchaseDate = today;
      _shopDailyPurchases = {};
    }
  }

  int shopDailyLimitFor(ShopItemType type) =>
      kShopItems.firstWhere((item) => item.type == type).dailyLimit;

  int shopPurchasedToday(ShopItemType type) {
    _syncShopDailyCycle();
    return _shopDailyPurchases[type.name] ?? 0;
  }

  int shopRemainingToday(ShopItemType type) {
    final limit = shopDailyLimitFor(type);
    return (limit - shopPurchasedToday(type)).clamp(0, limit);
  }

  bool isShopItemSoldOutToday(ShopItemType type) =>
      shopRemainingToday(type) <= 0;

  int get nextTowerFloor => towerFloor + 1;

  BossDefinition get nextTowerBoss => towerBossForFloor(nextTowerFloor);

  String? get towerTitle {
    if (_towerBestFloor >= 20) return 'eclipse sovereign';
    if (_towerBestFloor >= 10) return 'nebula walker';
    if (_towerBestFloor >= 5) return 'starlight climber';
    return null;
  }

  int get passiveBonusCount =>
      _unlockedSpeciesBonusCount + _unlockedBadgeBonusCount;

  int get passiveAtkBonus => passiveBonusCount;
  int get passiveHpBonus => passiveBonusCount * 4;
  int get passiveDefBonus => (passiveBonusCount * 0.5).floor();

  int get passivePowerBonus =>
      ((passiveAtkBonus * 2.5) + (passiveHpBonus * 0.35) + (passiveDefBonus * 2.0))
          .round();

  Map<GearSlot, RpgGear?> get equippedBySlot {
    final map = <GearSlot, RpgGear?>{
      for (final slot in GearSlot.values) slot: null,
    };
    for (final item in _gear) {
      if (item.isEquipped) {
        map[item.slot] = item;
      }
    }
    return map;
  }

  int get equippedSlotsCount =>
      equippedBySlot.values.where((g) => g != null).length;

  bool get hasLegendaryGear =>
      _gear.any((g) => g.rarity == GearRarity.legendary);

  double get _tierAtkHpMultiplier => switch (jobTier) {
        >= 4 => 1.22,
        3 => 1.10,
        _ => 1.0,
      };

  int get baseAtk {
    final raw = 14 + (_level - 1) * 4;
    var val = switch (_heroJob) {
      HeroJob.petalBlade => raw * 1.12,
      HeroJob.starlightMage => raw * 1.15,
      _ => raw.toDouble(),
    };
    if (jobTier >= 2 && _jobBranch == HeroJobBranch.windScout) {
      final branchMult = switch (jobTier) {
        >= 4 => 1.38,
        3 => 1.25,
        _ => 1.15,
      };
      val *= branchMult;
    } else if (jobTier >= 3) {
      val *= _tierAtkHpMultiplier;
    }
    return val.round();
  }

  int get baseHp {
    final raw = 110 + (_level - 1) * 22;
    var val = _heroJob == HeroJob.honeyGuardian ? raw * 1.20 : raw.toDouble();
    if (jobTier >= 3) {
      val *= _tierAtkHpMultiplier;
    }
    return val.round();
  }

  int get baseDef {
    final raw = 5 + (_level - 1) * 2;
    var val = _heroJob == HeroJob.honeyGuardian ? raw * 1.18 : raw.toDouble();
    if (jobTier >= 2 && _jobBranch == HeroJobBranch.royalPaladin) {
      final defMult = switch (jobTier) {
        >= 4 => 1.60,
        3 => 1.40,
        _ => 1.25,
      };
      val *= defMult;
    }
    return val.round();
  }

  int get baseCrit {
    var val = 6 + ((_level - 1) ~/ 2);
    if (_heroJob == HeroJob.cloverRanger) val += 8;
    if (jobTier >= 2 && _jobBranch == HeroJobBranch.sakuraDancer) {
      val += switch (jobTier) {
        >= 4 => 25,
        3 => 20,
        _ => 15,
      };
    }
    return val;
  }

  /// Active Gear Set Bonuses from equipped gear sharing a `setId`.
  List<ActiveGearSetBonus> get activeSetBonuses {
    final counts = <String, int>{};
    for (final g in _gear) {
      if (g.isEquipped && g.setId != null) {
        counts[g.setId!] = (counts[g.setId!] ?? 0) + 1;
      }
    }
    final active = <ActiveGearSetBonus>[];
    for (final entry in counts.entries) {
      if (entry.value < 2) continue;
      final def = findGearSet(entry.key);
      if (def == null) continue;
      final isThree = entry.value >= 3;
      active.add(
        ActiveGearSetBonus(
          setDef: def,
          equippedCount: entry.value,
          atkBonus: isThree ? def.threePieceAtk : def.twoPieceAtk,
          hpBonus: isThree ? def.threePieceHp : def.twoPieceHp,
          defBonus: isThree ? def.threePieceDef : def.twoPieceDef,
          critBonus: isThree ? def.threePieceCrit : def.twoPieceCrit,
        ),
      );
    }
    return active;
  }

  int get setAtkBonus => activeSetBonuses.fold(0, (s, b) => s + b.atkBonus);
  int get setHpBonus => activeSetBonuses.fold(0, (s, b) => s + b.hpBonus);
  int get setDefBonus => activeSetBonuses.fold(0, (s, b) => s + b.defBonus);
  int get setCritBonus => activeSetBonuses.fold(0, (s, b) => s + b.critBonus);

  int get totalAtk {
    var sum = baseAtk + passiveAtkBonus + setAtkBonus;
    for (final g in _gear) {
      if (g.isEquipped) {
        final mult =
            g.slot == GearSlot.companion && companionBondLevel(g.templateId) >= 5
                ? 1.08
                : 1.0;
        sum += (g.atk * mult).round();
      }
    }
    return sum;
  }

  int get totalHp {
    var sum = baseHp + passiveHpBonus + setHpBonus;
    for (final g in _gear) {
      if (g.isEquipped) {
        final mult =
            g.slot == GearSlot.companion && companionBondLevel(g.templateId) >= 5
                ? 1.08
                : 1.0;
        sum += (g.hp * mult).round();
      }
    }
    return sum;
  }

  // ── Equipped Gear Bonus Perks (Epic / Legendary) ──────────────────────────
  int get equippedPerkCritBonus {
    var sum = 0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.critBonusFor(g.rarity);
      }
    }
    return sum;
  }

  double get equippedPerkDefPct {
    var sum = 0.0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.defPctFor(g.rarity);
      }
    }
    return sum;
  }

  double get equippedPerkBossDmgBonus {
    var sum = 0.0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.bossDmgBonusFor(g.rarity);
      }
    }
    return sum;
  }

  double get equippedPerkLifesteal {
    var sum = 0.0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.lifestealFor(g.rarity);
      }
    }
    return sum;
  }

  double get equippedPerkShardBonus {
    var sum = 0.0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.shardBonusFor(g.rarity);
      }
    }
    return sum;
  }

  double get equippedPerkSkillDmgBonus {
    var sum = 0.0;
    for (final g in _gear) {
      if (g.isEquipped && g.perk != null) {
        sum += g.perk!.skillDmgBonusFor(g.rarity);
      }
    }
    return sum;
  }

  int get _prePerkTotalDef {
    var sum = baseDef + passiveDefBonus + setDefBonus;
    for (final g in _gear) {
      if (g.isEquipped) {
        final mult =
            g.slot == GearSlot.companion && companionBondLevel(g.templateId) >= 5
                ? 1.08
                : 1.0;
        sum += (g.def * mult).round();
      }
    }
    return sum;
  }

  int get equippedPerkDefBonus {
    var sum = 0;
    final preDef = _prePerkTotalDef;
    for (final g in _gear) {
      if (g.isEquipped && g.perk == GearPerk.ironPetal) {
        sum += (preDef * g.perk!.defPctFor(g.rarity)).round();
      }
    }
    return sum;
  }

  int get totalDef => _prePerkTotalDef + equippedPerkDefBonus;

  int get totalCrit {
    var sum = baseCrit + setCritBonus + equippedPerkCritBonus;
    for (final g in _gear) {
      if (g.isEquipped) sum += g.crit;
    }
    if (activeCompanionSupport == CompanionSupportType.crit) {
      sum += 5;
    }
    return sum.clamp(0, 85);
  }

  int get totalPower =>
      ((totalAtk * 2.5) + (totalHp * 0.35) + (totalDef * 2.0) + (totalCrit * 2.5))
          .round();

  /// Transparent full stat breakdown matching [totalAtk], [totalHp],
  /// [totalDef], [totalCrit], and [totalPower] 1:1 for the "show full" modal.
  HeroStatBreakdown get statBreakdown {
    final rawAtk = 14 + (_level - 1) * 4;
    final rawHp = 110 + (_level - 1) * 22;
    final rawDef = 5 + (_level - 1) * 2;
    final rawCrit = 6 + ((_level - 1) ~/ 2);

    final baseRow = StatContributionRow(
      label: 'base hero (lv. $_level)',
      atk: rawAtk,
      hp: rawHp,
      def: rawDef,
      crit: rawCrit,
      spriteId: 'hero',
    );

    StatContributionRow? jobRow;
    if (_heroJob != null) {
      final jobAtk = baseAtk - rawAtk;
      final jobHp = baseHp - rawHp;
      final jobDef = baseDef - rawDef;
      final jobCrit = baseCrit - rawCrit;
      final tierNote = jobTier >= 2 && _jobBranch != null
          ? _jobBranch!.bonusSummaryForTier(jobTier)
          : _heroJob!.passiveSummary;
      jobRow = StatContributionRow(
        label: activeJobTierBadge,
        subtitle: tierNote,
        atk: jobAtk,
        hp: jobHp,
        def: jobDef,
        crit: jobCrit,
        spriteId: 'job_scroll',
      );
    }

    final gearRows = <StatContributionRow>[];
    for (final slot in GearSlot.values) {
      final g = equippedBySlot[slot];
      if (g == null) continue;
      final bondLv =
          slot == GearSlot.companion ? companionBondLevel(g.templateId) : 0;
      final hasBondBoost = slot == GearSlot.companion && bondLv >= 5;
      final mult = hasBondBoost ? 1.08 : 1.0;
      final ratingPart = g.rating > 1 ? ' ${g.ratingLabel}' : '';
      final bondPart = hasBondBoost ? ' · bond lv.$bondLv (+8%)' : '';
      final perkPart = g.perk != null ? ' · ${g.perkSummary}' : '';
      gearRows.add(
        StatContributionRow(
          label: '${g.name} +${g.level}$ratingPart',
          subtitle: '${slot.label} · ${g.rarity.label}$bondPart$perkPart',
          atk: (g.atk * mult).round(),
          hp: (g.hp * mult).round(),
          def: (g.def * mult).round(),
          crit: g.crit,
          spriteId: g.templateId,
          rarity: g.rarity,
          slot: slot,
        ),
      );
    }

    final setBonusRows = activeSetBonuses
        .map(
          (b) => StatContributionRow(
            label: '${b.setDef.name} set (${b.equippedCount}pc)',
            atk: b.atkBonus,
            hp: b.hpBonus,
            def: b.defBonus,
            crit: b.critBonus,
            spriteId: 'star_prism',
          ),
        )
        .toList();

    final passiveRows = <StatContributionRow>[];
    if (passiveBonusCount > 0) {
      passiveRows.add(
        StatContributionRow(
          label: 'herbarium & badges',
          subtitle:
              '$_unlockedSpeciesBonusCount species · $_unlockedBadgeBonusCount badges',
          atk: passiveAtkBonus,
          hp: passiveHpBonus,
          def: passiveDefBonus,
          spriteId: 'fertilizer',
        ),
      );
    }
    if (activeCompanionSupport != null && equippedCompanion != null) {
      final support = activeCompanionSupport!;
      passiveRows.add(
        StatContributionRow(
          label: '${equippedCompanion!.name} bond lv.$activeCompanionBondLevel',
          crit: support == CompanionSupportType.crit ? 5 : 0,
          note: support == CompanionSupportType.crit ? null : support.label,
          spriteId: equippedCompanion!.templateId,
        ),
      );
    }
    for (final g in _gear) {
      if (!g.isEquipped || g.perk == null) continue;
      final perk = g.perk!;
      final critVal = perk.critBonusFor(g.rarity);
      final defVal = perk == GearPerk.ironPetal
          ? (_prePerkTotalDef * perk.defPctFor(g.rarity)).round()
          : 0;
      passiveRows.add(
        StatContributionRow(
          label: 'perk · ${perk.label}',
          subtitle: g.name,
          def: defVal,
          crit: critVal,
          note: (critVal == 0 && defVal == 0)
              ? perk.effectLabelFor(g.rarity)
              : null,
          spriteId: 'star_prism',
        ),
      );
    }

    var rawCritTotal = baseCrit + setCritBonus + equippedPerkCritBonus;
    for (final g in _gear) {
      if (g.isEquipped) rawCritTotal += g.crit;
    }
    if (activeCompanionSupport == CompanionSupportType.crit) {
      rawCritTotal += 5;
    }

    return HeroStatBreakdown(
      baseRow: baseRow,
      jobRow: jobRow,
      gearRows: gearRows,
      setBonusRows: setBonusRows,
      passiveRows: passiveRows,
      totalAtk: totalAtk,
      totalHp: totalHp,
      totalDef: totalDef,
      totalCrit: totalCrit,
      rawCritBeforeCap: rawCritTotal,
      totalPower: totalPower,
    );
  }

  void updatePassiveBonuses({
    required int unlockedSpeciesCount,
    required int unlockedBadgesCount,
  }) {
    if (_unlockedSpeciesBonusCount == unlockedSpeciesCount &&
        _unlockedBadgeBonusCount == unlockedBadgesCount) {
      return;
    }
    _unlockedSpeciesBonusCount = unlockedSpeciesCount;
    _unlockedBadgeBonusCount = unlockedBadgesCount;
    notifyListeners();
  }

  Future<void> grantStarShards(int amount) async {
    if (amount <= 0) return;
    _starShards += amount;
    await _savePrefs();
    notifyListeners();
  }

  Future<void> grantStarPrisms(int amount) async {
    if (amount <= 0) return;
    _starPrisms += amount;
    await _savePrefs();
    notifyListeners();
  }

  Future<void> grantFlowerTreats(int amount) async {
    if (amount <= 0) return;
    _flowerTreats += amount;
    await _savePrefs();
    notifyListeners();
  }

  bool _grantCompanionBondExp(String templateId, int amount) {
    if (amount <= 0) return false;
    var lv = companionBondLevel(templateId);
    if (lv >= kMaxCompanionBondLevel) return false;
    var exp = companionBondExp(templateId) + amount;
    var leveledUp = false;
    while (lv < kMaxCompanionBondLevel && exp >= bondExpNeededForLevel(lv)) {
      exp -= bondExpNeededForLevel(lv);
      lv += 1;
      leveledUp = true;
    }
    if (lv >= kMaxCompanionBondLevel) exp = 0;
    _companionBondLevels[templateId] = lv;
    _companionBondExp[templateId] = exp;
    return leveledUp;
  }

  Future<({bool fed, bool leveledUp, int newLevel})> feedCompanionTreat(
    String templateId,
  ) async {
    if (_flowerTreats <= 0) {
      return (
        fed: false,
        leveledUp: false,
        newLevel: companionBondLevel(templateId),
      );
    }
    if (companionBondLevel(templateId) >= kMaxCompanionBondLevel) {
      return (fed: false, leveledUp: false, newLevel: kMaxCompanionBondLevel);
    }
    _flowerTreats -= 1;
    final leveled = _grantCompanionBondExp(templateId, flowerTreatBondExp);
    await _savePrefs();
    notifyListeners();
    return (
      fed: true,
      leveledUp: leveled,
      newLevel: companionBondLevel(templateId),
    );
  }

  Future<bool> grantBonusExp(int amount) async {
    if (amount <= 0) return false;
    final leveledUp = _grantExp(amount);
    await _savePrefs();
    notifyListeners();
    return leveledUp;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _exp = prefs.getInt(_kExp) ?? 0;
    _level = prefs.getInt(_kLevel) ?? 1;
    _starShards = prefs.getInt(_kStarShards) ?? 0;
    _starPrisms = prefs.getInt(_kStarPrisms) ?? 0;
    _dungeonKeys = prefs.getInt(_kDungeonKeys) ?? 3;
    _raidKeys = prefs.getInt(_kRaidKeys) ?? 1;
    _highestStage = prefs.getInt(_kHighestStage) ?? 0;
    final savedDungeonWeek = prefs.getString(_kWeeklyDungeonWeek);
    if (savedDungeonWeek != null && savedDungeonWeek.isNotEmpty) {
      _weeklyDungeonWeek = savedDungeonWeek;
      _weeklyDungeonStage = prefs.getInt(_kWeeklyDungeonStage) ?? 0;
      _weeklyDungeonAttempts = prefs.getInt(_kWeeklyDungeonAttempts) ?? 0;
    } else {
      // One-time migration from legacy daily dungeon keys into weekly cycle.
      _weeklyDungeonWeek = _currentWeekKey;
      _weeklyDungeonStage = prefs.getInt(_kDailyDungeonStage) ?? 0;
      _weeklyDungeonAttempts = 0;
    }
    _weeklyClearedStages = {};
    final rawCleared = prefs.getString(_kWeeklyClearedStages);
    if (rawCleared != null && rawCleared.isNotEmpty) {
      try {
        final list = jsonDecode(rawCleared) as List<dynamic>;
        _weeklyClearedStages =
            list.map((e) => (e as num).toInt()).where((s) => s > 0).toSet();
      } catch (_) {}
    } else if (_weeklyDungeonStage > 0) {
      _weeklyClearedStages = {
        for (var s = 1; s <= _weeklyDungeonStage; s++) s,
      };
    }
    _weeklyPowerSnapshot = prefs.getInt(_kWeeklyPowerSnapshot) ?? 0;
    _weeklyRollSeed = prefs.getInt(_kWeeklyRollSeed) ?? 0;
    _tasksSinceDungeonKey = prefs.getInt(_kTasksSinceDungeonKey) ?? 0;
    _weeklyBossId = prefs.getString(_kWeeklyBossId) ?? kWeeklyRaidBoss.id;
    final savedWeeklyBossHp = prefs.getInt(_kWeeklyBossHp);
    _weeklyBossHp = savedWeeklyBossHp ?? kWeeklyRaidBoss.maxHp;
    _weeklyBossDefeats = prefs.getInt(_kWeeklyBossDefeats) ?? 0;
    final savedRaidWeek = prefs.getString(_kWeeklyRaidWeek);
    if (savedRaidWeek != null && savedRaidWeek.isNotEmpty) {
      _weeklyRaidWeek = savedRaidWeek;
      _weeklyRaidAttempts = prefs.getInt(_kWeeklyRaidAttempts) ?? 0;
      _weeklyRaidClears = prefs.getInt(_kWeeklyRaidClears) ?? 0;
    } else {
      _weeklyRaidWeek = _currentWeekKey;
      _weeklyRaidAttempts = 0;
      _weeklyRaidClears = 0;
    }
    _heroJob = HeroJob.tryFromString(prefs.getString(_kHeroJob));
    _jobBranch = HeroJobBranch.tryFromString(prefs.getString(_kJobBranch));
    _jobTier = prefs.getInt(_kJobTier) ?? (_heroJob != null ? 1 : 0);
    if (_heroJob == null) {
      _jobBranch = null;
      _jobTier = 0;
    } else {
      if (_jobTier < 1) _jobTier = 1;
      if (_jobBranch != null && _jobBranch!.parentJob != _heroJob) {
        _jobBranch = null;
        _jobTier = 1;
      }
      if (_jobTier >= 2 && _jobBranch == null) {
        _jobTier = 1;
      }
    }
    _jobScrolls = prefs.getInt(_kJobScrolls) ?? 0;
    _jobFreeRerollUsed = prefs.getBool(_kJobFreeRerollUsed) ?? false;
    _flowerTreats = prefs.getInt(_kFlowerTreats) ?? 0;
    _towerFloor = prefs.getInt(_kTowerFloor) ?? 0;
    _towerBestFloor = prefs.getInt(_kTowerBestFloor) ?? 0;
    _towerMonth = prefs.getString(_kTowerMonth) ?? '';
    _towerAttemptsUsed = prefs.getInt(_kTowerAttemptsUsed) ?? 0;
    _towerAttemptsDate = prefs.getString(_kTowerAttemptsDate) ?? '';
    _towerWeeklyAttemptsUsed = prefs.getInt(_kTowerWeeklyAttemptsUsed) ?? 0;
    _towerWeeklyAttemptsWeek =
        prefs.getString(_kTowerWeeklyAttemptsWeek) ?? '';
    _syncTowerCycles();

    _shopPurchaseDate = prefs.getString(_kShopPurchaseDate) ?? '';
    _shopDailyPurchases = {};
    final rawShopPurchases = prefs.getString(_kShopDailyPurchases);
    if (rawShopPurchases != null && rawShopPurchases.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawShopPurchases) as Map<String, dynamic>;
        _shopDailyPurchases = decoded.map(
          (k, v) => MapEntry(k, (v as num).toInt()),
        );
      } catch (_) {}
    }
    _syncShopDailyCycle();

    _companionBondLevels = {};
    _companionBondExp = {};
    final rawBonds = prefs.getString(_kCompanionBonds);
    if (rawBonds != null && rawBonds.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBonds) as Map<String, dynamic>;
        final lvMap = decoded['levels'] as Map<String, dynamic>? ?? {};
        final expMap = decoded['exp'] as Map<String, dynamic>? ?? {};
        _companionBondLevels = lvMap.map(
          (k, v) => MapEntry(k, (v as num).toInt().clamp(1, kMaxCompanionBondLevel)),
        );
        _companionBondExp = expMap.map(
          (k, v) => MapEntry(k, (v as num).toInt()),
        );
      } catch (_) {}
    }

    _activeExpeditions = [];
    final rawExpeditions = prefs.getString(_kActiveExpeditions);
    if (rawExpeditions != null && rawExpeditions.isNotEmpty) {
      try {
        final list = jsonDecode(rawExpeditions) as List<dynamic>;
        _activeExpeditions = list
            .map(
              (e) => ActiveExpedition.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .where((e) => e.id.isNotEmpty && e.companionGearId.isNotEmpty)
            .toList();
      } catch (_) {}
    }

    _gear = _loadGearOverride != null
        ? List<RpgGear>.from(await _loadGearOverride())
        : (await (await _db.database).query(
            'rpg_gear',
            orderBy: 'obtained_at DESC',
          ))
            .map(RpgGear.fromMap)
            .toList();

    // Sync weekly cycles after gear & job are loaded so the weekly hero power
    // snapshot accurately reflects totalPower on week rollover or first run.
    _syncWeeklyDungeonCycle();
    _syncWeeklyRaidCycle();
    _ensureWeeklyRollInitialized();
    final raidMaxHp = _buildWeeklyRaidBoss().maxHp;
    if (savedWeeklyBossHp == null ||
        _weeklyBossHp <= 0 ||
        _weeklyBossHp > raidMaxHp) {
      _weeklyBossHp = raidMaxHp;
    }

    _loadDailyBountiesFromPrefs(prefs);
    notifyListeners();
  }

  String get _todayDateKey {
    final now = _now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static const _easyBountyPool = [
    (
      id: 'bounty_journal',
      title: 'write 1 daets entry',
      type: BountyType.journalEntry,
      target: 1,
      exp: 22,
      shards: 16,
    ),
    (
      id: 'bounty_plant',
      title: 'water your plant',
      type: BountyType.waterPlant,
      target: 1,
      exp: 20,
      shards: 15,
    ),
    (
      id: 'bounty_expense',
      title: 'log 1 expense entry',
      type: BountyType.logExpense,
      target: 1,
      exp: 22,
      shards: 16,
    ),
    (
      id: 'bounty_media',
      title: 'log or update 1 media review',
      type: BountyType.logMediaReview,
      target: 1,
      exp: 24,
      shards: 18,
    ),
  ];

  static const _mediumBountyPool = [
    (
      id: 'bounty_media_daet',
      title: 'post a daets with photo, song, or vn',
      type: BountyType.mediaDaet,
      target: 1,
      exp: 30,
      shards: 22,
    ),
    (
      id: 'bounty_todos',
      title: 'complete 3 to-dos',
      type: BountyType.completeTodo,
      target: 3,
      exp: 34,
      shards: 26,
    ),
    (
      id: 'bounty_habit',
      title: 'check off 3 habits',
      type: BountyType.completeHabit,
      target: 3,
      exp: 34,
      shards: 26,
    ),
    (
      id: 'bounty_garden_item',
      title: 'use 1 fertilizer ticket',
      type: BountyType.useGardenItem,
      target: 1,
      exp: 28,
      shards: 22,
    ),
    (
      id: 'bounty_upgrade_gear',
      title: 'upgrade or merge 1 gear',
      type: BountyType.upgradeOrMergeGear,
      target: 1,
      exp: 32,
      shards: 24,
    ),
  ];

  static const _hardBountyPool = [
    (
      id: 'bounty_battle',
      title: 'win 2 dungeon battles',
      type: BountyType.winBattle,
      target: 2,
      exp: 46,
      shards: 36,
    ),
    (
      id: 'bounty_raid',
      title: 'challenge the weekly raid boss',
      type: BountyType.challengeRaid,
      target: 1,
      exp: 50,
      shards: 40,
    ),
    (
      id: 'bounty_high_todo',
      title: 'clear a high-priority to-do',
      type: BountyType.clearHighPriorityTodo,
      target: 1,
      exp: 44,
      shards: 34,
    ),
    (
      id: 'bounty_hard_journal',
      title: 'write 2 daets entries',
      type: BountyType.journalEntry,
      target: 2,
      exp: 42,
      shards: 32,
    ),
    (
      id: 'bounty_hard_habits_all',
      title: 'check off all today\'s habits',
      type: BountyType.completeHabit,
      target: 3,
      exp: 46,
      shards: 36,
    ),
  ];

  static const _allBountyPools = [
    _easyBountyPool,
    _mediumBountyPool,
    _hardBountyPool,
  ];

  static int get totalBountyPoolCount =>
      _easyBountyPool.length + _mediumBountyPool.length + _hardBountyPool.length;

  bool get _hasUpgradeableOrMergeableGear {
    for (final g in _gear) {
      if (g.level < RpgGear.maxLevel && _starShards >= g.upgradeCostShards) {
        return true;
      }
      if (mergeableDuplicatesFor(g.id).isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  bool get _canChallengeRaidToday =>
      (_raidKeys > 0 || canCraftRaidKey) && canEnterWeeklyRaid;

  bool _isBountySpecEligible(String id) => switch (id) {
    'bounty_high_todo' => _bountyContext.pendingHighPriorityTodosCount > 0,
    'bounty_todos' => _bountyContext.pendingTodosCount > 0,
    'bounty_habit' => _bountyContext.scheduledHabitsTodayCount > 0,
    'bounty_garden_item' => _bountyContext.fertilizerTicketsCount > 0,
    'bounty_upgrade_gear' => _hasUpgradeableOrMergeableGear,
    'bounty_battle' => weeklyDungeonAttemptsRemaining >= 2,
    'bounty_raid' => _canChallengeRaidToday,
    'bounty_hard_habits_all' => _bountyContext.scheduledHabitsTodayCount >= 3,
    _ => true,
  };

  int _resolveDynamicTarget(String id, int baseTarget) => switch (id) {
    'bounty_todos' => math.min(3, math.max(1, _bountyContext.pendingTodosCount)),
    'bounty_habit' =>
      math.min(3, math.max(1, _bountyContext.scheduledHabitsTodayCount)),
    'bounty_hard_habits_all' =>
      math.max(3, _bountyContext.scheduledHabitsTodayCount),
    _ => baseTarget,
  };

  String _resolveBountyTitle(String id, String baseTitle, int target) =>
      switch (id) {
        'bounty_todos' =>
          target == 1 ? 'complete 1 to-do' : 'complete $target to-dos',
        'bounty_habit' =>
          target == 1 ? 'check off 1 habit' : 'check off $target habits',
        _ => baseTitle,
      };

  ({
    String id,
    String title,
    BountyType type,
    int target,
    int exp,
    int shards,
  })?
  _findBountySpec(String id) {
    for (final pool in _allBountyPools) {
      for (final spec in pool) {
        if (spec.id == id) return spec;
      }
    }
    return null;
  }

  int _tierIndexForBountyId(String id) {
    for (var i = 0; i < _allBountyPools.length; i++) {
      if (_allBountyPools[i].any((s) => s.id == id)) return i;
    }
    return 0;
  }

  void _loadDailyBountiesFromPrefs(SharedPreferences prefs) {
    final today = _todayDateKey;
    final savedDate = prefs.getString(_kBountyDate);
    if (savedDate == today) {
      _bountyDate = today;
      final raw = prefs.getString(_kBountyState);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          final prog = decoded['progress'] as Map<String, dynamic>? ?? {};
          final claimed = decoded['claimed'] as List<dynamic>? ?? [];
          final assignedRaw = decoded['assigned'] as List<dynamic>? ?? [];
          _bountyProgress = prog.map((k, v) => MapEntry(k, (v as num).toInt()));
          _bountyClaimed = claimed.map((e) => e.toString()).toSet();
          _bountyRerolled = decoded['rerolled'] == true;
          _bountyAssigned = assignedRaw
              .whereType<Map<String, dynamic>>()
              .map(
                (m) => (
                  id: (m['id'] ?? '').toString(),
                  target: (m['target'] as num?)?.toInt() ?? 1,
                ),
              )
              .where((a) => _findBountySpec(a.id) != null)
              .toList();
          return;
        } catch (_) {}
      }
    }
    _bountyDate = today;
    _bountyProgress = {};
    _bountyClaimed = {};
    _bountyAssigned = [];
    _bountyRerolled = false;
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kExp, _exp);
    await prefs.setInt(_kLevel, _level);
    await prefs.setInt(_kStarShards, _starShards);
    await prefs.setInt(_kStarPrisms, _starPrisms);
    await prefs.setInt(_kDungeonKeys, _dungeonKeys);
    await prefs.setInt(_kRaidKeys, _raidKeys);
    await prefs.setInt(_kHighestStage, _highestStage);
    await prefs.setInt(_kWeeklyDungeonStage, _weeklyDungeonStage);
    await prefs.setString(_kWeeklyDungeonWeek, _weeklyDungeonWeek);
    await prefs.setInt(_kWeeklyDungeonAttempts, _weeklyDungeonAttempts);
    await prefs.setString(
      _kWeeklyClearedStages,
      jsonEncode(_weeklyClearedStages.toList()),
    );
    await prefs.setInt(_kWeeklyPowerSnapshot, _weeklyPowerSnapshot);
    await prefs.setInt(_kWeeklyRollSeed, _weeklyRollSeed);
    await prefs.setInt(_kTasksSinceDungeonKey, _tasksSinceDungeonKey);
    await prefs.setString(_kWeeklyBossId, _weeklyBossId);
    await prefs.setInt(_kWeeklyBossHp, _weeklyBossHp);
    await prefs.setInt(_kWeeklyBossDefeats, _weeklyBossDefeats);
    await prefs.setString(_kWeeklyRaidWeek, _weeklyRaidWeek);
    await prefs.setInt(_kWeeklyRaidAttempts, _weeklyRaidAttempts);
    await prefs.setInt(_kWeeklyRaidClears, _weeklyRaidClears);
    if (_heroJob != null) {
      await prefs.setString(_kHeroJob, _heroJob!.name);
    } else {
      await prefs.remove(_kHeroJob);
    }
    if (_jobBranch != null) {
      await prefs.setString(_kJobBranch, _jobBranch!.name);
    } else {
      await prefs.remove(_kJobBranch);
    }
    await prefs.setInt(_kJobTier, _jobTier);
    await prefs.setInt(_kJobScrolls, _jobScrolls);
    await prefs.setBool(_kJobFreeRerollUsed, _jobFreeRerollUsed);
    await prefs.setInt(_kFlowerTreats, _flowerTreats);
    await prefs.setString(
      _kCompanionBonds,
      jsonEncode({
        'levels': _companionBondLevels,
        'exp': _companionBondExp,
      }),
    );
    await prefs.setInt(_kTowerFloor, _towerFloor);
    await prefs.setInt(_kTowerBestFloor, _towerBestFloor);
    await prefs.setString(_kTowerMonth, _towerMonth);
    await prefs.setInt(_kTowerAttemptsUsed, _towerAttemptsUsed);
    await prefs.setString(_kTowerAttemptsDate, _towerAttemptsDate);
    await prefs.setInt(_kTowerWeeklyAttemptsUsed, _towerWeeklyAttemptsUsed);
    await prefs.setString(
      _kTowerWeeklyAttemptsWeek,
      _towerWeeklyAttemptsWeek,
    );
    await prefs.setString(_kShopPurchaseDate, _shopPurchaseDate);
    await prefs.setString(
      _kShopDailyPurchases,
      jsonEncode(_shopDailyPurchases),
    );
    await prefs.setString(
      _kActiveExpeditions,
      jsonEncode(_activeExpeditions.map((e) => e.toJson()).toList()),
    );
  }

  bool _grantExp(int amount) {
    _exp += amount;
    var leveledUp = false;
    while (_exp >= expToNextLevel) {
      _exp -= expToNextLevel;
      _level += 1;
      leveledUp = true;
    }
    return leveledUp;
  }

  Future<bool> _hasClaim(String claimKey) async {
    if (_hasClaimOverride != null) return _hasClaimOverride(claimKey);
    final db = await _db.database;
    final rows = await db.query(
      'rpg_reward_claims',
      where: 'claim_key = ?',
      whereArgs: [claimKey],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> _recordClaim(String claimKey) async {
    if (_insertClaimOverride != null) {
      await _insertClaimOverride(claimKey);
      return;
    }
    final db = await _db.database;
    await db.insert(
      'rpg_reward_claims',
      {
        'claim_key': claimKey,
        'claimed_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> _insertGearItem(RpgGear item) async {
    if (_insertGearOverride != null) {
      await _insertGearOverride(item);
    } else {
      final db = await _db.database;
      await db.insert('rpg_gear', item.toMap());
    }
    _gear.insert(0, item);
  }

  Future<void> _updateGearItem(RpgGear item) async {
    if (_updateGearOverride != null) {
      await _updateGearOverride(item);
    } else {
      final db = await _db.database;
      await db.update(
        'rpg_gear',
        item.toMap(),
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
    final idx = _gear.indexWhere((g) => g.id == item.id);
    if (idx >= 0) _gear[idx] = item;
  }

  Future<void> _deleteGearItem(String id) async {
    if (_deleteGearOverride != null) {
      await _deleteGearOverride(id);
    } else {
      final db = await _db.database;
      await db.delete('rpg_gear', where: 'id = ?', whereArgs: [id]);
    }
    _gear.removeWhere((g) => g.id == id);
  }

  /// Anti-exploit guarded reward roll for completing a To-Do or Habit.
  Future<RpgRewardResult> claimTaskReward(String claimKey) async {
    if (await _hasClaim(claimKey)) {
      return const RpgRewardResult(claimed: false);
    }
    await _recordClaim(claimKey);

    final leveledUp = _grantExp(taskRewardExp);
    final shardMult = _heroJob == HeroJob.cloverRanger
        ? (jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
            ? switch (jobTier) {
                >= 4 => 1.50,
                3 => 1.35,
                _ => 1.20,
              }
            : 1.10)
        : 1.0;
    final perkShardMult = 1.0 + equippedPerkShardBonus;
    final totalShardMult = shardMult * perkShardMult;
    final shardGain = totalShardMult > 1.0
        ? math.max(
            taskRewardShards + 1,
            (taskRewardShards * totalShardMult).round(),
          )
        : taskRewardShards;
    _starShards += shardGain;
    if (equippedCompanion != null) {
      _grantCompanionBondExp(equippedCompanion!.templateId, 6);
    }

    var dungeonKeysGained = 0;
    if (_dungeonKeys < maxDungeonKeys) {
      final hitRoll = _random.nextDouble() < taskDungeonKeyDropChance;
      final hitPity = _tasksSinceDungeonKey + 1 >= dungeonKeyPityThreshold;
      if (hitRoll || hitPity) {
        _dungeonKeys += 1;
        dungeonKeysGained = 1;
        _tasksSinceDungeonKey = 0;
      } else {
        _tasksSinceDungeonKey += 1;
      }
    }

    var raidKeysGained = 0;
    if (_random.nextDouble() < taskRaidKeyDropChance &&
        _raidKeys < maxRaidKeys) {
      _raidKeys += 1;
      raidKeysGained = 1;
    }

    RpgGear? dropped;
    final gearDropChance = _heroJob == HeroJob.cloverRanger
        ? taskGearDropChance * shardMult
        : taskGearDropChance;
    if (_random.nextDouble() < gearDropChance) {
      dropped = _generateRandomGear();
      await _insertGearItem(dropped);
    }

    await _savePrefs();
    notifyListeners();

    return RpgRewardResult(
      claimed: true,
      expGained: taskRewardExp,
      shardsGained: shardGain,
      dungeonKeysGained: dungeonKeysGained,
      raidKeysGained: raidKeysGained,
      leveledUp: leveledUp,
      droppedGear: dropped,
    );
  }

  GearTemplate _pickTemplateFromPool(List<GearTemplate> pool) {
    if (_heroJob != null) {
      final compatible =
          pool.where((t) => t.isCompatibleWith(_heroJob)).toList();
      if (compatible.isNotEmpty &&
          compatible.length < pool.length &&
          _random.nextDouble() < jobSmartLootBias) {
        return compatible[_random.nextInt(compatible.length)];
      }
    }
    return pool[_random.nextInt(pool.length)];
  }

  RpgGear _generateRandomGear({
    GearRarity? minRarity,
    List<GearSlot>? allowedSlots,
  }) {
    final rarity = _rollRarity(minRarity: minRarity);
    final pool = (allowedSlots != null && allowedSlots.isNotEmpty)
        ? kNormalGearTemplates
            .where((t) => allowedSlots.contains(t.slot))
            .toList()
        : kNormalGearTemplates;
    final effectivePool = pool.isNotEmpty ? pool : kNormalGearTemplates;
    final template = _pickTemplateFromPool(effectivePool);
    return _instantiateTemplate(template, rarity);
  }

  GearPerk _rollGearPerk({GearPerk? exclude}) {
    final pool = exclude == null
        ? GearPerk.values
        : GearPerk.values.where((p) => p != exclude).toList();
    return pool[_random.nextInt(pool.length)];
  }

  RpgGear _instantiateTemplate(
    GearTemplate template,
    GearRarity rarity, {
    int level = 1,
    int rating = 1,
    String? perkId,
    bool isEquipped = false,
  }) {
    final mult = rarity.statMultiplier;
    final resolvedPerkId =
        (rarity == GearRarity.epic || rarity == GearRarity.legendary)
            ? (perkId ?? _rollGearPerk().name)
            : null;
    var item = RpgGear(
      id: _uuid.v4(),
      templateId: template.templateId,
      name: template.name,
      slot: template.slot,
      rarity: rarity,
      level: 1,
      rating: rating,
      atk: (template.baseAtk * mult).round(),
      hp: (template.baseHp * mult).round(),
      def: (template.baseDef * mult).round(),
      crit: (template.baseCrit * (1 + (rarity.index * 0.35))).round(),
      perkId: resolvedPerkId,
      isEquipped: isEquipped,
      obtainedAt: DateTime.now(),
    );
    for (var lv = 1; lv < level; lv++) {
      item = previewNextUpgrade(item);
    }
    return item;
  }

  GearRarity _rollRarity({GearRarity? minRarity}) {
    // Hard Mode Pool: C 64%, U 23%, R 9%, E 3.2%, L 0.8% (per 1000)
    final roll = _random.nextInt(1000);
    GearRarity rolled;
    if (roll < 640) {
      rolled = GearRarity.common;
    } else if (roll < 870) {
      rolled = GearRarity.uncommon;
    } else if (roll < 960) {
      rolled = GearRarity.rare;
    } else if (roll < 992) {
      rolled = GearRarity.epic;
    } else {
      rolled = GearRarity.legendary;
    }

    if (minRarity != null && rolled.index < minRarity.index) {
      return minRarity;
    }
    return rolled;
  }

  void _notify() => notifyListeners();
}
