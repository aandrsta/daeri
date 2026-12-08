import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/plant_models.dart';

export '../models/plant_models.dart';

enum PlantStage { seedling, sprout, growing, blooming, thriving }

class WaterResult {
  const WaterResult({
    required this.watered,
    this.earnedFertilizer = false,
  });

  final bool watered;
  final bool earnedFertilizer;
}

class HarvestResult {
  const HarvestResult({
    required this.harvestedRecord,
    required this.harvestedSpecies,
    required this.nextSpecies,
    required this.isFirstHarvestOfSpecies,
    required this.isNextSeedNewDiscovery,
  });

  final HarvestedPlant harvestedRecord;
  final FlowerSpecies harvestedSpecies;
  final FlowerSpecies nextSpecies;
  final bool isFirstHarvestOfSpecies;
  final bool isNextSeedNewDiscovery;
}

class RerollResult {
  const RerollResult({
    required this.previousSpecies,
    required this.newSpecies,
    required this.isNewDiscovery,
  });

  final FlowerSpecies previousSpecies;
  final FlowerSpecies newSpecies;
  final bool isNewDiscovery;
}

typedef LoadHarvestsFn = Future<List<HarvestedPlant>> Function();
typedef InsertHarvestFn = Future<void> Function(HarvestedPlant record);

class PlantProvider extends ChangeNotifier {
  PlantProvider({
    math.Random? random,
    DatabaseHelper? dbHelper,
    LoadHarvestsFn? loadHarvests,
    InsertHarvestFn? insertHarvest,
  })  : _random = random ?? math.Random(),
        _db = dbHelper ?? DatabaseHelper(),
        _loadHarvestsOverride = loadHarvests,
        _insertHarvestOverride = insertHarvest;

  static const int harvestThreshold = 30;
  static const int sproutThreshold = 5;
  static const int growingThreshold = 12;
  static const int bloomingThreshold = 20;
  static const int watersPerFertilizer = 15;
  static const int fertilizerBoostWaters = 3;
  static const int morningMistBoostWaters = 1;
  static const int sunbeamBottleBoostWaters = 2;
  static const int sunbeamBottleBonusExp = 10;
  static const int rarePityThreshold = 4; // guarantees Rare+ on 4th pull
  static const int epicPityThreshold = 8; // guarantees Epic/Secret on 8th pull

  static const _kWaterPoints = 'plant_water_points';
  static const _kLastWatered = 'plant_last_watered_date';
  static const _kStreak = 'plant_streak';
  static const _kBestStreak = 'plant_best_streak';
  static const _kPreWiltStreak = 'plant_pre_wilt_streak';
  static const _kCurrentSpeciesId = 'plant_current_species_id';
  static const _kTotalWatersAllTime = 'plant_total_waters_all_time';
  static const _kTotalHarvests = 'plant_total_harvests';
  static const _kGachaPity = 'plant_gacha_pity';
  static const _kGachaEpicPity = 'plant_gacha_epic_pity';
  static const _kFertilizerTickets = 'plant_fertilizer_tickets';
  static const _kMorningMistCount = 'plant_morning_mist_count';
  static const _kSunbeamBottleCount = 'plant_sunbeam_bottle_count';
  static const _kPotSkinId = 'plant_pot_skin_id';
  static const _kShelfStyleId = 'plant_shelf_style_id';
  static const _kBouquetSpecies = 'plant_bouquet_species';
  static const _kBouquetBuff = 'plant_bouquet_buff';

  final math.Random _random;
  final DatabaseHelper _db;
  final LoadHarvestsFn? _loadHarvestsOverride;
  final InsertHarvestFn? _insertHarvestOverride;
  final _uuid = const Uuid();

  int _waterPoints = 0;
  String? _lastWateredDate; // YYYY-MM-DD
  int _streak = 0;
  int _bestStreak = 0;
  int _preWiltStreak = 0;

  String _currentSpeciesId = kFlowerCatalog.first.id;
  int _totalWatersAllTime = 0;
  int _totalHarvests = 0;
  int _gachaPity = 0; // consecutive common pulls without rare+
  int _gachaEpicPity = 0; // consecutive pulls without epic/secret
  int _fertilizerTickets = 0;
  int _morningMistCount = 0;
  int _sunbeamBottleCount = 0;
  String _selectedPotSkinId = kPotSkins.first.id;
  String _selectedShelfStyleId = kShelfStyles.first.id;
  List<String> _bouquetSpeciesIds = [];
  BouquetBuffType _bouquetBuff = BouquetBuffType.crit;
  List<HarvestedPlant> _harvests = [];

  int get waterPoints => _waterPoints;
  String? get lastWateredDate => _lastWateredDate;
  int get streak => _streak;
  int get bestStreak => _bestStreak;

  String get currentSpeciesId => _currentSpeciesId;
  FlowerSpecies get currentSpecies => findFlowerSpecies(_currentSpeciesId);
  int get totalWatersAllTime => _totalWatersAllTime;
  int get totalHarvests => _totalHarvests;
  int get gachaPity => _gachaPity;
  int get gachaEpicPity => _gachaEpicPity;
  int get fertilizerTickets => _fertilizerTickets;
  int get morningMistCount => _morningMistCount;
  int get sunbeamBottleCount => _sunbeamBottleCount;
  String get selectedPotSkinId => _selectedPotSkinId;
  String get selectedShelfStyleId => _selectedShelfStyleId;
  PotSkin get selectedPotSkin => findPotSkin(_selectedPotSkinId);
  ShelfStyle get selectedShelfStyle => findShelfStyle(_selectedShelfStyleId);
  FlowerBouquet get bouquet => FlowerBouquet(
        speciesIds: List.unmodifiable(_bouquetSpeciesIds),
        buff: _bouquetBuff,
      );
  bool get hasActiveBouquet => _bouquetSpeciesIds.length == 3;
  List<FlowerSpecies> get unlockedSpecies => kFlowerCatalog
      .where((s) => isSpeciesUnlocked(s.id))
      .toList(growable: false);
  List<HarvestedPlant> get harvests => List.unmodifiable(_harvests);

  bool get canHarvest => _waterPoints >= harvestThreshold;

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  bool get wateredToday => _lastWateredDate == _todayKey;

  bool get isWilted {
    if (_lastWateredDate == null) return false;
    final last = DateTime.tryParse(_lastWateredDate!);
    if (last == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(last).inDays >= 2;
  }

  PlantStage get stage {
    if (_waterPoints >= harvestThreshold) return PlantStage.thriving;
    if (_waterPoints >= bloomingThreshold) return PlantStage.blooming;
    if (_waterPoints >= growingThreshold) return PlantStage.growing;
    if (_waterPoints >= sproutThreshold) return PlantStage.sprout;
    return PlantStage.seedling;
  }

  String get stageLabel => switch (stage) {
        PlantStage.seedling => 'seedling',
        PlantStage.sprout => 'sprout',
        PlantStage.growing => 'growing',
        PlantStage.blooming => 'blooming',
        PlantStage.thriving => 'thriving',
      };

  String get stageEmoji => switch (stage) {
        PlantStage.seedling => '🌱',
        PlantStage.sprout => '🌿',
        PlantStage.growing => '🪴',
        PlantStage.blooming => '🌷',
        PlantStage.thriving => '🌸',
      };

  String get currentSvgAsset {
    if (isWilted) return kPotWiltedSvg;
    return switch (stage) {
      PlantStage.seedling => kPotSeedlingSvg,
      PlantStage.sprout => kPotSproutSvg,
      PlantStage.growing => kPotGrowingSvg,
      PlantStage.blooming || PlantStage.thriving => currentSpecies.svgAsset,
    };
  }

  String svgAssetForStage(PlantStage targetStage) {
    return switch (targetStage) {
      PlantStage.seedling => kPotSeedlingSvg,
      PlantStage.sprout => kPotSproutSvg,
      PlantStage.growing => kPotGrowingSvg,
      PlantStage.blooming || PlantStage.thriving => currentSpecies.svgAsset,
    };
  }

  int get nextMilestonePoints => switch (stage) {
        PlantStage.seedling => sproutThreshold,
        PlantStage.sprout => growingThreshold,
        PlantStage.growing => bloomingThreshold,
        PlantStage.blooming => harvestThreshold,
        PlantStage.thriving => harvestThreshold,
      };

  double get stageProgress {
    final prev = switch (stage) {
      PlantStage.seedling => 0,
      PlantStage.sprout => sproutThreshold,
      PlantStage.growing => growingThreshold,
      PlantStage.blooming => bloomingThreshold,
      PlantStage.thriving => harvestThreshold,
    };
    if (stage == PlantStage.thriving) return 1.0;
    final span = nextMilestonePoints - prev;
    return ((_waterPoints - prev) / span).clamp(0.0, 1.0);
  }

  Map<String, int> get harvestCountsBySpecies {
    final counts = <String, int>{};
    for (final h in _harvests) {
      counts[h.speciesId] = (counts[h.speciesId] ?? 0) + 1;
    }
    return counts;
  }

  int harvestCountFor(String speciesId) =>
      harvestCountsBySpecies[speciesId] ?? 0;

  bool isSpeciesUnlocked(String speciesId) => harvestCountFor(speciesId) > 0;

  int get unlockedSpeciesCount => harvestCountsBySpecies.keys.length;

  int get watersUntilNextFertilizer {
    final rem = _totalWatersAllTime % watersPerFertilizer;
    return rem == 0 ? watersPerFertilizer : watersPerFertilizer - rem;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _waterPoints = prefs.getInt(_kWaterPoints) ?? 0;
    _lastWateredDate = prefs.getString(_kLastWatered);
    _streak = prefs.getInt(_kStreak) ?? 0;
    _bestStreak = prefs.getInt(_kBestStreak) ?? 0;

    _currentSpeciesId =
        prefs.getString(_kCurrentSpeciesId) ?? kFlowerCatalog.first.id;
    _totalWatersAllTime =
        prefs.getInt(_kTotalWatersAllTime) ?? _waterPoints;
    _totalHarvests = prefs.getInt(_kTotalHarvests) ?? 0;
    _gachaPity = prefs.getInt(_kGachaPity) ?? 0;
    _gachaEpicPity = prefs.getInt(_kGachaEpicPity) ?? 0;
    _fertilizerTickets = prefs.getInt(_kFertilizerTickets) ?? 0;
    _morningMistCount = prefs.getInt(_kMorningMistCount) ?? 0;
    _sunbeamBottleCount = prefs.getInt(_kSunbeamBottleCount) ?? 0;
    _preWiltStreak = prefs.getInt(_kPreWiltStreak) ?? 0;
    _selectedPotSkinId = prefs.getString(_kPotSkinId) ?? kPotSkins.first.id;
    _selectedShelfStyleId =
        prefs.getString(_kShelfStyleId) ?? kShelfStyles.first.id;
    _bouquetBuff = BouquetBuffType.fromString(prefs.getString(_kBouquetBuff));
    _bouquetSpeciesIds = [];
    final rawBouquet = prefs.getString(_kBouquetSpecies);
    if (rawBouquet != null && rawBouquet.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBouquet) as List<dynamic>;
        _bouquetSpeciesIds = decoded.map((e) => e.toString()).take(3).toList();
      } catch (_) {}
    }

    // Persist initialized species/all-time waters on first v2 load
    if (!prefs.containsKey(_kCurrentSpeciesId)) {
      await prefs.setString(_kCurrentSpeciesId, _currentSpeciesId);
    }
    if (!prefs.containsKey(_kTotalWatersAllTime)) {
      await prefs.setInt(_kTotalWatersAllTime, _totalWatersAllTime);
    }

    // Reset streak if missed > 1 day (preserve pre-wilt streak for Morning Mist revive)
    if (_lastWateredDate != null) {
      final last = DateTime.tryParse(_lastWateredDate!);
      if (last != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        if (today.difference(last).inDays > 1 && _streak > 0) {
          _preWiltStreak = _streak;
          _streak = 0;
          await prefs.setInt(_kPreWiltStreak, _preWiltStreak);
          await prefs.setInt(_kStreak, 0);
        }
      }
    }

    await _loadHarvestsFromDb();
    notifyListeners();
  }

  Future<void> _loadHarvestsFromDb() async {
    if (_loadHarvestsOverride != null) {
      _harvests = List<HarvestedPlant>.from(await _loadHarvestsOverride());
    } else {
      final db = await _db.database;
      final rows = await db.query(
        'harvested_plants',
        orderBy: 'harvested_at DESC',
      );
      _harvests = rows.map(HarvestedPlant.fromMap).toList();
    }
    if (_harvests.length > _totalHarvests) {
      _totalHarvests = _harvests.length;
    }
  }

  Future<bool> waterPlant() async {
    final result = await waterPlantWithResult();
    return result.watered;
  }

  Future<WaterResult> waterPlantWithResult() async {
    if (wateredToday) return const WaterResult(watered: false);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterdayKey = DateFormat(
      'yyyy-MM-dd',
    ).format(today.subtract(const Duration(days: 1)));

    if (_lastWateredDate == yesterdayKey) {
      _streak += 1;
    } else {
      _streak = 1;
    }
    if (_streak > _bestStreak) {
      _bestStreak = _streak;
    }

    _waterPoints += 1;
    _totalWatersAllTime += 1;
    _lastWateredDate = _todayKey;

    var earnedFertilizer = false;
    if (_totalWatersAllTime % watersPerFertilizer == 0) {
      _fertilizerTickets += 1;
      earnedFertilizer = true;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kWaterPoints, _waterPoints);
    await prefs.setString(_kLastWatered, _lastWateredDate!);
    await prefs.setInt(_kStreak, _streak);
    await prefs.setInt(_kBestStreak, _bestStreak);
    await prefs.setInt(_kTotalWatersAllTime, _totalWatersAllTime);
    await prefs.setInt(_kFertilizerTickets, _fertilizerTickets);

    notifyListeners();
    return WaterResult(watered: true, earnedFertilizer: earnedFertilizer);
  }

  Future<HarvestResult?> harvestPlant() async {
    if (!canHarvest) return null;

    final harvestedSpecies = currentSpecies;
    final wasAlreadyUnlocked = isSpeciesUnlocked(harvestedSpecies.id);
    final watersUsed = _waterPoints;
    final streakAtHarvest = _streak;

    final record = HarvestedPlant(
      id: _uuid.v4(),
      speciesId: harvestedSpecies.id,
      rarity: harvestedSpecies.rarity,
      watersUsed: watersUsed,
      streakAtHarvest: streakAtHarvest,
      harvestedAt: DateTime.now(),
    );

    if (_insertHarvestOverride != null) {
      await _insertHarvestOverride(record);
    } else {
      final db = await _db.database;
      await db.insert('harvested_plants', record.toMap());
    }
    _harvests.insert(0, record);

    _totalHarvests += 1;
    _waterPoints = 0;

    final nextSpecies = _rollNextSpecies();
    _currentSpeciesId = nextSpecies.id;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kWaterPoints, _waterPoints);
    await prefs.setInt(_kTotalHarvests, _totalHarvests);
    await prefs.setString(_kCurrentSpeciesId, _currentSpeciesId);
    await prefs.setInt(_kGachaPity, _gachaPity);
    await prefs.setInt(_kGachaEpicPity, _gachaEpicPity);

    notifyListeners();
    return HarvestResult(
      harvestedRecord: record,
      harvestedSpecies: harvestedSpecies,
      nextSpecies: nextSpecies,
      isFirstHarvestOfSpecies: !wasAlreadyUnlocked,
      isNextSeedNewDiscovery: !isSpeciesUnlocked(nextSpecies.id),
    );
  }

  Future<bool> useFertilizerToBoost() async {
    if (_fertilizerTickets <= 0 || canHarvest) return false;
    _fertilizerTickets -= 1;
    _waterPoints += fertilizerBoostWaters;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFertilizerTickets, _fertilizerTickets);
    await prefs.setInt(_kWaterPoints, _waterPoints);

    notifyListeners();
    return true;
  }

  Future<RerollResult?> rerollSeedWithFertilizer() async {
    if (_fertilizerTickets <= 0) return null;
    final previousSpecies = currentSpecies;
    _fertilizerTickets -= 1;

    final nextSpecies = _rollNextSpecies(excludeSpeciesId: previousSpecies.id);
    _currentSpeciesId = nextSpecies.id;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFertilizerTickets, _fertilizerTickets);
    await prefs.setString(_kCurrentSpeciesId, _currentSpeciesId);
    await prefs.setInt(_kGachaPity, _gachaPity);
    await prefs.setInt(_kGachaEpicPity, _gachaEpicPity);

    notifyListeners();
    return RerollResult(
      previousSpecies: previousSpecies,
      newSpecies: nextSpecies,
      isNewDiscovery: !isSpeciesUnlocked(nextSpecies.id),
    );
  }

  Future<void> grantFertilizerTickets(int count) async {
    if (count <= 0) return;
    _fertilizerTickets += count;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFertilizerTickets, _fertilizerTickets);
    notifyListeners();
  }

  Future<void> grantMorningMist(int count) async {
    if (count <= 0) return;
    _morningMistCount += count;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kMorningMistCount, _morningMistCount);
    notifyListeners();
  }

  Future<void> grantSunbeamBottle(int count) async {
    if (count <= 0) return;
    _sunbeamBottleCount += count;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSunbeamBottleCount, _sunbeamBottleCount);
    notifyListeners();
  }

  Future<bool> selectPotSkin(String skinId) async {
    final skin = findPotSkin(skinId);
    if (_totalHarvests < skin.requiredHarvests) return false;
    _selectedPotSkinId = skin.id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPotSkinId, _selectedPotSkinId);
    notifyListeners();
    return true;
  }

  Future<bool> selectShelfStyle(String styleId) async {
    final style = findShelfStyle(styleId);
    if (_totalHarvests < style.requiredHarvests) return false;
    _selectedShelfStyleId = style.id;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kShelfStyleId, _selectedShelfStyleId);
    notifyListeners();
    return true;
  }

  /// Consumable item: Morning Mist (+1 growth and revives wilted plant without
  /// resetting plant streak).
  Future<({bool used, bool revived})> useMorningMist() async {
    if (_morningMistCount <= 0) return (used: false, revived: false);
    final wasWilted = isWilted;
    if (!wasWilted && canHarvest) return (used: false, revived: false);

    _morningMistCount -= 1;
    if (!canHarvest) {
      _waterPoints += morningMistBoostWaters;
    }

    final prefs = await SharedPreferences.getInstance();
    if (wasWilted) {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 1));
      _lastWateredDate = DateFormat('yyyy-MM-dd').format(yesterday);
      if (_streak == 0 && _preWiltStreak > 0) {
        _streak = _preWiltStreak;
      }
      _preWiltStreak = 0;
      await prefs.setString(_kLastWatered, _lastWateredDate!);
      await prefs.setInt(_kStreak, _streak);
      await prefs.setInt(_kPreWiltStreak, 0);
    }

    await prefs.setInt(_kMorningMistCount, _morningMistCount);
    await prefs.setInt(_kWaterPoints, _waterPoints);
    notifyListeners();
    return (used: true, revived: wasWilted);
  }

  /// Arranges 3 harvested flower species into the Cozy Flower Bouquet Shelf
  /// and selects its passive buff (`+2% crit` or `+5% exp`).
  Future<bool> setBouquet(
    List<String> speciesIds,
    BouquetBuffType buff,
  ) async {
    if (speciesIds.length != 3) return false;
    for (final id in speciesIds) {
      if (!isSpeciesUnlocked(id)) return false;
    }
    _bouquetSpeciesIds = List<String>.from(speciesIds);
    _bouquetBuff = buff;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBouquetSpecies, jsonEncode(_bouquetSpeciesIds));
    await prefs.setString(_kBouquetBuff, _bouquetBuff.name);
    notifyListeners();
    return true;
  }

  Future<void> clearBouquet() async {
    _bouquetSpeciesIds = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kBouquetSpecies);
    notifyListeners();
  }

  /// Consumable item: Sunbeam Bottle (+2 growth; caller also awards +10 hero exp).
  Future<bool> useSunbeamBottle() async {
    if (_sunbeamBottleCount <= 0 || canHarvest) return false;
    _sunbeamBottleCount -= 1;
    _waterPoints += sunbeamBottleBoostWaters;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSunbeamBottleCount, _sunbeamBottleCount);
    await prefs.setInt(_kWaterPoints, _waterPoints);
    notifyListeners();
    return true;
  }

  /// Weighted gacha roll with hard-mode dual pity:
  /// - 8th pull without Epic/Secret (`_gachaEpicPity >= 7`) guarantees Epic/Secret.
  /// - 4th pull after 3 consecutive Commons (`_gachaPity >= 3`) guarantees Rare+.
  FlowerSpecies _rollNextSpecies({String? excludeSpeciesId}) {
    final rarity = _rollRarityWithPity();

    switch (rarity) {
      case FlowerRarity.common:
        _gachaPity += 1;
        _gachaEpicPity += 1;
      case FlowerRarity.rare:
        _gachaPity = 0;
        _gachaEpicPity += 1;
      case FlowerRarity.epic:
      case FlowerRarity.secret:
        _gachaPity = 0;
        _gachaEpicPity = 0;
    }

    final candidates = kFlowerCatalog.where((s) => s.rarity == rarity).toList();
    if (excludeSpeciesId != null && candidates.length > 1) {
      candidates.removeWhere((s) => s.id == excludeSpeciesId);
    }
    return candidates[_random.nextInt(candidates.length)];
  }

  FlowerRarity _rollRarityWithPity() {
    if (_gachaEpicPity >= epicPityThreshold - 1) {
      // 80% Epic, 20% Secret (preserves 12:3 ratio)
      final roll = _random.nextInt(15);
      return roll < 12 ? FlowerRarity.epic : FlowerRarity.secret;
    }
    if (_gachaPity >= rarePityThreshold - 1) {
      // Preserves 27:12:3 ratio (total 42)
      final roll = _random.nextInt(42);
      if (roll < 27) return FlowerRarity.rare;
      if (roll < 39) return FlowerRarity.epic;
      return FlowerRarity.secret;
    }

    // Hard-mode weights: Common 58%, Rare 27%, Epic 12%, Secret 3%
    final roll = _random.nextInt(100);
    if (roll < 58) return FlowerRarity.common;
    if (roll < 85) return FlowerRarity.rare;
    if (roll < 97) return FlowerRarity.epic;
    return FlowerRarity.secret;
  }
}
