import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/codex_models.dart';
import '../models/plant_models.dart';
import '../models/rpg_models.dart';

export '../models/codex_models.dart';

typedef LoadCodexFn = Future<List<CodexDiscovery>> Function();
typedef UpsertCodexFn = Future<void> Function(CodexDiscovery entry);

class CodexProvider extends ChangeNotifier {
  CodexProvider({
    DatabaseHelper? dbHelper,
    LoadCodexFn? loadDiscoveries,
    UpsertCodexFn? upsertDiscovery,
  })  : _db = dbHelper ?? DatabaseHelper(),
        _loadOverride = loadDiscoveries,
        _upsertOverride = upsertDiscovery;

  static const Map<String, int> _rarityOrder = {
    'common': 0,
    'uncommon': 1,
    'rare': 2,
    'epic': 3,
    'secret': 4,
    'legendary': 5,
  };

  final DatabaseHelper _db;
  final LoadCodexFn? _loadOverride;
  final UpsertCodexFn? _upsertOverride;

  final Map<String, CodexDiscovery> _discoveries = {};

  List<CodexDiscovery> get discoveries => List.unmodifiable(_discoveries.values);

  static String _key(CodexEntryType type, String id) => '${type.name}::$id';

  CodexDiscovery? discoveryFor(CodexEntryType type, String id) =>
      _discoveries[_key(type, id)];

  bool isDiscovered(CodexEntryType type, String id) =>
      _discoveries.containsKey(_key(type, id));

  static List<GearTemplate> get gearCatalog => kGearTemplates
      .where((t) => t.slot != GearSlot.companion)
      .toList(growable: false);

  static List<GearTemplate> get companionCatalog => kGearTemplates
      .where((t) => t.slot == GearSlot.companion)
      .toList(growable: false);

  static final plantsByRarity = List<FlowerSpecies>.unmodifiable(
    [...kFlowerCatalog]..sort((a, b) {
      final rank = b.rarity.index.compareTo(a.rarity.index);
      return rank != 0 ? rank : a.name.compareTo(b.name);
    }),
  );

  /// Rank by the best discovery, even if the item has since been dismantled.
  List<GearTemplate> gearByRarity({bool companions = false}) {
    final type = companions ? CodexEntryType.companion : CodexEntryType.gear;
    final catalog = companions ? companionCatalog : gearCatalog;
    final ranks = {
      for (final t in catalog)
        t.templateId:
            _rarityOrder[discoveryFor(type, t.templateId)?.bestRarity] ?? -1,
    };
    return catalog..sort((a, b) {
      final rank = ranks[b.templateId]!.compareTo(ranks[a.templateId]!);
      if (rank != 0) return rank;
      final name = a.name.compareTo(b.name);
      return name != 0 ? name : a.templateId.compareTo(b.templateId);
    });
  }

  int get totalPlantsCount => kFlowerCatalog.length;
  int get totalGearCount => gearCatalog.length;
  int get totalCompanionsCount => companionCatalog.length;
  int get totalItemsCount => kCodexItems.length;
  int get totalBossesCount => kCodexBosses.length;

  int get totalCatalogCount =>
      totalPlantsCount +
      totalGearCount +
      totalCompanionsCount +
      totalItemsCount +
      totalBossesCount;

  int get discoveredPlantsCount => kFlowerCatalog
      .where((p) => isDiscovered(CodexEntryType.plant, p.id))
      .length;

  int get discoveredGearCount => gearCatalog
      .where((g) => isDiscovered(CodexEntryType.gear, g.templateId))
      .length;

  int get discoveredCompanionsCount => companionCatalog
      .where((c) => isDiscovered(CodexEntryType.companion, c.templateId))
      .length;

  int get discoveredItemsCount => kCodexItems
      .where((i) => isDiscovered(CodexEntryType.item, i.id))
      .length;

  int get discoveredBossesCount => kCodexBosses
      .where((b) => isDiscovered(CodexEntryType.boss, b.id))
      .length;

  int get discoveredCount =>
      discoveredPlantsCount +
      discoveredGearCount +
      discoveredCompanionsCount +
      discoveredItemsCount +
      discoveredBossesCount;

  double get discoveryProgress => totalCatalogCount == 0
      ? 0.0
      : (discoveredCount / totalCatalogCount).clamp(0.0, 1.0);

  int get discoveryPercent => (discoveryProgress * 100).round();

  Future<void> load() async {
    final rows = _loadOverride != null
        ? await _loadOverride()
        : (await (await _db.database).query('codex_discoveries'))
            .map(CodexDiscovery.fromMap)
            .toList();
    _discoveries
      ..clear()
      ..addEntries(rows.map((d) => MapEntry(d.key, d)));
    notifyListeners();
  }

  Future<void> _saveDiscovery(CodexDiscovery entry) async {
    if (_upsertOverride != null) {
      await _upsertOverride(entry);
    } else {
      final db = await _db.database;
      await db.insert(
        'codex_discoveries',
        entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    _discoveries[entry.key] = entry;
  }

  /// Records obtaining an entry (new or repeat). Keeps highest rarity & rating.
  Future<bool> recordDiscovery({
    required CodexEntryType type,
    required String entryId,
    String? rarity,
    int rating = 1,
    int amount = 1,
    DateTime? obtainedAt,
  }) async {
    if (entryId.isEmpty || amount <= 0) return false;
    final key = _key(type, entryId);
    final existing = _discoveries[key];
    final now = obtainedAt ?? DateTime.now();

    if (existing == null) {
      final created = CodexDiscovery(
        entryType: type,
        entryId: entryId,
        firstUnlockedAt: now,
        timesObtained: amount,
        bestRarity: rarity,
        bestRating: rating.clamp(1, RpgGear.maxRating),
      );
      await _saveDiscovery(created);
      notifyListeners();
      return true;
    }

    var bestRarity = existing.bestRarity;
    if (rarity != null) {
      final prevRank = _rarityOrder[bestRarity] ?? -1;
      final newRank = _rarityOrder[rarity] ?? -1;
      if (newRank > prevRank) {
        bestRarity = rarity;
      }
    }
    final bestRating = rating > existing.bestRating
        ? rating.clamp(1, RpgGear.maxRating)
        : existing.bestRating;

    final updated = existing.copyWith(
      timesObtained: existing.timesObtained + amount,
      bestRarity: bestRarity,
      bestRating: bestRating,
    );
    await _saveDiscovery(updated);
    notifyListeners();
    return false;
  }

  Future<bool> recordGear(RpgGear gear) => recordDiscovery(
        type: gear.slot == GearSlot.companion
            ? CodexEntryType.companion
            : CodexEntryType.gear,
        entryId: gear.templateId,
        rarity: gear.rarity.name,
        rating: gear.rating,
        obtainedAt: gear.obtainedAt,
      );

  Future<bool> recordPlant(HarvestedPlant harvest) => recordDiscovery(
        type: CodexEntryType.plant,
        entryId: harvest.speciesId,
        rarity: harvest.rarity.name,
        obtainedAt: harvest.harvestedAt,
      );

  Future<bool> recordItem(String itemId, {int amount = 1}) => recordDiscovery(
        type: CodexEntryType.item,
        entryId: itemId,
        amount: amount,
      );

  Future<bool> recordBossDefeat(String bossId) => recordDiscovery(
        type: CodexEntryType.boss,
        entryId: bossId,
        amount: 1,
      );

  /// Backfills any already-owned plants, gear, or inventory items that aren't
  /// yet in `codex_discoveries` (safe to run at startup / restore).
  Future<void> syncFromExistingData({
    required List<HarvestedPlant> harvests,
    required List<RpgGear> gear,
    int starShards = 0,
    int dungeonKeys = 0,
    int raidKeys = 0,
    int fertilizerTickets = 0,
    int starPrisms = 0,
  }) async {
    var changed = false;

    for (final h in harvests) {
      if (!isDiscovered(CodexEntryType.plant, h.speciesId)) {
        await _saveDiscovery(
          CodexDiscovery(
            entryType: CodexEntryType.plant,
            entryId: h.speciesId,
            firstUnlockedAt: h.harvestedAt,
            timesObtained: harvests.where((x) => x.speciesId == h.speciesId).length,
            bestRarity: h.rarity.name,
          ),
        );
        changed = true;
      }
    }

    for (final g in gear) {
      final type = g.slot == GearSlot.companion
          ? CodexEntryType.companion
          : CodexEntryType.gear;
      final existing = discoveryFor(type, g.templateId);
      if (existing == null) {
        await _saveDiscovery(
          CodexDiscovery(
            entryType: type,
            entryId: g.templateId,
            firstUnlockedAt: g.obtainedAt,
            timesObtained: 1,
            bestRarity: g.rarity.name,
            bestRating: g.rating,
          ),
        );
        changed = true;
      } else {
        final prevRank = _rarityOrder[existing.bestRarity] ?? -1;
        final newRank = _rarityOrder[g.rarity.name] ?? -1;
        final nextRarity = newRank > prevRank ? g.rarity.name : existing.bestRarity;
        final nextRating =
            g.rating > existing.bestRating ? g.rating : existing.bestRating;
        if (nextRarity != existing.bestRarity ||
            nextRating != existing.bestRating) {
          await _saveDiscovery(
            existing.copyWith(bestRarity: nextRarity, bestRating: nextRating),
          );
          changed = true;
        }
      }
    }

    final initialItems = <String, int>{
      if (starShards > 0) 'star_shard': starShards,
      if (dungeonKeys > 0) 'dungeon_key': dungeonKeys,
      if (raidKeys > 0) 'raid_key': raidKeys,
      if (fertilizerTickets > 0) 'fertilizer': fertilizerTickets,
      if (starPrisms > 0) 'star_prism': starPrisms,
    };
    for (final entry in initialItems.entries) {
      if (!isDiscovered(CodexEntryType.item, entry.key)) {
        await _saveDiscovery(
          CodexDiscovery(
            entryType: CodexEntryType.item,
            entryId: entry.key,
            firstUnlockedAt: DateTime.now(),
            timesObtained: entry.value,
          ),
        );
        changed = true;
      }
    }

    if (changed) notifyListeners();
  }
}
