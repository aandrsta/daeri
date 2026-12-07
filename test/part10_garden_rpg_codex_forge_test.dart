import 'dart:io';
import 'dart:math' as math;

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/utils/daeri_cache.dart';
import 'package:daeri/features/codex/codex_screen.dart';
import 'package:daeri/features/plant/plant_screen.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _FakeMigrationDb implements Database {
  final List<String> executedSql = [];
  final List<Map<String, dynamic>> insertedCodex = [];
  final List<Map<String, dynamic>> plantRows;
  final List<Map<String, dynamic>> gearRows;

  _FakeMigrationDb({
    required this.plantRows,
    required this.gearRows,
  });

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(rpg_gear)')) {
      return [
        {'name': 'id'},
        {'name': 'template_id'},
        {'name': 'level'},
      ];
    }
    return const [];
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    if (table == 'harvested_plants') return plantRows;
    if (table == 'rpg_gear') return gearRows;
    return const [];
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    if (table == 'codex_discoveries') {
      insertedCodex.add(Map<String, dynamic>.from(values));
    }
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SeqRandom implements math.Random {
  _SeqRandom({
    List<int>? ints,
    List<double>? doubles,
  })  : _ints = ints ?? const [0],
        _doubles = doubles ?? const [0.5];

  final List<int> _ints;
  final List<double> _doubles;
  int _i = 0;
  int _d = 0;

  @override
  int nextInt(int max) {
    final v = _ints[_i % _ints.length];
    _i++;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() {
    final v = _doubles[_d % _doubles.length];
    _d++;
    return v;
  }
}

class _FakeJournalProvider extends JournalProvider {
  @override
  List<EntryModel> get entries => const [];
}

class _FakeHabitProvider extends HabitProvider {
  @override
  List<HabitModel> get habits => const [];
}

class _FakeTodoProvider extends TodoProvider {
  @override
  List<TodoModel> get todos => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 10 — Garden Rebalance & Consumables', () {
    test('catalog has 15 species and stages follow 30-water hard mode curve', () async {
      expect(kFlowerCatalog.length, 15);
      final store = <HarvestedPlant>[];
      final plant = PlantProvider(
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );

      Future<void> checkStage(int waters, PlantStage expected) async {
        SharedPreferences.setMockInitialValues({'plant_water_points': waters});
        await plant.load();
        expect(plant.stage, expected, reason: 'waters=$waters');
      }

      await checkStage(0, PlantStage.seedling);
      await checkStage(4, PlantStage.seedling);
      await checkStage(5, PlantStage.sprout);
      await checkStage(11, PlantStage.sprout);
      await checkStage(12, PlantStage.growing);
      await checkStage(19, PlantStage.growing);
      await checkStage(20, PlantStage.blooming);
      await checkStage(29, PlantStage.blooming);
      expect(plant.canHarvest, isFalse);
      await checkStage(30, PlantStage.thriving);
      expect(plant.canHarvest, isTrue);
    });

    test('morning mist revives wilted plant while restoring streak and +1 growth', () async {
      final threeDaysAgo = DateFormat('yyyy-MM-dd').format(
        DateTime.now().subtract(const Duration(days: 3)),
      );
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 8,
        'plant_last_watered_date': threeDaysAgo,
        'plant_streak': 9,
        'plant_morning_mist_count': 1,
      });
      final plant = PlantProvider(
        loadHarvests: () async => const [],
        insertHarvest: (_) async {},
      );
      await plant.load();

      expect(plant.isWilted, isTrue);
      expect(plant.streak, 0); // reset on load, saved in pre-wilt streak

      final res = await plant.useMorningMist();
      expect(res.used, isTrue);
      expect(res.revived, isTrue);
      expect(plant.isWilted, isFalse);
      expect(plant.wateredToday, isFalse);
      expect(plant.streak, 9);
      expect(plant.waterPoints, 9);
      expect(plant.morningMistCount, 0);
    });

    test('sunbeam bottle grants +2 growth and fertilizer earns every 15 waters', () async {
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 14,
        'plant_total_waters_all_time': 14,
        'plant_fertilizer_tickets': 0,
        'plant_sunbeam_bottle_count': 1,
      });
      final plant = PlantProvider(
        loadHarvests: () async => const [],
        insertHarvest: (_) async {},
      );
      await plant.load();

      final waterRes = await plant.waterPlantWithResult();
      expect(waterRes.watered, isTrue);
      expect(waterRes.earnedFertilizer, isTrue);
      expect(plant.fertilizerTickets, 1);
      expect(plant.waterPoints, 15);

      final usedSun = await plant.useSunbeamBottle();
      expect(usedSun, isTrue);
      expect(plant.waterPoints, 17);
      expect(plant.sunbeamBottleCount, 0);
    });

    test('hard mode plant gacha pity guarantees Rare+ on 4th pull and Epic/Secret on 8th', () async {
      final store = <HarvestedPlant>[];
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 30,
        'plant_current_species_id': 'sakura_blossom',
        'plant_fertilizer_tickets': 10,
      });
      final plant = PlantProvider(
        random: _SeqRandom(ints: [0]),
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      // Pull 1..3 -> Common
      final h1 = await plant.harvestPlant();
      expect(h1!.nextSpecies.rarity, FlowerRarity.common);
      expect((await plant.rerollSeedWithFertilizer())!.newSpecies.rarity, FlowerRarity.common);
      expect((await plant.rerollSeedWithFertilizer())!.newSpecies.rarity, FlowerRarity.common);
      expect(plant.gachaPity, 3);
      expect(plant.gachaEpicPity, 3);

      // Pull 4 -> Rare+ pity triggers
      final r4 = await plant.rerollSeedWithFertilizer();
      expect(r4!.newSpecies.rarity, FlowerRarity.rare);
      expect(plant.gachaPity, 0);
      expect(plant.gachaEpicPity, 4);

      // Pull 5..7 -> Common (epicPity reaches 7)
      await plant.rerollSeedWithFertilizer();
      await plant.rerollSeedWithFertilizer();
      await plant.rerollSeedWithFertilizer();
      expect(plant.gachaEpicPity, 7);

      // Pull 8 -> Epic/Secret pity triggers
      final r8 = await plant.rerollSeedWithFertilizer();
      expect(
        r8!.newSpecies.rarity == FlowerRarity.epic ||
            r8.newSpecies.rarity == FlowerRarity.secret,
        isTrue,
      );
      expect(plant.gachaEpicPity, 0);
    });
  });

  group('Part 10 — Hard Mode RPG, Merge, Fusion & 15 Bounties', () {
    RpgProvider buildRpg({
      required List<RpgGear> store,
      math.Random? random,
      Set<String>? claims,
    }) {
      final usedClaims = claims ?? <String>{};
      return RpgProvider(
        random: random ?? _SeqRandom(ints: [0], doubles: [0.5]),
        loadGear: () async => store,
        insertGear: (g) async => store.add(g),
        updateGear: (g) async {
          final i = store.indexWhere((e) => e.id == g.id);
          if (i >= 0) store[i] = g;
        },
        deleteGear: (id) async => store.removeWhere((e) => e.id == id),
        hasClaim: (k) async => usedClaims.contains(k),
        insertClaim: (k) async => usedClaims.add(k),
      );
    }

    test('hard mode EXP curve, task rewards, and garden item drops work', () async {
      expect(RpgProvider.expNeededForLevel(1), 120);
      expect(RpgProvider.expNeededForLevel(2), 260);
      expect(RpgProvider.expNeededForLevel(3), 440);
      expect(RpgProvider.totalBountyPoolCount, 15);
      expect(kDungeonBosses.length, 5);
      expect(kDungeonBosses.last.id, 'eclipse_seraph');

      SharedPreferences.setMockInitialValues({});
      final store = <RpgGear>[];
      // Doubles: dKey(0.10<0.35), rKey(0.01<0.05), garden(0.05<0.08 -> mist), gear(0.05<0.10)
      final rpg = buildRpg(
        store: store,
        random: _SeqRandom(
          doubles: [0.10, 0.01, 0.05, 0.05],
          ints: [900, 0], // Rare rarity (<960)
        ),
      );
      await rpg.load();

      final res = await rpg.claimTaskReward('todo_hm1');
      expect(res.claimed, isTrue);
      expect(res.expGained, 12);
      expect(res.shardsGained, 7);
      expect(res.dungeonKeysGained, 1);
      expect(res.raidKeysGained, 1);
      expect(res.morningMistGained, 1);
      expect(res.droppedGear, isNotNull);
      expect(res.droppedGear!.isFusionExclusive, isFalse);
    });

    test('duplicate rating merge scales stats +15%, +1% crit on even star, and protects dupes in salvage', () async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 200});
      final now = DateTime(2026, 12, 7);
      final store = <RpgGear>[
        RpgGear(
          id: 'w_main',
          templateId: 'crescent_scythe',
          name: 'crescent scythe',
          slot: GearSlot.weapon,
          rarity: GearRarity.common,
          rating: 1,
          atk: 20,
          hp: 10,
          def: 4,
          crit: 6,
          isEquipped: true,
          obtainedAt: now,
        ),
        RpgGear(
          id: 'w_dupe',
          templateId: 'crescent_scythe',
          name: 'crescent scythe',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          rating: 1,
          atk: 36,
          hp: 18,
          def: 7,
          crit: 10,
          isEquipped: false,
          obtainedAt: now,
        ),
      ];
      final rpg = buildRpg(store: store);
      await rpg.load();

      // Salvage preview protects mergeable duplicate
      final salvagePrev = rpg.salvageExtrasPreview();
      expect(salvagePrev.count, 0);

      final res = await rpg.mergeDuplicateGear(
        mainGearId: 'w_main',
        sacrificeGearId: 'w_dupe',
      );
      expect(res.success, isTrue);
      expect(res.mergedGear, isNotNull);
      expect(res.mergedGear!.rating, 2);
      // Inherited higher rarity from sacrifice
      expect(res.mergedGear!.rarity, GearRarity.rare);
      expect(res.mergedGear!.crit, 7); // +1% crit on ★2
      expect(res.mergedGear!.atk, greaterThan(23));
      expect(rpg.starShards, 175); // 200 - 25*1
      expect(rpg.gear.length, 1);
    });

    test('named fusion recipe A + B -> C consumes prism & shards and produces exclusive gear', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_star_shards': 100,
        'rpg_star_prisms': 2,
      });
      final now = DateTime(2026, 12, 7);
      final store = <RpgGear>[
        RpgGear(
          id: 'c_a',
          templateId: 'mochi_bunny',
          name: 'mochi bunny',
          slot: GearSlot.companion,
          rarity: GearRarity.uncommon,
          level: 3,
          atk: 8,
          hp: 30,
          def: 6,
          crit: 3,
          isEquipped: true,
          obtainedAt: now,
        ),
        RpgGear(
          id: 'c_b',
          templateId: 'cloud_puppy',
          name: 'cloud puppy',
          slot: GearSlot.companion,
          rarity: GearRarity.rare,
          level: 2,
          atk: 11,
          hp: 40,
          def: 7,
          crit: 4,
          isEquipped: false,
          obtainedAt: now,
        ),
      ];
      final rpg = buildRpg(store: store);
      await rpg.load();

      final recipe = kFusionRecipes.firstWhere(
        (r) => r.resultTemplateId == 'cloud_mochi_spirit',
      );
      final res = await rpg.fuseRecipe(recipe);
      expect(res.success, isTrue);
      expect(res.resultGear, isNotNull);
      expect(res.resultGear!.templateId, 'cloud_mochi_spirit');
      expect(res.resultGear!.level, 4); // max(3,2) + 1
      expect(res.resultGear!.rarity, GearRarity.epic); // max(U,R) + 1
      expect(res.resultGear!.isEquipped, isTrue); // re-equipped
      expect(rpg.starPrisms, 1);
      expect(rpg.starShards, 60);
      expect(rpg.gear.length, 1);
    });

    test('general forge fuse upgrades level & applies +8% dominant stat bonus', () async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 60});
      final now = DateTime(2026, 12, 7);
      final store = <RpgGear>[
        RpgGear(
          id: 'base_w',
          templateId: 'matcha_wand',
          name: 'matcha wand',
          slot: GearSlot.weapon,
          rarity: GearRarity.uncommon,
          level: 2,
          atk: 20,
          hp: 10,
          def: 2,
          crit: 4,
          isEquipped: true,
          obtainedAt: now,
        ),
        RpgGear(
          id: 'mat_w',
          templateId: 'honey_dipper_mace',
          name: 'honey dipper mace',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          level: 1,
          atk: 18,
          hp: 25,
          def: 7,
          crit: 3,
          isEquipped: false,
          obtainedAt: now,
        ),
      ];
      final rpg = buildRpg(store: store);
      await rpg.load();

      final res = await rpg.forgeFuseGear(
        baseGearId: 'base_w',
        materialGearId: 'mat_w',
      );
      expect(res.success, isTrue);
      expect(res.resultGear!.level, 4); // +2 levels because material is Rare
      expect(res.resultGear!.atk, greaterThan(28));
      expect(rpg.starShards, 30);
      expect(rpg.gear.length, 1);
    });

    test('new shop items (charm/companion crates, prism, mist, sunbeam) work', () async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 400});
      final store = <RpgGear>[];
      final rpg = buildRpg(store: store);
      await rpg.load();

      final charmRes = await rpg.buyShopItem(ShopItemType.charmCrate);
      expect(charmRes.success, isTrue);
      expect(charmRes.droppedGear!.slot, GearSlot.charm);

      final compRes = await rpg.buyShopItem(ShopItemType.companionCrate);
      expect(compRes.success, isTrue);
      expect(compRes.droppedGear!.slot, GearSlot.companion);

      final prismRes = await rpg.buyShopItem(ShopItemType.starPrism);
      expect(prismRes.success, isTrue);
      expect(rpg.starPrisms, 1);

      final mistRes = await rpg.buyShopItem(ShopItemType.morningMist);
      expect(mistRes.success, isTrue);
      expect(mistRes.morningMistGained, 1);

      final sunRes = await rpg.buyShopItem(ShopItemType.sunbeamBottle);
      expect(sunRes.success, isTrue);
      expect(sunRes.sunbeamBottlesGained, 1);
    });
  });

  group('Part 10 — CodexProvider & UI Integration', () {
    test('CodexProvider tracks discoveries, keeps best rarity/rating, and persists after salvage', () async {
      final dbMap = <String, CodexDiscovery>{};
      final codex = CodexProvider(
        loadDiscoveries: () async => dbMap.values.toList(),
        upsertDiscovery: (d) async => dbMap[d.key] = d,
      );
      await codex.load();
      expect(codex.discoveredCount, 0);

      final g1 = RpgGear(
        id: 'g1',
        templateId: 'sakura_kitsune',
        name: 'sakura kitsune',
        slot: GearSlot.companion,
        rarity: GearRarity.rare,
        rating: 1,
        atk: 25,
        hp: 45,
        def: 10,
        crit: 12,
        obtainedAt: DateTime(2026, 12, 7),
      );
      final isNew = await codex.recordGear(g1);
      expect(isNew, isTrue);
      expect(codex.discoveredCompanionsCount, 1);

      // Obtaining higher rarity & rating updates bests
      await codex.recordGear(g1.copyWith(rarity: GearRarity.legendary, rating: 3));
      final entry = codex.discoveryFor(
        CodexEntryType.companion,
        'sakura_kitsune',
      );
      expect(entry, isNotNull);
      expect(entry!.timesObtained, 2);
      expect(entry.bestRarity, 'legendary');
      expect(entry.bestRating, 3);
    });

    test('DB v12 -> v13 migration adds rating column and backfills codex_discoveries', () async {
      final fakeDb = _FakeMigrationDb(
        plantRows: [
          {
            'id': 'h1',
            'species_id': 'sakura_blossom',
            'rarity': 'common',
            'waters_used': 21,
            'streak_at_harvest': 5,
            'harvested_at': 1000,
          },
          {
            'id': 'h2',
            'species_id': 'sakura_blossom',
            'rarity': 'common',
            'waters_used': 21,
            'streak_at_harvest': 7,
            'harvested_at': 2000,
          },
        ],
        gearRows: [
          {
            'id': 'g1',
            'template_id': 'matcha_wand',
            'slot': 'weapon',
            'rarity': 'rare',
            'rating': 1,
            'obtained_at': 3000,
          },
          {
            'id': 'g2',
            'template_id': 'matcha_wand',
            'slot': 'weapon',
            'rarity': 'epic',
            'rating': 2,
            'obtained_at': 1500,
          },
          {
            'id': 'c1',
            'template_id': 'mochi_bunny',
            'slot': 'companion',
            'rarity': 'uncommon',
            'rating': 1,
            'obtained_at': 4000,
          },
        ],
      );

      await DatabaseHelper.runV13Migration(fakeDb);

      expect(
        fakeDb.executedSql.any((s) => s.contains('ADD COLUMN rating')),
        isTrue,
      );
      expect(
        fakeDb.executedSql.any((s) => s.contains('CREATE TABLE IF NOT EXISTS codex_discoveries')),
        isTrue,
      );
      expect(fakeDb.insertedCodex.length, 3);

      final plantEntry = fakeDb.insertedCodex
          .firstWhere((e) => e['entry_type'] == 'plant');
      expect(plantEntry['entry_id'], 'sakura_blossom');
      expect(plantEntry['times_obtained'], 2);
      expect(plantEntry['first_unlocked_at'], 1000);

      final gearEntry = fakeDb.insertedCodex
          .firstWhere((e) => e['entry_type'] == 'gear');
      expect(gearEntry['entry_id'], 'matcha_wand');
      expect(gearEntry['times_obtained'], 2);
      expect(gearEntry['best_rarity'], 'epic');
      expect(gearEntry['best_rating'], 2);
      expect(gearEntry['first_unlocked_at'], 1500);

      final compEntry = fakeDb.insertedCodex
          .firstWhere((e) => e['entry_type'] == 'companion');
      expect(compEntry['entry_id'], 'mochi_bunny');
    });

    testWidgets('CodexScreen renders 4 tabs and QuestScreen renders codex & forge', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'rpg_star_prisms': 2});
      final codexStore = <String, CodexDiscovery>{};
      final codex = CodexProvider(
        loadDiscoveries: () async => codexStore.values.toList(),
        upsertDiscovery: (d) async => codexStore[d.key] = d,
      );
      await codex.load();
      await codex.recordPlant(
        HarvestedPlant(
          id: 'p1',
          speciesId: 'starlight_lily',
          rarity: FlowerRarity.secret,
          watersUsed: 30,
          streakAtHarvest: 10,
          harvestedAt: DateTime(2026, 12, 7),
        ),
      );

      final plant = PlantProvider(
        loadHarvests: () async => const [],
        insertHarvest: (_) async {},
      );
      await plant.load();
      final rpg = RpgProvider(
        loadGear: () async => const [],
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();
      final badges = BadgeProvider(
        loadBadges: () async => const [],
        insertBadge: (_) async {},
      );
      await badges.load();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CodexProvider>.value(value: codex),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
            ChangeNotifierProvider<BadgeProvider>.value(value: badges),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
            ChangeNotifierProvider<TodoProvider>.value(
              value: _FakeTodoProvider(),
            ),
          ],
          child: const MaterialApp(home: CodexScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('world book'), findsOneWidget);
      expect(find.text('starlight lily'), findsOneWidget);
      expect(find.text('???'), findsWidgets);

      await tester.tap(find.text('gear'));
      await tester.pumpAndSettle();
      expect(find.textContaining('includes fusion gear'), findsOneWidget);

      await tester.tap(find.text('companions'));
      await tester.pumpAndSettle();
      expect(find.textContaining('normal + fusion'), findsOneWidget);

      await tester.tap(find.text('items'));
      await tester.pumpAndSettle();
      expect(find.textContaining('items & materials'), findsOneWidget);

      // Verify QuestScreen renders codex button + forge tab
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CodexProvider>.value(value: codex),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
            ChangeNotifierProvider<BadgeProvider>.value(value: badges),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
            ChangeNotifierProvider<TodoProvider>.value(
              value: _FakeTodoProvider(),
            ),
          ],
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('codex'), findsOneWidget);
      expect(find.text('forge'), findsOneWidget);

      await tester.tap(find.text('forge'));
      await tester.pumpAndSettle();
      expect(find.text('star prisms: 2'), findsOneWidget);
      expect(find.text('special fusion recipes'), findsOneWidget);

      // Verify PlantScreen shows care items & world book herbarium card
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CodexProvider>.value(value: codex),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
          ],
          child: const MaterialApp(home: PlantScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('morning mist'), findsOneWidget);
      expect(find.text('sunbeam'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('world book · herbarium (0/15)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('world book · herbarium (0/15)'), findsOneWidget);
    });
  });

  group('Offline-First DaeriCacheService', () {
    test('caches remote images to disk and serves offline without re-fetching', () async {
      final tmpDir = await Directory.systemTemp.createTemp('daeri_cache_test_');
      try {
        var fetchCalls = 0;
        final fakePng = <int>[137, 80, 78, 71, 13, 10, 26, 10, 0, 1, 2, 3];
        final cache = DaeriCacheService.forTest(
          rootDirResolver: () async => tmpDir,
          byteFetcher: (_) async {
            fetchCalls++;
            return fakePng;
          },
        );

        const url = 'https://example.com/covers/sakura.png';
        final first = await cache.getOrFetchImage(url);
        expect(first, isNotNull);
        expect(first!.existsSync(), isTrue);
        expect(fetchCalls, 1);

        // Second call hits memory cache without fetching
        final second = await cache.getOrFetchImage(url);
        expect(second?.path, first.path);
        expect(fetchCalls, 1);

        // Fresh instance simulates app restart while offline (fetcher returns null)
        final offlineCache = DaeriCacheService.forTest(
          rootDirResolver: () async => tmpDir,
          byteFetcher: (_) async => null,
        );
        final fromDisk = await offlineCache.getOrFetchImage(url);
        expect(fromDisk, isNotNull);
        expect(fromDisk!.path, first.path);
      } finally {
        await tmpDir.delete(recursive: true);
      }
    });

    test('caches JSON responses with TTL and stale-if-offline fallback', () async {
      final tmpDir = await Directory.systemTemp.createTemp('daeri_json_test_');
      try {
        final cache = DaeriCacheService.forTest(
          rootDirResolver: () async => tmpDir,
        );
        await cache.putJson('media_search:ANIME:frieren', [
          {'title': 'Frieren'},
        ]);

        final fresh = await cache.getJson(
          'media_search:ANIME:frieren',
          ttl: const Duration(hours: 1),
        );
        expect(fresh, isA<List<dynamic>>());
        expect((fresh as List).first['title'], 'Frieren');

        // Zero TTL expires normal read, but allowStale serves offline fallback
        await Future<void>.delayed(const Duration(milliseconds: 5));
        final expired = await cache.getJson(
          'media_search:ANIME:frieren',
          ttl: Duration.zero,
        );
        expect(expired, isNull);

        final stale = await cache.getJson(
          'media_search:ANIME:frieren',
          ttl: Duration.zero,
          allowStale: true,
        );
        expect((stale as List).first['title'], 'Frieren');
      } finally {
        await tmpDir.delete(recursive: true);
      }
    });
  });
}
