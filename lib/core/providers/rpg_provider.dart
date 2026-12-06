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
    this.leveledUp = false,
    this.droppedGear,
  });

  final bool claimed;
  final int expGained;
  final int shardsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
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
  });

  final bool success;
  final String message;
  final RpgGear? droppedGear;
  final int expGained;
  final bool leveledUp;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int fertilizerTicketsGained;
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
    DatabaseHelper? dbHelper,
    LoadGearFn? loadGear,
    InsertGearFn? insertGear,
    UpdateGearFn? updateGear,
    DeleteGearFn? deleteGear,
    HasClaimFn? hasClaim,
    InsertClaimFn? insertClaim,
  })  : _random = random ?? math.Random(),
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
  static const int taskRewardExp = 15;
  static const int taskRewardShards = 10;
  static const double taskGearDropChance = 0.20;
  static const double taskDungeonKeyDropChance = 0.70;
  static const double taskRaidKeyDropChance = 0.15;

  static const _kExp = 'rpg_exp';
  static const _kLevel = 'rpg_level';
  static const _kStarShards = 'rpg_star_shards';
  static const _kDungeonKeys = 'rpg_dungeon_keys';
  static const _kRaidKeys = 'rpg_raid_keys';
  static const _kHighestStage = 'rpg_highest_stage';
  static const _kWeeklyBossId = 'rpg_weekly_boss_id';
  static const _kWeeklyBossHp = 'rpg_weekly_boss_hp';
  static const _kWeeklyBossDefeats = 'rpg_weekly_boss_defeats';
  static const _kBountyDate = 'rpg_bounty_date';
  static const _kBountyState = 'rpg_bounty_state';

  final math.Random _random;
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
  int _dungeonKeys = 3;
  int _raidKeys = 1;
  int _highestStage = 0;
  String _weeklyBossId = kWeeklyRaidBoss.id;
  int _weeklyBossHp = kWeeklyRaidBoss.maxHp;
  int _weeklyBossDefeats = 0;

  int _unlockedSpeciesBonusCount = 0;
  int _unlockedBadgeBonusCount = 0;

  List<RpgGear> _gear = [];
  String _bountyDate = '';
  Map<String, int> _bountyProgress = {};
  Set<String> _bountyClaimed = {};

  int get exp => _exp;
  int get level => _level;
  int get expToNextLevel => 100 * _level;
  double get expProgress => (_exp / expToNextLevel).clamp(0.0, 1.0);
  int get starShards => _starShards;
  int get dungeonKeys => _dungeonKeys;
  int get raidKeys => _raidKeys;
  bool get canCraftRaidKey =>
      _dungeonKeys >= dungeonKeysPerRaidKey && _raidKeys < maxRaidKeys;
  int get highestStage => _highestStage;
  String get weeklyBossId => _weeklyBossId;
  int get weeklyBossHp => _weeklyBossHp;
  int get weeklyBossDefeats => _weeklyBossDefeats;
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

  int get baseAtk => 14 + (_level - 1) * 4;
  int get baseHp => 110 + (_level - 1) * 22;
  int get baseDef => 5 + (_level - 1) * 2;
  int get baseCrit => 6 + ((_level - 1) ~/ 2);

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

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _exp = prefs.getInt(_kExp) ?? 0;
    _level = prefs.getInt(_kLevel) ?? 1;
    _starShards = prefs.getInt(_kStarShards) ?? 0;
    _dungeonKeys = prefs.getInt(_kDungeonKeys) ?? 3;
    _raidKeys = prefs.getInt(_kRaidKeys) ?? 1;
    _highestStage = prefs.getInt(_kHighestStage) ?? 0;
    _weeklyBossId = prefs.getString(_kWeeklyBossId) ?? kWeeklyRaidBoss.id;
    _weeklyBossHp = prefs.getInt(_kWeeklyBossHp) ?? kWeeklyRaidBoss.maxHp;
    _weeklyBossDefeats = prefs.getInt(_kWeeklyBossDefeats) ?? 0;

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
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static const _bountyPool = [
    (
      id: 'bounty_journal',
      title: 'write 1 daet entry',
      type: BountyType.journalEntry,
      target: 1,
      exp: 25,
      shards: 20,
    ),
    (
      id: 'bounty_todos',
      title: 'complete 2 to-dos',
      type: BountyType.completeTodo,
      target: 2,
      exp: 30,
      shards: 25,
    ),
    (
      id: 'bounty_habit',
      title: 'check off 2 habits',
      type: BountyType.completeHabit,
      target: 2,
      exp: 30,
      shards: 25,
    ),
    (
      id: 'bounty_mood',
      title: 'log your mood today',
      type: BountyType.logMood,
      target: 1,
      exp: 20,
      shards: 15,
    ),
    (
      id: 'bounty_plant',
      title: 'care for your plant',
      type: BountyType.waterPlant,
      target: 1,
      exp: 20,
      shards: 15,
    ),
    (
      id: 'bounty_battle',
      title: 'win 1 dungeon battle',
      type: BountyType.winBattle,
      target: 1,
      exp: 35,
      shards: 30,
    ),
    (
      id: 'bounty_focus',
      title: 'finish 1 focus timer',
      type: BountyType.focusSession,
      target: 1,
      exp: 35,
      shards: 25,
    ),
  ];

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

  /// 3 deterministic daily bounties selected for today.
  List<DailyBounty> get dailyBounties {
    final today = _todayDateKey;
    if (_bountyDate != today) {
      _bountyDate = today;
      _bountyProgress = {};
      _bountyClaimed = {};
    }
    final seed = today.codeUnits.fold<int>(0, (s, c) => s * 31 + c);
    final rng = math.Random(seed);
    final pool = List.of(_bountyPool)..shuffle(rng);
    return pool.take(3).map((b) {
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
    await _savePrefs();
    await _saveBountyPrefs();
    notifyListeners();
    return RpgRewardResult(
      claimed: true,
      expGained: bounty.rewardExp,
      shardsGained: bounty.rewardShards,
      leveledUp: leveledUp,
    );
  }

  /// Grants bonus EXP & Star Shards for completing a Pomodoro focus session.
  Future<RpgRewardResult> claimFocusBonus({int minutes = 25}) async {
    final expGain = (minutes * 1.0).round().clamp(10, 60);
    final shardGain = (minutes * 0.6).round().clamp(5, 40);
    final leveledUp = _grantExp(expGain);
    _starShards += shardGain;
    await incrementBountyProgress(BountyType.focusSession);
    await _savePrefs();
    notifyListeners();
    return RpgRewardResult(
      claimed: true,
      expGained: expGain,
      shardsGained: shardGain,
      leveledUp: leveledUp,
    );
  }

  /// Small care bonus for plant sunbath / mist mini-actions.
  Future<RpgRewardResult> claimPlantCareBonus() async {
    const expGain = 8;
    const shardGain = 6;
    final leveledUp = _grantExp(expGain);
    _starShards += shardGain;
    await incrementBountyProgress(BountyType.waterPlant);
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
    await prefs.setInt(_kDungeonKeys, _dungeonKeys);
    await prefs.setInt(_kRaidKeys, _raidKeys);
    await prefs.setInt(_kHighestStage, _highestStage);
    await prefs.setString(_kWeeklyBossId, _weeklyBossId);
    await prefs.setInt(_kWeeklyBossHp, _weeklyBossHp);
    await prefs.setInt(_kWeeklyBossDefeats, _weeklyBossDefeats);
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
    _starShards += taskRewardShards;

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

    RpgGear? dropped;
    if (_random.nextDouble() < taskGearDropChance) {
      dropped = _generateRandomGear();
      await _insertGearItem(dropped);
    }

    await _savePrefs();
    notifyListeners();

    return RpgRewardResult(
      claimed: true,
      expGained: taskRewardExp,
      shardsGained: taskRewardShards,
      dungeonKeysGained: dungeonKeysGained,
      raidKeysGained: raidKeysGained,
      leveledUp: leveledUp,
      droppedGear: dropped,
    );
  }

  RpgGear _generateRandomGear({GearRarity? minRarity}) {
    final rarity = _rollRarity(minRarity: minRarity);
    final template = kGearTemplates[_random.nextInt(kGearTemplates.length)];
    final mult = rarity.statMultiplier;

    return RpgGear(
      id: _uuid.v4(),
      templateId: template.templateId,
      name: template.name,
      slot: template.slot,
      rarity: rarity,
      level: 1,
      atk: (template.baseAtk * mult).round(),
      hp: (template.baseHp * mult).round(),
      def: (template.baseDef * mult).round(),
      crit: (template.baseCrit * (1 + (rarity.index * 0.35))).round(),
      obtainedAt: DateTime.now(),
    );
  }

  GearRarity _rollRarity({GearRarity? minRarity}) {
    // Pool: Common 55%, Uncommon 25%, Rare 13%, Epic 5%, Legendary 2%
    final roll = _random.nextInt(100);
    GearRarity rolled;
    if (roll < 55) {
      rolled = GearRarity.common;
    } else if (roll < 80) {
      rolled = GearRarity.uncommon;
    } else if (roll < 93) {
      rolled = GearRarity.rare;
    } else if (roll < 98) {
      rolled = GearRarity.epic;
    } else {
      rolled = GearRarity.legendary;
    }

    if (minRarity != null && rolled.index < minRarity.index) {
      return minRarity;
    }
    return rolled;
  }

  Future<void> equipGear(String gearId) async {
    final targetIdx = _gear.indexWhere((g) => g.id == gearId);
    if (targetIdx < 0) return;
    final target = _gear[targetIdx];

    if (target.isEquipped) {
      await _updateGearItem(target.copyWith(isEquipped: false));
      notifyListeners();
      return;
    }

    for (final existing in List<RpgGear>.from(_gear)) {
      if (existing.isEquipped && existing.slot == target.slot) {
        await _updateGearItem(existing.copyWith(isEquipped: false));
      }
    }
    await _updateGearItem(target.copyWith(isEquipped: true));
    notifyListeners();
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
    await _savePrefs();
    notifyListeners();
    return true;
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
      final candidates = _gear.where((g) => g.slot == slot).toList();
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

  ({int count, int totalShards}) salvageExtrasPreview() {
    final extras = _gear.where(
      (g) =>
          !g.isEquipped &&
          (g.rarity == GearRarity.common || g.rarity == GearRarity.uncommon),
    );
    var count = 0;
    var totalShards = 0;
    for (final g in extras) {
      count += 1;
      totalShards += g.dismantleRewardShards;
    }
    return (count: count, totalShards: totalShards);
  }

  Future<({int count, int totalShards})> salvageExtras() async {
    final targets = _gear
        .where(
          (g) =>
              !g.isEquipped &&
              (g.rarity == GearRarity.common ||
                  g.rarity == GearRarity.uncommon),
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
    final roll = _random.nextInt(100);
    if (type == ShopItemType.mysteryGearBox) {
      // Min Uncommon: Uncommon 55%, Rare 30%, Epic 12%, Legendary 3%
      if (roll < 55) return GearRarity.uncommon;
      if (roll < 85) return GearRarity.rare;
      if (roll < 97) return GearRarity.epic;
      return GearRarity.legendary;
    }
    // Royal Star Chest (min Rare): Rare 58%, Epic 30%, Legendary 12%
    if (roll < 58) return GearRarity.rare;
    if (roll < 88) return GearRarity.epic;
    return GearRarity.legendary;
  }

  RpgGear _generateGearWithRarity(GearRarity rarity, {GearSlot? slot}) {
    final pool = slot == null
        ? kGearTemplates
        : kGearTemplates.where((t) => t.slot == slot).toList();
    final template = pool[_random.nextInt(pool.length)];
    final mult = rarity.statMultiplier;
    return RpgGear(
      id: _uuid.v4(),
      templateId: template.templateId,
      name: template.name,
      slot: template.slot,
      rarity: rarity,
      level: 1,
      atk: (template.baseAtk * mult).round(),
      hp: (template.baseHp * mult).round(),
      def: (template.baseDef * mult).round(),
      crit: (template.baseCrit * (1 + (rarity.index * 0.35))).round(),
      obtainedAt: DateTime.now(),
    );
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
      final isCrit = _random.nextInt(100) < totalCrit;
      final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
      final variance = 0.9 + (_random.nextInt(21) / 100.0); // 0.90..1.10
      var heroDmg = (baseHit * variance).round();
      if (isCrit) heroDmg = (heroDmg * 1.65).round();
      bossHp = math.max(0, bossHp - heroDmg);

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: true,
          damage: heroDmg,
          isCrit: isCrit,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: isCrit
              ? 'crit! you hit ${boss.name} for $heroDmg dmg!'
              : 'you strike ${boss.name} for $heroDmg dmg.',
        ),
      );

      if (bossHp <= 0) break;

      // Boss turn
      final bossBaseHit = math.max(5, boss.atk - (totalDef ~/ 2));
      final bossVar = 0.9 + (_random.nextInt(21) / 100.0);
      final bossDmg = (bossBaseHit * bossVar).round();
      heroHp = math.max(0, heroHp - bossDmg);

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: false,
          damage: bossDmg,
          isCrit: false,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: '${boss.name} counters for $bossDmg dmg.',
        ),
      );
    }

    final victory = bossHp <= 0;
    final totalDamageDealt = bossInitialHp - bossHp;

    var expGained = 0;
    var shardsGained = 0;
    var fertilizerGained = 0;
    var leveledUp = false;
    RpgGear? dropped;

    if (boss.isWeeklyRaid) {
      if (victory) {
        expGained = boss.rewardExp;
        shardsGained = boss.rewardShards;
        fertilizerGained = 1;
        _weeklyBossDefeats += 1;
        _weeklyBossHp = boss.maxHp; // Reset for next weekly raid
        dropped = _generateRandomGear(minRarity: GearRarity.rare);
        await _insertGearItem(dropped);
      } else {
        _weeklyBossHp = bossHp;
        expGained = 12;
        shardsGained = 8;
      }
    } else if (victory) {
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      final isFirstClear = boss.stage > _highestStage;
      if (isFirstClear) {
        _highestStage = boss.stage;
        fertilizerGained = 1;
        dropped = _generateRandomGear(minRarity: GearRarity.uncommon);
        await _insertGearItem(dropped);
      } else if (_random.nextDouble() < 0.45) {
        dropped = _generateRandomGear();
        await _insertGearItem(dropped);
      }
    } else {
      expGained = 8;
      shardsGained = 4;
    }

    leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
    if (victory) {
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
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }
}
