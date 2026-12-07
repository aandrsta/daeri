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
    this.morningMistGained = 0,
    this.sunbeamBottlesGained = 0,
    this.starPrismsGained = 0,
    this.leveledUp = false,
    this.droppedGear,
  });

  final bool claimed;
  final int expGained;
  final int shardsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int morningMistGained;
  final int sunbeamBottlesGained;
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
    this.morningMistGained = 0,
    this.sunbeamBottlesGained = 0,
    this.starPrismsGained = 0,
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
  final int morningMistGained;
  final int sunbeamBottlesGained;
  final int starPrismsGained;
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
    this.morningMistGained = 0,
    this.sunbeamBottlesGained = 0,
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
  final int morningMistGained;
  final int sunbeamBottlesGained;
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
  static const double taskGearDropChance = 0.10;
  static const double taskDungeonKeyDropChance = 0.35;
  static const double taskRaidKeyDropChance = 0.05;
  static const double taskMorningMistDropChance = 0.08;
  static const double taskSunbeamBottleDropChance = 0.04;
  static const double dailyFirstClearGearDropChance = 0.30;
  static const double repeatBossGearDropChance = 0.18;
  static const double repeatBossBonusItemChance = 0.15;
  static const double bossStarPrismDropChance = 0.08;
  static const double bountyBonusItemChance = 0.15;
  static const int forgeFuseShardCost = 30;
  static const int jobUnlockLevel = 5;
  static const double jobSmartLootBias = 0.65;
  static const int reforgeJobShardCost = 45;
  static const int reforgeJobPrismCost = 1;

  static const _kExp = 'rpg_exp';
  static const _kLevel = 'rpg_level';
  static const _kStarShards = 'rpg_star_shards';
  static const _kStarPrisms = 'rpg_star_prisms';
  static const _kDungeonKeys = 'rpg_dungeon_keys';
  static const _kRaidKeys = 'rpg_raid_keys';
  static const _kHighestStage = 'rpg_highest_stage';
  static const _kDailyDungeonStage = 'rpg_daily_dungeon_stage';
  static const _kDailyDungeonDate = 'rpg_daily_dungeon_date';
  static const _kWeeklyBossId = 'rpg_weekly_boss_id';
  static const _kWeeklyBossHp = 'rpg_weekly_boss_hp';
  static const _kWeeklyBossDefeats = 'rpg_weekly_boss_defeats';
  static const _kBountyDate = 'rpg_bounty_date';
  static const _kBountyState = 'rpg_bounty_state';
  static const _kHeroJob = 'rpg_hero_job';
  static const _kJobScrolls = 'rpg_job_scrolls';
  static const _kJobFreeRerollUsed = 'rpg_job_free_reroll_used';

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
  int _dailyDungeonStage = 0;
  String _dailyDungeonDate = '';
  String _weeklyBossId = kWeeklyRaidBoss.id;
  int _weeklyBossHp = kWeeklyRaidBoss.maxHp;
  int _weeklyBossDefeats = 0;
  HeroJob? _heroJob;
  int _jobScrolls = 0;
  bool _jobFreeRerollUsed = false;

  int _unlockedSpeciesBonusCount = 0;
  int _unlockedBadgeBonusCount = 0;

  List<RpgGear> _gear = [];
  String _bountyDate = '';
  Map<String, int> _bountyProgress = {};
  Set<String> _bountyClaimed = {};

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
  int get dailyDungeonStage {
    _syncDailyDungeonDate();
    return _dailyDungeonStage;
  }

  void _syncDailyDungeonDate() {
    final today = _todayDateKey;
    if (_dailyDungeonDate != today) {
      _dailyDungeonDate = today;
      _dailyDungeonStage = 0;
    }
  }
  String get weeklyBossId => _weeklyBossId;
  int get weeklyBossHp => _weeklyBossHp;
  int get weeklyBossDefeats => _weeklyBossDefeats;
  HeroJob? get heroJob => _heroJob;
  int get jobScrolls => _jobScrolls;
  bool get jobFreeRerollUsed => _jobFreeRerollUsed;
  bool get isJobUnlocked => _level >= jobUnlockLevel;
  bool get canAwakenJob => isJobUnlocked && _heroJob == null;
  bool get canFreeRerollJob => _heroJob != null && !_jobFreeRerollUsed;
  bool canEquipGear(RpgGear item) => item.isCompatibleWith(_heroJob);
  List<RpgGear> get reforgableOffClassGear => _heroJob == null
      ? const []
      : _gear
          .where((g) => !g.isEquipped && !g.isCompatibleWith(_heroJob))
          .toList(growable: false);
  List<RpgGear> get gear => List.unmodifiable(_gear);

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

  int get baseAtk {
    final raw = 14 + (_level - 1) * 4;
    return switch (_heroJob) {
      HeroJob.petalBlade => (raw * 1.12).round(),
      HeroJob.starlightMage => (raw * 1.15).round(),
      _ => raw,
    };
  }

  int get baseHp {
    final raw = 110 + (_level - 1) * 22;
    return _heroJob == HeroJob.honeyGuardian ? (raw * 1.20).round() : raw;
  }

  int get baseDef {
    final raw = 5 + (_level - 1) * 2;
    return _heroJob == HeroJob.honeyGuardian ? (raw * 1.18).round() : raw;
  }

  int get baseCrit {
    final raw = 6 + ((_level - 1) ~/ 2);
    return _heroJob == HeroJob.cloverRanger ? raw + 8 : raw;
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
      if (g.isEquipped) sum += g.atk;
    }
    return sum;
  }

  int get totalHp {
    var sum = baseHp + passiveHpBonus + setHpBonus;
    for (final g in _gear) {
      if (g.isEquipped) sum += g.hp;
    }
    return sum;
  }

  int get totalDef {
    var sum = baseDef + passiveDefBonus + setDefBonus;
    for (final g in _gear) {
      if (g.isEquipped) sum += g.def;
    }
    return sum;
  }

  int get totalCrit {
    var sum = baseCrit + setCritBonus;
    for (final g in _gear) {
      if (g.isEquipped) sum += g.crit;
    }
    return sum.clamp(0, 75);
  }

  int get totalPower =>
      ((totalAtk * 2.5) + (totalHp * 0.35) + (totalDef * 2.0) + (totalCrit * 2.5))
          .round();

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
    _dailyDungeonDate = prefs.getString(_kDailyDungeonDate) ?? '';
    _dailyDungeonStage = prefs.getInt(_kDailyDungeonStage) ?? 0;
    _syncDailyDungeonDate();
    _weeklyBossId = prefs.getString(_kWeeklyBossId) ?? kWeeklyRaidBoss.id;
    _weeklyBossHp = prefs.getInt(_kWeeklyBossHp) ?? kWeeklyRaidBoss.maxHp;
    _weeklyBossDefeats = prefs.getInt(_kWeeklyBossDefeats) ?? 0;
    _heroJob = HeroJob.tryFromString(prefs.getString(_kHeroJob));
    _jobScrolls = prefs.getInt(_kJobScrolls) ?? 0;
    _jobFreeRerollUsed = prefs.getBool(_kJobFreeRerollUsed) ?? false;

    if (_weeklyBossHp <= 0 || _weeklyBossHp > kWeeklyRaidBoss.maxHp) {
      _weeklyBossHp = kWeeklyRaidBoss.maxHp;
    }

    _gear = _loadGearOverride != null
        ? List<RpgGear>.from(await _loadGearOverride())
        : (await (await _db.database).query(
            'rpg_gear',
            orderBy: 'obtained_at DESC',
          ))
            .map(RpgGear.fromMap)
            .toList();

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
      title: 'write 1 daet entry',
      type: BountyType.journalEntry,
      target: 1,
      exp: 22,
      shards: 16,
    ),
    (
      id: 'bounty_mood',
      title: 'log 2 mood check-ins today',
      type: BountyType.logMood,
      target: 2,
      exp: 24,
      shards: 18,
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
      title: 'post a daet with photo, song, or vn',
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
      title: 'use 1 garden care item',
      type: BountyType.useGardenItem,
      target: 1,
      exp: 28,
      shards: 22,
    ),
    (
      id: 'bounty_focus',
      title: 'finish 1 focus timer (25m)',
      type: BountyType.focusSession,
      target: 1,
      exp: 36,
      shards: 28,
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
      id: 'bounty_focus_double',
      title: 'finish 2 focus timers today',
      type: BountyType.focusDouble,
      target: 2,
      exp: 55,
      shards: 42,
    ),
    (
      id: 'bounty_high_todo',
      title: 'clear a high-priority to-do',
      type: BountyType.clearHighPriorityTodo,
      target: 1,
      exp: 44,
      shards: 34,
    ),
  ];

  static int get totalBountyPoolCount =>
      _easyBountyPool.length + _mediumBountyPool.length + _hardBountyPool.length;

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
          _bountyProgress = prog.map((k, v) => MapEntry(k, (v as num).toInt()));
          _bountyClaimed = claimed.map((e) => e.toString()).toSet();
          return;
        } catch (_) {}
      }
    }
    _bountyDate = today;
    _bountyProgress = {};
    _bountyClaimed = {};
  }

  Future<void> _saveBountyPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBountyDate, _todayDateKey);
    await prefs.setString(
      _kBountyState,
      jsonEncode({
        'progress': _bountyProgress,
        'claimed': _bountyClaimed.toList(),
      }),
    );
  }

  /// 3 deterministic daily bounties selected for today: 1 easy, 1 medium, 1 hard.
  List<DailyBounty> get dailyBounties {
    final today = _todayDateKey;
    if (_bountyDate != today) {
      _bountyDate = today;
      _bountyProgress = {};
      _bountyClaimed = {};
    }
    final seed = today.codeUnits.fold<int>(0, (s, c) => s * 31 + c);
    final rng = math.Random(seed);
    final selected = [
      _easyBountyPool[rng.nextInt(_easyBountyPool.length)],
      _mediumBountyPool[rng.nextInt(_mediumBountyPool.length)],
      _hardBountyPool[rng.nextInt(_hardBountyPool.length)],
    ];
    return selected.map((b) {
      final p = (_bountyProgress[b.id] ?? 0).clamp(0, b.target);
      return DailyBounty(
        id: b.id,
        title: b.title,
        type: b.type,
        target: b.target,
        progress: p,
        rewardExp: b.exp,
        rewardShards: b.shards,
        claimed: _bountyClaimed.contains(b.id),
      );
    }).toList();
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

    var morningMist = 0;
    var sunbeamBottles = 0;
    var starPrisms = 0;
    if (_random.nextDouble() < bountyBonusItemChance) {
      final itemRoll = _random.nextInt(100);
      if (itemRoll < 50) {
        morningMist = 1;
      } else if (itemRoll < 80) {
        sunbeamBottles = 1;
      } else {
        starPrisms = 1;
        _starPrisms += 1;
      }
    }

    await _savePrefs();
    await _saveBountyPrefs();
    notifyListeners();
    return RpgRewardResult(
      claimed: true,
      expGained: bounty.rewardExp,
      shardsGained: bounty.rewardShards,
      morningMistGained: morningMist,
      sunbeamBottlesGained: sunbeamBottles,
      starPrismsGained: starPrisms,
      leveledUp: leveledUp,
    );
  }

  /// Grants bonus EXP & Star Shards for completing a Pomodoro focus session.
  Future<RpgRewardResult> claimFocusBonus({int minutes = 25}) async {
    final expGain = (minutes * 0.85).round().clamp(10, 50);
    final shardGain = (minutes * 0.45).round().clamp(5, 30);
    final leveledUp = _grantExp(expGain);
    _starShards += shardGain;
    await incrementBountyProgress(BountyType.focusSession);
    await incrementBountyProgress(BountyType.focusDouble);
    await _savePrefs();
    notifyListeners();
    return RpgRewardResult(
      claimed: true,
      expGained: expGain,
      shardsGained: shardGain,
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
    await prefs.setInt(_kDailyDungeonStage, _dailyDungeonStage);
    await prefs.setString(_kDailyDungeonDate, _dailyDungeonDate);
    await prefs.setString(_kWeeklyBossId, _weeklyBossId);
    await prefs.setInt(_kWeeklyBossHp, _weeklyBossHp);
    await prefs.setInt(_kWeeklyBossDefeats, _weeklyBossDefeats);
    if (_heroJob != null) {
      await prefs.setString(_kHeroJob, _heroJob!.name);
    } else {
      await prefs.remove(_kHeroJob);
    }
    await prefs.setInt(_kJobScrolls, _jobScrolls);
    await prefs.setBool(_kJobFreeRerollUsed, _jobFreeRerollUsed);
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
    final shardGain = _heroJob == HeroJob.cloverRanger
        ? math.max(taskRewardShards + 1, (taskRewardShards * 1.10).round())
        : taskRewardShards;
    _starShards += shardGain;

    var dungeonKeysGained = 0;
    if (_random.nextDouble() < taskDungeonKeyDropChance &&
        _dungeonKeys < maxDungeonKeys) {
      _dungeonKeys += 1;
      dungeonKeysGained = 1;
    }

    var raidKeysGained = 0;
    if (_random.nextDouble() < taskRaidKeyDropChance &&
        _raidKeys < maxRaidKeys) {
      _raidKeys += 1;
      raidKeysGained = 1;
    }

    var morningMistGained = 0;
    var sunbeamBottlesGained = 0;
    final gardenRoll = _random.nextDouble();
    if (gardenRoll < taskMorningMistDropChance) {
      morningMistGained = 1;
    } else if (gardenRoll <
        taskMorningMistDropChance + taskSunbeamBottleDropChance) {
      sunbeamBottlesGained = 1;
    }

    RpgGear? dropped;
    final gearDropChance = _heroJob == HeroJob.cloverRanger
        ? taskGearDropChance * 1.10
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
      morningMistGained: morningMistGained,
      sunbeamBottlesGained: sunbeamBottlesGained,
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

  RpgGear _generateRandomGear({GearRarity? minRarity}) {
    final rarity = _rollRarity(minRarity: minRarity);
    final template = _pickTemplateFromPool(kNormalGearTemplates);
    return _instantiateTemplate(template, rarity);
  }

  RpgGear _instantiateTemplate(
    GearTemplate template,
    GearRarity rarity, {
    int level = 1,
    int rating = 1,
    bool isEquipped = false,
  }) {
    final mult = rarity.statMultiplier;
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
      final dupes = list.skip(1).where((g) => !g.isEquipped).toList();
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
          .where((g) => g.templateId == templateId && g.id != excludeId)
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

  RpgGear previewForgeFuse(RpgGear base, RpgGear material) {
    final levelGain = material.rarity.index >= GearRarity.rare.index ? 2 : 1;
    final targetLevel = math.min(RpgGear.maxLevel, base.level + levelGain);
    var result = base;
    for (var lv = base.level; lv < targetLevel; lv++) {
      result = previewNextUpgrade(result);
    }

    // Permanent +8% forge bonus on slot's dominant stat(s)
    var nextAtk = result.atk;
    var nextHp = result.hp;
    var nextDef = result.def;
    switch (base.slot) {
      case GearSlot.weapon:
        nextAtk = math.max(nextAtk + 1, (nextAtk * 1.08).round());
      case GearSlot.armor:
        nextHp = math.max(nextHp + 2, (nextHp * 1.08).round());
        nextDef = math.max(nextDef + 1, (nextDef * 1.08).round());
      case GearSlot.charm:
      case GearSlot.companion:
        nextAtk = math.max(nextAtk + 1, (nextAtk * 1.08).round());
        nextHp = math.max(nextHp + 2, (nextHp * 1.08).round());
    }
    return result.copyWith(atk: nextAtk, hp: nextHp, def: nextDef);
  }

  Future<FusionResult> forgeFuseGear({
    required String baseGearId,
    required String materialGearId,
  }) async {
    if (baseGearId == materialGearId) {
      return const FusionResult(
        success: false,
        message: 'choose two different items',
      );
    }
    final base = _gear.where((g) => g.id == baseGearId).firstOrNull;
    final material = _gear.where((g) => g.id == materialGearId).firstOrNull;
    if (base == null || material == null) {
      return const FusionResult(success: false, message: 'gear not found');
    }
    if (base.slot != material.slot) {
      return const FusionResult(
        success: false,
        message: 'both items must share the same slot',
      );
    }
    if (material.isEquipped) {
      return const FusionResult(
        success: false,
        message: 'unequip material gear before forging',
      );
    }
    if (_starShards < forgeFuseShardCost) {
      return const FusionResult(
        success: false,
        message: 'need $forgeFuseShardCost star shards to forge',
      );
    }

    _starShards -= forgeFuseShardCost;
    final forged = previewForgeFuse(base, material);
    await _deleteGearItem(material.id);
    await _updateGearItem(forged);
    await incrementBountyProgress(BountyType.upgradeOrMergeGear);
    await _savePrefs();
    notifyListeners();

    return FusionResult(
      success: true,
      message: 'forged ${forged.name} -> +${forged.level}!',
      resultGear: forged,
      shardsSpent: forgeFuseShardCost,
    );
  }

  Future<int> dismantleGear(String gearId) async {
    final idx = _gear.indexWhere((g) => g.id == gearId);
    if (idx < 0) return 0;
    final item = _gear[idx];
    if (item.isEquipped) return 0;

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
      if (g.isEquipped) continue;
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
      case ShopItemType.morningMist:
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 morning mist',
          morningMistGained: 1,
        );
      case ShopItemType.sunbeamBottle:
        await _savePrefs();
        notifyListeners();
        return const ShopPurchaseResult(
          success: true,
          message: 'acquired +1 sunbeam bottle',
          sunbeamBottlesGained: 1,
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

  Future<BossBattleResult?> fightBoss(BossDefinition boss) async {
    if (boss.isWeeklyRaid) {
      if (_raidKeys <= 0) return null;
      _raidKeys -= 1;
    } else {
      if (_dungeonKeys <= 0) return null;
      _dungeonKeys -= 1;
    }

    final heroMaxHp = totalHp;
    var heroHp = heroMaxHp;
    final bossInitialHp = boss.isWeeklyRaid ? _weeklyBossHp : boss.maxHp;
    var bossHp = bossInitialHp;
    final logs = <BattleTurnLog>[];

    const maxTurns = 24;
    for (int turn = 1; turn <= maxTurns && heroHp > 0 && bossHp > 0; turn++) {
      // Hero turn
      final job = _heroJob;
      final isSkillTurn = job != null && turn % 3 == 0;
      final critMultiplier = job == HeroJob.petalBlade ? 1.75 : 1.65;
      final variance = 0.9 + (_random.nextInt(21) / 100.0); // 0.90..1.10

      bool isCrit;
      int heroDmg;
      String heroMsg;
      var honeyShieldActive = false;

      if (isSkillTurn) {
        switch (job) {
          case HeroJob.petalBlade:
            isCrit = _random.nextInt(100) < (totalCrit + 25).clamp(0, 100);
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            heroDmg = (baseHit * variance * 1.45).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            heroMsg = isCrit
                ? 'skill crit! petal flurry hits ${boss.name} for $heroDmg dmg!'
                : 'skill: petal flurry slices ${boss.name} for $heroDmg dmg!';
          case HeroJob.starlightMage:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(10, totalAtk); // ignores boss DEF
            heroDmg = (baseHit * variance * 1.55).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            heroMsg = isCrit
                ? 'skill crit! starlight burst blasts ${boss.name} for $heroDmg dmg!'
                : 'skill: starlight burst blasts ${boss.name} for $heroDmg dmg!';
          case HeroJob.honeyGuardian:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            heroDmg = (baseHit * variance).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            final heal = math.max(8, (heroMaxHp * 0.10).round());
            heroHp = math.min(heroMaxHp, heroHp + heal);
            honeyShieldActive = true;
            heroMsg = 'skill: honey shield (+$heal hp) hits for $heroDmg dmg!';
          case HeroJob.cloverRanger:
            isCrit = true;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            heroDmg = (baseHit * variance * 1.40 * critMultiplier).round();
            heroMsg = 'skill crit! lucky volley strikes ${boss.name} for $heroDmg dmg!';
        }
      } else {
        isCrit = _random.nextInt(100) < totalCrit;
        final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
        heroDmg = (baseHit * variance).round();
        if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
        var doubleSpark = false;
        if (job == HeroJob.starlightMage && _random.nextDouble() < 0.15) {
          heroDmg = (heroDmg * 1.35).round();
          doubleSpark = true;
        }
        heroMsg = doubleSpark
            ? 'double spark! you hit ${boss.name} for $heroDmg dmg!'
            : (isCrit
                ? 'crit! you hit ${boss.name} for $heroDmg dmg!'
                : 'you strike ${boss.name} for $heroDmg dmg.');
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
      heroHp = math.max(0, heroHp - bossDmg);

      // Honey Guardian passive 4% HP regen while still standing
      var regenNote = '';
      if (job == HeroJob.honeyGuardian && heroHp > 0 && heroHp < heroMaxHp) {
        final regen = math.max(4, (heroMaxHp * 0.04).round());
        heroHp = math.min(heroMaxHp, heroHp + regen);
        regenNote = ' (+$regen regen)';
      }

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: false,
          damage: bossDmg,
          isCrit: false,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: '${boss.name} counters for $bossDmg dmg.$regenNote',
        ),
      );
    }

    final victory = bossHp <= 0;
    final totalDamageDealt = bossInitialHp - bossHp;

    var expGained = 0;
    var shardsGained = 0;
    var fertilizerGained = 0;
    var morningMistGained = 0;
    var sunbeamBottlesGained = 0;
    var starPrismsGained = 0;
    var leveledUp = false;
    RpgGear? dropped;

    if (boss.isWeeklyRaid) {
      await incrementBountyProgress(BountyType.challengeRaid);
      if (victory) {
        expGained = boss.rewardExp;
        shardsGained = boss.rewardShards;
        fertilizerGained = 1;
        _weeklyBossDefeats += 1;
        _weeklyBossHp = boss.maxHp; // Reset for next weekly raid
        dropped = _generateRandomGear(minRarity: GearRarity.rare);
        await _insertGearItem(dropped);
        if (_random.nextDouble() < 0.25) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
      } else {
        _weeklyBossHp = bossHp;
        expGained = 12;
        shardsGained = 8;
      }
    } else if (victory) {
      _syncDailyDungeonDate();
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      final isAllTimeFirstClear = boss.stage > _highestStage;
      final isDailyFirstClear = boss.stage > _dailyDungeonStage;
      if (isDailyFirstClear) {
        _dailyDungeonStage = boss.stage;
      }
      if (isAllTimeFirstClear) {
        _highestStage = boss.stage;
        fertilizerGained = 1;
        dropped = _generateRandomGear(minRarity: GearRarity.uncommon);
        await _insertGearItem(dropped);
        if (boss.stage >= 5) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
      } else {
        final baseGearChance = isDailyFirstClear
            ? dailyFirstClearGearDropChance
            : repeatBossGearDropChance;
        final gearChance = _heroJob == HeroJob.cloverRanger
            ? baseGearChance * 1.10
            : baseGearChance;
        if (_random.nextDouble() < gearChance) {
          dropped = _generateRandomGear();
          await _insertGearItem(dropped);
        }
        // Stage 5 Eclipse Seraph has higher Star Prism drop chance (20% vs 8%)
        final prismChance = boss.stage >= 5 ? 0.20 : bossStarPrismDropChance;
        if (_random.nextDouble() < prismChance) {
          starPrismsGained = 1;
          _starPrisms += 1;
        } else if (_random.nextDouble() < repeatBossBonusItemChance) {
          if (_random.nextInt(100) < 65) {
            morningMistGained = 1;
          } else {
            sunbeamBottlesGained = 1;
          }
        }
      }
    } else {
      expGained = 8;
      shardsGained = 4;
    }

    if (_heroJob == HeroJob.cloverRanger && shardsGained > 0) {
      shardsGained = math.max(shardsGained + 1, (shardsGained * 1.10).round());
    }
    leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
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
      morningMistGained: morningMistGained,
      sunbeamBottlesGained: sunbeamBottlesGained,
      starPrismsGained: starPrismsGained,
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }
}
