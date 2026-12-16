import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/rpg_models.dart';

export '../models/rpg_models.dart';

class RpgRewardResult {
  const RpgRewardResult({
    required this.claimed,
    this.expGained = 0,
    this.shardsGained = 0,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.starPrismsGained = 0,
    this.leveledUp = false,
    this.droppedGear,
  });

  final bool claimed;
  final int expGained;
  final int shardsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int starPrismsGained;
  final bool leveledUp;
  final RpgGear? droppedGear;
}

class BattleTurnLog {
  const BattleTurnLog({
    required this.turn,
    required this.actorIsHero,
    required this.damage,
    required this.isCrit,
    required this.heroHpAfter,
    required this.bossHpAfter,
    required this.message,
  });

  final int turn;
  final bool actorIsHero;
  final int damage;
  final bool isCrit;
  final int heroHpAfter;
  final int bossHpAfter;
  final String message;
}

class BossBattleResult {
  const BossBattleResult({
    required this.boss,
    required this.victory,
    required this.heroMaxHp,
    required this.bossInitialHp,
    required this.heroRemainingHp,
    required this.bossRemainingHp,
    required this.totalDamageDealt,
    required this.turns,
    required this.expGained,
    required this.shardsGained,
    required this.fertilizerTicketsGained,
    this.starPrismsGained = 0,
    this.jobScrollsGained = 0,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.flowerTreatsGained = 0,
    this.isTowerBattle = false,
    this.towerFloorCleared = 0,
    this.droppedGear,
    this.leveledUp = false,
  });

  final BossDefinition boss;
  final bool victory;
  final int heroMaxHp;
  final int bossInitialHp;
  final int heroRemainingHp;
  final int bossRemainingHp;
  final int totalDamageDealt;
  final List<BattleTurnLog> turns;
  final int expGained;
  final int shardsGained;
  final int fertilizerTicketsGained;
  final int starPrismsGained;
  final int jobScrollsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int flowerTreatsGained;
  final bool isTowerBattle;
  final int towerFloorCleared;
  final RpgGear? droppedGear;
  final bool leveledUp;
}

class ShopPurchaseResult {
  const ShopPurchaseResult({
    required this.success,
    required this.message,
    this.droppedGear,
    this.expGained = 0,
    this.leveledUp = false,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.fertilizerTicketsGained = 0,
    this.starPrismsGained = 0,
    this.jobScrollsGained = 0,
  });

  final bool success;
  final String message;
  final RpgGear? droppedGear;
  final int expGained;
  final bool leveledUp;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int fertilizerTicketsGained;
  final int starPrismsGained;
  final int jobScrollsGained;
}

class MergeResult {
  const MergeResult({
    required this.success,
    required this.message,
    this.mergedGear,
    this.shardsSpent = 0,
  });

  final bool success;
  final String message;
  final RpgGear? mergedGear;
  final int shardsSpent;
}

class FusionResult {
  const FusionResult({
    required this.success,
    required this.message,
    this.resultGear,
    this.shardsSpent = 0,
    this.prismsSpent = 0,
  });

  final bool success;
  final String message;
  final RpgGear? resultGear;
  final int shardsSpent;
  final int prismsSpent;
}

class JobRollResult {
  const JobRollResult({
    required this.success,
    required this.message,
    this.newJob,
    this.starterWeapon,
    this.unequippedCount = 0,
  });

  final bool success;
  final String message;
  final HeroJob? newJob;
  final RpgGear? starterWeapon;
  final int unequippedCount;
}

typedef LoadGearFn = Future<List<RpgGear>> Function();
typedef InsertGearFn = Future<void> Function(RpgGear gear);
typedef UpdateGearFn = Future<void> Function(RpgGear gear);
typedef DeleteGearFn = Future<void> Function(String id);
typedef HasClaimFn = Future<bool> Function(String claimKey);
typedef InsertClaimFn = Future<void> Function(String claimKey);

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
      _weeklyClearedStages = {};
      _weeklyPowerSnapshot = math.max(115, totalPower);
      _weeklyRollSeed = _seedForWeekKey(week);
    }
  }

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
  }

  int get towerFloor {
    _syncTowerCycles();
    return _towerFloor;
  }

  int get towerBestFloor => _towerBestFloor;

  int get towerAttemptsRemaining {
    _syncTowerCycles();
    return (maxDailyTowerAttempts - _towerAttemptsUsed)
        .clamp(0, maxDailyTowerAttempts);
  }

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
    } else {
      // One-time migration from legacy daily dungeon keys into weekly cycle.
      _weeklyDungeonWeek = _currentWeekKey;
      _weeklyDungeonStage = prefs.getInt(_kDailyDungeonStage) ?? 0;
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
    _syncTowerCycles();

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

  bool get _canChallengeRaidToday => _raidKeys > 0 || canCraftRaidKey;

  bool _isBountySpecEligible(String id) => switch (id) {
    'bounty_high_todo' => _bountyContext.pendingHighPriorityTodosCount > 0,
    'bounty_todos' => _bountyContext.pendingTodosCount > 0,
    'bounty_habit' => _bountyContext.scheduledHabitsTodayCount > 0,
    'bounty_garden_item' => _bountyContext.fertilizerTicketsCount > 0,
    'bounty_upgrade_gear' => _hasUpgradeableOrMergeableGear,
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

  Future<void> _saveBountyPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBountyDate, _todayDateKey);
    await prefs.setString(
      _kBountyState,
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
    final pool = _allBountyPools[tierIndex.clamp(0, _allBountyPools.length - 1)];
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
      notifyListeners();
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
    notifyListeners();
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
      notifyListeners();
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
    if (_dungeonKeys < maxDungeonKeys &&
        (isHardBounty || _random.nextDouble() < bountyDungeonKeyDropChance)) {
      _dungeonKeys += 1;
      dungeonKeysGained = 1;
    }

    var starPrisms = 0;
    if (_random.nextDouble() < bountyBonusItemChance) {
      starPrisms = 1;
      _starPrisms += 1;
    }

    await _savePrefs();
    await _saveBountyPrefs();
    notifyListeners();
    return RpgRewardResult(
      claimed: true,
      expGained: bounty.rewardExp,
      shardsGained: bounty.rewardShards,
      dungeonKeysGained: dungeonKeysGained,
      starPrismsGained: starPrisms,
      leveledUp: leveledUp,
    );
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

  Future<bool> equipGear(String gearId) async {
    final targetIdx = _gear.indexWhere((g) => g.id == gearId);
    if (targetIdx < 0) return false;
    final target = _gear[targetIdx];

    if (target.isEquipped) {
      await _updateGearItem(target.copyWith(isEquipped: false));
      notifyListeners();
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
    notifyListeners();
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
        message: 'reach lv. $jobUnlockLevel to unlock hero jobs',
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
    notifyListeners();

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
        message: 'roll a base job at lv. $jobUnlockLevel first',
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
      notifyListeners();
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
    notifyListeners();
    return (
      success: true,
      message:
          'awakened tier $targetTier: ${currentBranch.titleForTier(targetTier)}!',
      newTier: targetTier,
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Companion Expeditions (AFK Dispatch)
  // ───────────────────────────────────────────────────────────────────────────
  Future<({bool started, String message})> startExpedition({
    required String companionGearId,
    required String routeId,
  }) async {
    if (_activeExpeditions.length >= maxConcurrentExpeditions) {
      return (
        started: false,
        message: 'max $maxConcurrentExpeditions active expeditions at once',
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
    notifyListeners();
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
    notifyListeners();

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
    notifyListeners();
    return true;
  }

  /// Reforges an off-class weapon or armor into a same-slot piece compatible
  /// with the active [heroJob], preserving rarity, level, and star rating.
  Future<FusionResult> reforgeGearForJob(String gearId) async {
    final job = _heroJob;
    if (job == null) {
      return const FusionResult(
        success: false,
        message: 'unlock a hero job at lv. $jobUnlockLevel first',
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
    if (_starPrisms < reforgeJobPrismCost) {
      return const FusionResult(
        success: false,
        message: 'need $reforgeJobPrismCost star prism to reforge',
      );
    }
    if (_starShards < reforgeJobShardCost) {
      return const FusionResult(
        success: false,
        message: 'need $reforgeJobShardCost star shards to reforge',
      );
    }

    final slotTemplates = kGearTemplates
        .where(
          (t) =>
              t.slot == item.slot &&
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

    _starPrisms -= reforgeJobPrismCost;
    _starShards -= reforgeJobShardCost;
    await _updateGearItem(reforged);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    notifyListeners();

    return FusionResult(
      success: true,
      message: 'reforged into [${reforged.rarity.label}] ${reforged.name}!',
      resultGear: reforged,
      shardsSpent: reforgeJobShardCost,
      prismsSpent: reforgeJobPrismCost,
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
    notifyListeners();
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
    notifyListeners();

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
    notifyListeners();

    return FusionResult(
      success: true,
      message: 'fused [${fused.rarity.label}] ${fused.name} +${fused.level}!',
      resultGear: fused,
      shardsSpent: recipe.shardCost,
      prismsSpent: recipe.prismCost,
    );
  }

  /// Computes the resulting target gear when transferring `+Lv` from [source]
  /// to [target]. Tradeoff: source gear is consumed, costs [transferUpgradeShardCost]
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
    if (_starShards < transferUpgradeShardCost) {
      return const FusionResult(
        success: false,
        message: 'need $transferUpgradeShardCost star shards to transfer',
      );
    }

    _starShards -= transferUpgradeShardCost;
    final upgraded = previewTransferUpgrade(source, target);
    await _deleteGearItem(source.id);
    await _updateGearItem(upgraded);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    notifyListeners();

    return FusionResult(
      success: true,
      message: 'transferred +lv to ${upgraded.name} (+${upgraded.level})!',
      resultGear: upgraded,
      shardsSpent: transferUpgradeShardCost,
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
    notifyListeners();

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
    notifyListeners();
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
      notifyListeners();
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
    notifyListeners();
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

  RpgGear _generateGearWithRarity(GearRarity rarity, {GearSlot? slot}) {
    final normalPool = kNormalGearTemplates;
    final pool = slot == null
        ? normalPool
        : normalPool.where((t) => t.slot == slot).toList();
    final template = _pickTemplateFromPool(pool);
    return _instantiateTemplate(template, rarity);
  }

  Future<bool> craftRaidKeyFromDungeonKeys() async {
    if (!canCraftRaidKey) return false;
    _dungeonKeys -= dungeonKeysPerRaidKey;
    _raidKeys += 1;
    await _savePrefs();
    notifyListeners();
    return true;
  }

  Future<ShopPurchaseResult> buyShopItem(ShopItemType type) async {
    final def = kShopItems.firstWhere((item) => item.type == type);
    if (_starShards < def.costShards) {
      return ShopPurchaseResult(
        success: false,
        message: 'need ${def.costShards} star shards',
      );
    }
    if (type == ShopItemType.dungeonKey && _dungeonKeys >= maxDungeonKeys) {
      return const ShopPurchaseResult(
        success: false,
        message: 'dungeon keys are already full ($maxDungeonKeys/$maxDungeonKeys)',
      );
    }
    if (type == ShopItemType.raidKey && _raidKeys >= maxRaidKeys) {
      return const ShopPurchaseResult(
        success: false,
        message: 'raid keys are already full ($maxRaidKeys/$maxRaidKeys)',
      );
    }
    if (type == ShopItemType.jobScroll && !isJobUnlocked) {
      return const ShopPurchaseResult(
        success: false,
        message: 'reach lv. $jobUnlockLevel to unlock job scrolls',
      );
    }

    _starShards -= def.costShards;

    switch (type) {
      case ShopItemType.mysteryGearBox:
      case ShopItemType.royalStarChest:
        final gear = _generateGearWithRarity(_rollShopRarity(type));
        await _insertGearItem(gear);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.weaponCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          slot: GearSlot.weapon,
        );
        await _insertGearItem(gear);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.armorCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          slot: GearSlot.armor,
        );
        await _insertGearItem(gear);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.charmCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          slot: GearSlot.charm,
        );
        await _insertGearItem(gear);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.companionCrate:
        final gear = _generateGearWithRarity(
          _rollShopRarity(ShopItemType.mysteryGearBox),
          slot: GearSlot.companion,
        );
        await _insertGearItem(gear);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: 'opened [${gear.rarity.label}] ${gear.name}!',
          droppedGear: gear,
        );
      case ShopItemType.starPrism:
        _starPrisms += 1;
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 star prism',
          starPrismsGained: 1,
        );
      case ShopItemType.dungeonKey:
        _dungeonKeys = (_dungeonKeys + 1).clamp(0, maxDungeonKeys);
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 dungeon key',
          dungeonKeysGained: 1,
        );
      case ShopItemType.raidKey:
        _raidKeys = (_raidKeys + 1).clamp(0, maxRaidKeys);
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 raid key',
          raidKeysGained: 1,
        );
      case ShopItemType.fertilizerTicket:
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 garden fertilizer ticket',
          fertilizerTicketsGained: 1,
        );
      case ShopItemType.expPotion:
        const expAmount = 60;
        final leveledUp = _grantExp(expAmount);
        await _savePrefs();
        notifyListeners();
        return ShopPurchaseResult(
          success: true,
          message: leveledUp
              ? '+$expAmount exp · level up!'
              : '+$expAmount exp gained',
          expGained: expAmount,
          leveledUp: leveledUp,
        );
      case ShopItemType.jobScroll:
        _jobScrolls += 1;
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 job awakening scroll',
          jobScrollsGained: 1,
        );
    }
  }

  ({
    bool victory,
    int heroMaxHp,
    int bossInitialHp,
    int heroRemainingHp,
    int bossRemainingHp,
    int totalDamageDealt,
    List<BattleTurnLog> turns,
  }) _simulateCombat(
    BossDefinition boss, {
    required int bossInitialHp,
    required bool applyWeeklyModifier,
  }) {
    final mod = applyWeeklyModifier ? activeWeeklyModifier.type : null;
    final companionSupport = activeCompanionSupport;
    final heroMaxHp = mod == WeeklyModifierType.honeyBreeze
        ? (totalHp * 1.15).round()
        : totalHp;
    var heroHp = heroMaxHp;
    final effectiveBossInitialHp =
        mod == WeeklyModifierType.eclipseTrial && !boss.isWeeklyRaid
            ? (bossInitialHp * 1.10).round()
            : bossInitialHp;
    var bossHp = effectiveBossInitialHp;
    final logs = <BattleTurnLog>[];

    final skillCadence = mod == WeeklyModifierType.arcaneWeek ? 2 : 3;
    const maxTurns = 24;
    for (int turn = 1; turn <= maxTurns && heroHp > 0 && bossHp > 0; turn++) {
      // Hero turn
      final job = _heroJob;
      final isSkillTurn = job != null && turn % skillCadence == 0;
      var critMultiplier = job == HeroJob.petalBlade ? 1.75 : 1.65;
      if (mod == WeeklyModifierType.blossomSurge) {
        critMultiplier += 0.20;
      }
      final variance = 0.9 + (_random.nextInt(21) / 100.0); // 0.90..1.10

      bool isCrit;
      int heroDmg;
      String heroMsg;
      var honeyShieldActive = false;

      if (isSkillTurn) {
        final branch = jobTier >= 2 ? _jobBranch : null;
        switch (job) {
          case HeroJob.petalBlade:
            isCrit = _random.nextInt(100) < (totalCrit + 25).clamp(0, 100);
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            var skillMult = 1.45;
            if (branch == HeroJobBranch.eclipseReaper) {
              skillMult *= switch (jobTier) {
                >= 4 => 1.60,
                3 => 1.40,
                _ => 1.25,
              };
            } else if (branch == HeroJobBranch.sakuraDancer) {
              skillMult = switch (jobTier) {
                >= 4 => 1.90,
                3 => 1.65,
                _ => 1.45,
              };
            }
            heroDmg = (baseHit * variance * skillMult).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            heroMsg = isCrit
                ? 'skill crit! petal flurry hits ${boss.name} for $heroDmg dmg!'
                : 'skill: petal flurry slices ${boss.name} for $heroDmg dmg!';
          case HeroJob.starlightMage:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(10, totalAtk); // ignores boss DEF
            final skillMult = branch == HeroJobBranch.astralSage
                ? switch (jobTier) {
                    >= 4 => 2.00,
                    3 => 1.75,
                    _ => 1.55,
                  }
                : 1.55;
            heroDmg = (baseHit * variance * skillMult).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            var healTag = '';
            if (branch == HeroJobBranch.teaAlchemist && heroHp < heroMaxHp) {
              final healPct = switch (jobTier) {
                >= 4 => 0.14,
                3 => 0.09,
                _ => 0.05,
              };
              final heal = math.max(6, (heroMaxHp * healPct).round());
              heroHp = math.min(heroMaxHp, heroHp + heal);
              healTag = ' (+$heal tea heal)';
            }
            heroMsg = isCrit
                ? 'skill crit! starlight burst blasts ${boss.name} for $heroDmg dmg!$healTag'
                : 'skill: starlight burst blasts ${boss.name} for $heroDmg dmg!$healTag';
          case HeroJob.honeyGuardian:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            heroDmg = (baseHit * variance).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            final shieldHealPct = branch == HeroJobBranch.royalPaladin
                ? switch (jobTier) {
                    >= 4 => 0.18,
                    3 => 0.14,
                    _ => 0.10,
                  }
                : 0.10;
            final heal = math.max(8, (heroMaxHp * shieldHealPct).round());
            heroHp = math.min(heroMaxHp, heroHp + heal);
            honeyShieldActive = true;
            heroMsg = 'skill: honey shield (+$heal hp) hits for $heroDmg dmg!';
          case HeroJob.cloverRanger:
            isCrit = true;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            final volleyMult = branch == HeroJobBranch.windScout
                ? switch (jobTier) {
                    >= 4 => 1.85,
                    3 => 1.60,
                    _ => 1.40,
                  }
                : 1.40;
            heroDmg = (baseHit * variance * volleyMult * critMultiplier).round();
            heroMsg =
                'skill crit! lucky volley strikes ${boss.name} for $heroDmg dmg!';
        }
      } else {
        isCrit = _random.nextInt(100) < totalCrit;
        final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
        heroDmg = (baseHit * variance).round();
        if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
        var doubleSpark = false;
        final doubleSparkChance =
            jobTier >= 2 && _jobBranch == HeroJobBranch.astralSage
                ? switch (jobTier) {
                    >= 4 => 0.45,
                    3 => 0.35,
                    _ => 0.25,
                  }
                : 0.15;
        if (job == HeroJob.starlightMage &&
            _random.nextDouble() < doubleSparkChance) {
          heroDmg = (heroDmg * 1.35).round();
          doubleSpark = true;
        }
        heroMsg = doubleSpark
            ? 'double spark! you hit ${boss.name} for $heroDmg dmg!'
            : (isCrit
                ? 'crit! you hit ${boss.name} for $heroDmg dmg!'
                : 'you strike ${boss.name} for $heroDmg dmg.');
      }

      // Epic/Legendary Gear Perks: boss slayer, arcane echo, vampiric sip
      final bossDmgMult = 1.0 + equippedPerkBossDmgBonus;
      final skillPerkMult =
          isSkillTurn ? (1.0 + equippedPerkSkillDmgBonus) : 1.0;
      if (bossDmgMult > 1.0 || skillPerkMult > 1.0) {
        heroDmg = (heroDmg * bossDmgMult * skillPerkMult).round();
      }
      if (equippedPerkLifesteal > 0 && heroDmg > 0 && heroHp < heroMaxHp) {
        final drain = math.max(3, (heroDmg * equippedPerkLifesteal).round());
        heroHp = math.min(heroMaxHp, heroHp + drain);
        heroMsg = '$heroMsg (+$drain drain)';
      }

      // Bond Lv. 8 Companion Support: Mochi Heal (+6% HP every 2 turns)
      if (companionSupport == CompanionSupportType.heal &&
          turn.isEven &&
          heroHp < heroMaxHp) {
        final petHeal = math.max(6, (heroMaxHp * 0.06).round());
        heroHp = math.min(heroMaxHp, heroHp + petHeal);
        heroMsg = '$heroMsg (+$petHeal pet heal)';
      }

      bossHp = math.max(0, bossHp - heroDmg);

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: true,
          damage: heroDmg,
          isCrit: isCrit,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: heroMsg,
        ),
      );

      if (bossHp <= 0) break;

      // Boss turn
      final bossBaseHit = math.max(5, boss.atk - (totalDef ~/ 2));
      final bossVar = 0.9 + (_random.nextInt(21) / 100.0);
      var bossDmg = (bossBaseHit * bossVar).round();
      if (honeyShieldActive) {
        bossDmg = math.max(2, (bossDmg * 0.60).round());
      }
      if (companionSupport == CompanionSupportType.guard) {
        bossDmg = math.max(2, (bossDmg * 0.90).round());
      }
      heroHp = math.max(0, heroHp - bossDmg);

      // Honey Guardian passive 4% HP regen while still standing
      var regenNote = '';
      if (job == HeroJob.honeyGuardian && heroHp > 0 && heroHp < heroMaxHp) {
        final regen = math.max(4, (heroMaxHp * 0.04).round());
        heroHp = math.min(heroMaxHp, heroHp + regen);
        regenNote = ' (+$regen regen)';
      }

      // Amber Warden Tier 2/3/4 counter-thorns reflects % of boss damage
      var thornsNote = '';
      if (jobTier >= 2 &&
          _jobBranch == HeroJobBranch.amberWarden &&
          bossDmg > 0 &&
          bossHp > 0) {
        final thornsPct = switch (jobTier) {
          >= 4 => 0.35,
          3 => 0.25,
          _ => 0.15,
        };
        final reflected = math.max(2, (bossDmg * thornsPct).round());
        bossHp = math.max(0, bossHp - reflected);
        thornsNote = ' (thorns -$reflected)';
      }

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: false,
          damage: bossDmg,
          isCrit: false,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: '${boss.name} counters for $bossDmg dmg.$regenNote$thornsNote',
        ),
      );
    }

    return (
      victory: bossHp <= 0,
      heroMaxHp: heroMaxHp,
      bossInitialHp: effectiveBossInitialHp,
      heroRemainingHp: heroHp,
      bossRemainingHp: bossHp,
      totalDamageDealt: effectiveBossInitialHp - bossHp,
      turns: logs,
    );
  }

  Future<BossBattleResult?> fightBoss(BossDefinition boss) async {
    if (boss.isWeeklyRaid) {
      _syncWeeklyRaidCycle();
      if (_raidKeys <= 0) return null;
      _raidKeys -= 1;
      _weeklyRaidAttempts += 1;
    } else {
      _syncWeeklyDungeonCycle();
      if (_dungeonKeys <= 0) return null;
      _dungeonKeys -= 1;
    }

    final sim = _simulateCombat(
      boss,
      bossInitialHp: boss.isWeeklyRaid
          ? math.min(_weeklyBossHp, boss.maxHp)
          : boss.maxHp,
      applyWeeklyModifier: !boss.isWeeklyRaid,
    );
    final victory = sim.victory;
    final heroMaxHp = sim.heroMaxHp;
    final bossInitialHp = sim.bossInitialHp;
    final heroHp = sim.heroRemainingHp;
    final bossHp = sim.bossRemainingHp;
    final totalDamageDealt = sim.totalDamageDealt;
    final logs = sim.turns;

    var expGained = 0;
    var shardsGained = 0;
    var fertilizerGained = 0;
    var starPrismsGained = 0;
    var jobScrollsGained = 0;
    var dungeonKeysGained = 0;
    var raidKeysGained = 0;
    var flowerTreatsGained = 0;
    var leveledUp = false;
    RpgGear? dropped;

    if (boss.isWeeklyRaid) {
      await incrementBountyProgress(BountyType.challengeRaid);
      if (victory) {
        expGained = boss.rewardExp;
        shardsGained = boss.rewardShards;
        fertilizerGained = 1;
        _weeklyBossDefeats += 1;
        _weeklyRaidClears += 1;
        _weeklyBossHp = boss.maxHp; // Reset HP for next raid challenge
        dropped = _generateRandomGear(
          minRarity: boss.dropMinRarity ?? GearRarity.rare,
          allowedSlots: boss.dropSlots,
        );
        await _insertGearItem(dropped);
        if (_random.nextDouble() < 0.35) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
        if (_random.nextDouble() < 0.20) {
          jobScrollsGained = 1;
          _jobScrolls += 1;
        }
      } else {
        _weeklyBossHp = bossHp;
        expGained = 16;
        shardsGained = 12;
      }
    } else if (victory) {
      _syncWeeklyDungeonCycle();
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      final isAllTimeFirstClear = boss.stage > _highestStage;
      final isWeeklyFirstClear = !_weeklyClearedStages.contains(boss.stage);
      if (isWeeklyFirstClear) {
        _weeklyClearedStages.add(boss.stage);
        _weeklyDungeonStage = _weeklyClearedStages.length;
      }

      // Unique boss key drops (e.g. Slime/Goblin -> dungeon key, Dragon/Seraph -> raid key)
      if (boss.dungeonKeyDropChance > 0 &&
          _dungeonKeys < maxDungeonKeys &&
          _random.nextDouble() < boss.dungeonKeyDropChance) {
        _dungeonKeys += 1;
        dungeonKeysGained = 1;
      }
      if (boss.raidKeyDropChance > 0 &&
          _raidKeys < maxRaidKeys &&
          _random.nextDouble() < boss.raidKeyDropChance) {
        _raidKeys += 1;
        raidKeysGained = 1;
      }

      final minDropRarity = boss.dropMinRarity ??
          (isAllTimeFirstClear ? GearRarity.uncommon : null);

      if (isAllTimeFirstClear) {
        _highestStage = boss.stage;
        fertilizerGained = 1;
        dropped = _generateRandomGear(
          minRarity: minDropRarity ?? GearRarity.uncommon,
          allowedSlots: boss.dropSlots,
        );
        await _insertGearItem(dropped);
        if (boss.stage >= 5) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
      } else {
        final baseGearChance = isWeeklyFirstClear
            ? weeklyFirstClearGearDropChance
            : repeatBossGearDropChance;
        final rangerLuckMult =
            jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
                ? switch (jobTier) {
                    >= 4 => 1.50,
                    3 => 1.35,
                    _ => 1.20,
                  }
                : 1.10;
        final gearChance = _heroJob == HeroJob.cloverRanger
            ? (baseGearChance * rangerLuckMult).clamp(0.0, 0.90)
            : baseGearChance;
        if (_random.nextDouble() < gearChance) {
          dropped = _generateRandomGear(
            minRarity: boss.dropMinRarity,
            allowedSlots: boss.dropSlots,
          );
          await _insertGearItem(dropped);
        }

        // Boss-specific specialty bonus loot
        final basePrismChance = switch (boss.stage) {
          >= 5 => 0.24,
          3 => 0.16,
          _ => bossStarPrismDropChance,
        };
        final prismChance =
            activeWeeklyModifier.type == WeeklyModifierType.eclipseTrial
                ? (basePrismChance * 2.0).clamp(0.0, 0.85)
                : basePrismChance;
        if (_random.nextDouble() < prismChance) {
          starPrismsGained = 1;
          _starPrisms += 1;
        } else if (_random.nextDouble() < repeatBossBonusItemChance) {
          if (boss.stage == 4) {
            flowerTreatsGained = 1;
            _flowerTreats += 1;
          } else {
            fertilizerGained = 1;
          }
        }
      }
    } else {
      expGained = 10;
      shardsGained = 6;
    }

    if (_heroJob == HeroJob.cloverRanger && shardsGained > 0) {
      final rangerMult =
          jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
              ? switch (jobTier) {
                  >= 4 => 1.50,
                  3 => 1.35,
                  _ => 1.20,
                }
              : 1.10;
      shardsGained =
          math.max(shardsGained + 1, (shardsGained * rangerMult).round());
    }
    if (!boss.isWeeklyRaid &&
        activeWeeklyModifier.type == WeeklyModifierType.honeyBreeze &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.20).round();
    }
    if (activeCompanionSupport == CompanionSupportType.shards &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.15).round();
    }
    if (equippedPerkShardBonus > 0 && shardsGained > 0) {
      shardsGained = (shardsGained * (1.0 + equippedPerkShardBonus)).round();
    }
    leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
    if (victory && equippedCompanion != null) {
      _grantCompanionBondExp(equippedCompanion!.templateId, 10);
    }
    if (victory && !boss.isWeeklyRaid) {
      await incrementBountyProgress(BountyType.winBattle);
    }

    await _savePrefs();
    notifyListeners();

    return BossBattleResult(
      boss: boss,
      victory: victory,
      heroMaxHp: heroMaxHp,
      bossInitialHp: bossInitialHp,
      heroRemainingHp: heroHp,
      bossRemainingHp: bossHp,
      totalDamageDealt: totalDamageDealt,
      turns: logs,
      expGained: expGained,
      shardsGained: shardsGained,
      fertilizerTicketsGained: fertilizerGained,
      starPrismsGained: starPrismsGained,
      jobScrollsGained: jobScrollsGained,
      dungeonKeysGained: dungeonKeysGained,
      raidKeysGained: raidKeysGained,
      flowerTreatsGained: flowerTreatsGained,
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }

  /// Challenges the next floor of the Endless Starlight Tower using 1 of 3
  /// free daily attempts. Resets monthly; milestone rewards every 5 floors!
  Future<BossBattleResult?> fightTowerFloor() async {
    _syncTowerCycles();
    if (_towerAttemptsUsed >= maxDailyTowerAttempts) return null;
    _towerAttemptsUsed += 1;

    final floor = _towerFloor + 1;
    final boss = towerBossForFloor(floor);
    final sim = _simulateCombat(
      boss,
      bossInitialHp: boss.maxHp,
      applyWeeklyModifier: true,
    );

    var expGained = 0;
    var shardsGained = 0;
    var starPrismsGained = 0;
    var jobScrollsGained = 0;
    var floorCleared = 0;
    RpgGear? dropped;

    if (sim.victory) {
      _towerFloor = floor;
      floorCleared = floor;
      if (_towerFloor > _towerBestFloor) {
        _towerBestFloor = _towerFloor;
      }
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      if (floor % 10 == 0) {
        starPrismsGained = 1;
        _starPrisms += 1;
        jobScrollsGained = 1;
        _jobScrolls += 1;
        dropped = _generateRandomGear(minRarity: GearRarity.epic);
        await _insertGearItem(dropped);
      } else if (floor % 5 == 0) {
        starPrismsGained = 1;
        _starPrisms += 1;
        dropped = _generateRandomGear(minRarity: GearRarity.rare);
        await _insertGearItem(dropped);
      }
      if (equippedCompanion != null) {
        _grantCompanionBondExp(equippedCompanion!.templateId, 12);
      }
    } else {
      expGained = 10;
      shardsGained = 6;
    }

    if (_heroJob == HeroJob.cloverRanger && shardsGained > 0) {
      final rangerMult =
          jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
              ? switch (jobTier) {
                  >= 4 => 1.50,
                  3 => 1.35,
                  _ => 1.20,
                }
              : 1.10;
      shardsGained =
          math.max(shardsGained + 1, (shardsGained * rangerMult).round());
    }
    if (activeWeeklyModifier.type == WeeklyModifierType.honeyBreeze &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.20).round();
    }
    if (activeCompanionSupport == CompanionSupportType.shards &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.15).round();
    }
    if (equippedPerkShardBonus > 0 && shardsGained > 0) {
      shardsGained = (shardsGained * (1.0 + equippedPerkShardBonus)).round();
    }

    final leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
    await _savePrefs();
    notifyListeners();

    return BossBattleResult(
      boss: boss,
      victory: sim.victory,
      heroMaxHp: sim.heroMaxHp,
      bossInitialHp: sim.bossInitialHp,
      heroRemainingHp: sim.heroRemainingHp,
      bossRemainingHp: sim.bossRemainingHp,
      totalDamageDealt: sim.totalDamageDealt,
      turns: sim.turns,
      expGained: expGained,
      shardsGained: shardsGained,
      fertilizerTicketsGained: 0,
      starPrismsGained: starPrismsGained,
      jobScrollsGained: jobScrollsGained,
      isTowerBattle: true,
      towerFloorCleared: floorCleared,
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }
}
