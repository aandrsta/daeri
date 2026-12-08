import 'dart:math' as math;

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/features/quest/job_roll_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _SeqRandom implements math.Random {
  _SeqRandom({List<int>? ints, List<double>? doubles})
      : _ints = ints ?? const [0],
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

class _FakeV15Db implements Database {
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RpgProvider _buildRpg({
  required List<RpgGear> store,
  DateTime Function()? clock,
  math.Random? random,
}) {
  final claims = <String>{};
  return RpgProvider(
    random: random ?? _SeqRandom(ints: [0], doubles: [0.5]),
    clock: clock,
    loadGear: () async => store,
    insertGear: (g) async => store.add(g),
    updateGear: (g) async {
      final i = store.indexWhere((e) => e.id == g.id);
      if (i >= 0) store[i] = g;
    },
    deleteGear: (id) async => store.removeWhere((e) => e.id == id),
    hasClaim: (k) async => claims.contains(k),
    insertClaim: (k) async => claims.add(k),
  );
}

RpgGear _companion(String id, String templateId, {bool equipped = false}) {
  return RpgGear(
    id: id,
    templateId: templateId,
    name: templateId.replaceAll('_', ' '),
    slot: GearSlot.companion,
    rarity: GearRarity.rare,
    level: 1,
    atk: 6,
    hp: 18,
    def: 3,
    crit: 2,
    isEquipped: equipped,
    obtainedAt: DateTime(2026, 6, 1),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 14 — Database v15 migration', () {
    test('runV15Migration creates all 5 Part 14 tables', () async {
      final db = _FakeV15Db();
      await DatabaseHelper.runV15Migration(db);

      final allSql = db.executedSql.join('\n');
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS savings_jars'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS savings_deposits'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS sleep_logs'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS daet_albums'));
      expect(allSql, contains('CREATE TABLE IF NOT EXISTS daet_album_entries'));
    });
  });

  group('Part 14 — Companion Expeditions', () {
    test('dispatches unequipped companion, blocks equip/dismantle, claims loot + bond exp after duration', () async {
      SharedPreferences.setMockInitialValues({});
      var now = DateTime(2026, 6, 10, 8, 0);
      final pet1 = _companion('pet_1', 'mochi_bunny');
      final pet2 = _companion('pet_2', 'star_owl', equipped: true);
      final store = <RpgGear>[pet1, pet2];
      final rpg = _buildRpg(
        store: store,
        clock: () => now,
        random: _SeqRandom(ints: [4], doubles: [0.01]),
      );
      await rpg.load();

      // Equipped companion cannot be dispatched
      final failEq = await rpg.startExpedition(
        companionGearId: 'pet_2',
        routeId: 'sakura_woods',
      );
      expect(failEq.started, isFalse);

      // Unequipped companion can be dispatched
      final start = await rpg.startExpedition(
        companionGearId: 'pet_1',
        routeId: 'sakura_woods',
      );
      expect(start.started, isTrue);
      expect(rpg.activeExpeditions.length, 1);
      expect(rpg.isGearOnExpedition('pet_1'), isTrue);

      // Guard: cannot equip or dismantle while on expedition
      expect(await rpg.equipGear('pet_1'), isFalse);
      expect(await rpg.dismantleGear('pet_1'), 0);

      // Claiming before 4h finishes fails
      now = now.add(const Duration(hours: 2));
      final early = await rpg.claimExpedition(rpg.activeExpeditions.first.id);
      expect(early.success, isFalse);

      // Advance past 4h and claim
      now = now.add(const Duration(hours: 2, minutes: 1));
      final claim = await rpg.claimExpedition(rpg.activeExpeditions.first.id);
      expect(claim.success, isTrue);
      expect(claim.shardsGained, greaterThanOrEqualTo(18));
      expect(claim.flowerTreatsGained, 1);
      expect(claim.morningMistGained, 1);
      expect(claim.starPrismsGained, 1); // random double 0.01 < 0.08
      expect(claim.bondExpGained, 20);
      expect(rpg.activeExpeditions, isEmpty);
      expect(rpg.companionBondExp('mochi_bunny'), 20);
      expect(rpg.isGearOnExpedition('pet_1'), isFalse);
    });
  });

  group('Part 14 — Multi-Tier Job Awakening (Lv. 30 / Lv. 60 / Lv. 99)', () {
    test('enforces Lv. 30 Tier 2 branch, Lv. 60 Tier 3, Lv. 99 Tier 4 progression & stat bonuses', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_level': 29,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_tier': 1,
      });
      final store = <RpgGear>[];
      final rpg = _buildRpg(store: store);
      await rpg.load();

      expect(rpg.jobTier, 1);
      expect(rpg.nextJobTierRequiredLevel, 30);
      expect(rpg.canAdvanceJobTier, isFalse);

      // Blocked at Lv. 29
      final blocked = await rpg.awakenNextJobTier(
        branch: HeroJobBranch.sakuraDancer,
      );
      expect(blocked.success, isFalse);

      // Reach Lv. 30 -> Tier 2 unlocks
      SharedPreferences.setMockInitialValues({
        'rpg_level': 30,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_tier': 1,
      });
      await rpg.load();
      expect(rpg.canAdvanceJobTier, isTrue);

      // Wrong branch rejected
      final wrongBranch = await rpg.awakenNextJobTier(
        branch: HeroJobBranch.astralSage,
      );
      expect(wrongBranch.success, isFalse);

      final critBeforeT2 = rpg.baseCrit;
      final t2 = await rpg.awakenNextJobTier(
        branch: HeroJobBranch.sakuraDancer,
      );
      expect(t2.success, isTrue);
      expect(t2.newTier, 2);
      expect(rpg.jobTier, 2);
      expect(rpg.jobBranch, HeroJobBranch.sakuraDancer);
      expect(rpg.activeJobDisplayName, 'sakura dancer');
      expect(rpg.baseCrit, critBeforeT2 + 15);
      expect(rpg.nextJobTierRequiredLevel, 60);

      // Tier 3 blocked at Lv. 30, allowed at Lv. 60
      expect((await rpg.awakenNextJobTier()).success, isFalse);

      SharedPreferences.setMockInitialValues({
        'rpg_level': 60,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_branch': HeroJobBranch.sakuraDancer.name,
        'rpg_job_tier': 2,
      });
      await rpg.load();
      expect(rpg.canAdvanceJobTier, isTrue);
      final atkBeforeT3 = rpg.baseAtk;
      final t3 = await rpg.awakenNextJobTier();
      expect(t3.success, isTrue);
      expect(t3.newTier, 3);
      expect(rpg.activeJobDisplayName, 'crimson dancer');
      expect(rpg.baseAtk, greaterThan(atkBeforeT3));
      expect(rpg.nextJobTierRequiredLevel, 99);

      // Tier 4 blocked at Lv. 60, allowed at Lv. 99
      expect((await rpg.awakenNextJobTier()).success, isFalse);

      SharedPreferences.setMockInitialValues({
        'rpg_level': 99,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_branch': HeroJobBranch.sakuraDancer.name,
        'rpg_job_tier': 3,
      });
      await rpg.load();
      expect(rpg.canAdvanceJobTier, isTrue);
      final t4 = await rpg.awakenNextJobTier();
      expect(t4.success, isTrue);
      expect(t4.newTier, 4);
      expect(rpg.activeJobDisplayName, 'eternal blossom sovereign');
      expect(rpg.nextJobTierRequiredLevel, isNull);
      expect(rpg.canAdvanceJobTier, isFalse);
    });

    testWidgets('JobRollSheet renders staged Lv. 30 / 60 / 99 awakening tiers', (tester) async {
      SharedPreferences.setMockInitialValues({
        'rpg_level': 30,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_tier': 1,
      });
      final rpg = _buildRpg(store: []);
      await rpg.load();

      await tester.pumpWidget(
        MultiProvider(
          providers: [ChangeNotifierProvider<RpgProvider>.value(value: rpg)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: JobRollSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('awakening tiers (lv. 30 / 60 / 99)'), findsOneWidget);
      expect(find.text('sakura dancer'), findsOneWidget);
      expect(find.text('eclipse reaper'), findsOneWidget);
      expect(find.text('awaken tier 2: sakura dancer'), findsOneWidget);
    });
  });

  group('Part 14 — Cozy Flower Bouquet Shelf', () {
    test('requires harvested species and persists 3-flower bouquet + buff', () async {
      SharedPreferences.setMockInitialValues({});
      final harvests = <HarvestedPlant>[
        HarvestedPlant(
          id: 'h1',
          speciesId: 'sakura_blossom',
          rarity: FlowerRarity.common,
          watersUsed: 30,
          streakAtHarvest: 5,
          harvestedAt: DateTime(2026, 6, 1),
        ),
        HarvestedPlant(
          id: 'h2',
          speciesId: 'lavender_mist',
          rarity: FlowerRarity.rare,
          watersUsed: 30,
          streakAtHarvest: 6,
          harvestedAt: DateTime(2026, 6, 2),
        ),
      ];
      final plant = PlantProvider(
        loadHarvests: () async => harvests,
        insertHarvest: (h) async => harvests.add(h),
      );
      await plant.load();

      // Unharvested species rejected
      expect(
        await plant.setBouquet(
          ['sakura_blossom', 'lavender_mist', 'moonlight_orchid'],
          BouquetBuffType.crit,
        ),
        isFalse,
      );

      // 3 harvested species (repeats allowed) succeeds
      expect(
        await plant.setBouquet(
          ['sakura_blossom', 'lavender_mist', 'sakura_blossom'],
          BouquetBuffType.exp,
        ),
        isTrue,
      );
      expect(plant.hasActiveBouquet, isTrue);
      expect(plant.bouquet.buff, BouquetBuffType.exp);

      // Persisted across reload
      final reloaded = PlantProvider(
        loadHarvests: () async => harvests,
        insertHarvest: (h) async => harvests.add(h),
      );
      await reloaded.load();
      expect(reloaded.hasActiveBouquet, isTrue);
      expect(reloaded.bouquet.speciesIds, [
        'sakura_blossom',
        'lavender_mist',
        'sakura_blossom',
      ]);
      expect(reloaded.bouquet.buff, BouquetBuffType.exp);

      // RpgProvider applies bouquet crit & exp bonuses cleanly
      final rpg = _buildRpg(store: []);
      await rpg.load();
      final baseCrit = rpg.totalCrit;
      rpg.updatePassiveBonuses(
        unlockedSpeciesCount: 2,
        unlockedBadgesCount: 0,
        bouquetCritBonus: 2,
        bouquetExpBonusPercent: 0,
      );
      expect(rpg.totalCrit, baseCrit + 2);
    });
  });

  group('Part 14 — Savings Goals & Wishlist Jar', () {
    test('creates jar, records deposits, updates progress, and deletes cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final jars = <SavingsJar>[];
      final deposits = <SavingsDeposit>[];
      final expenses = ExpenseProvider(
        loadExpenses: () async => const [],
        loadCategories: () async => kDefaultExpenseCategories,
        loadTemplates: () async => const [],
        loadBills: () async => const [],
        loadSavingsJars: () async => jars,
        insertSavingsJar: (j) async => jars.add(j),
        updateSavingsJar: (j) async {
          final i = jars.indexWhere((x) => x.id == j.id);
          if (i >= 0) jars[i] = j;
        },
        deleteSavingsJar: (id) async => jars.removeWhere((j) => j.id == id),
        loadSavingsDeposits: () async => deposits,
        insertSavingsDeposit: (d) async => deposits.add(d),
      );
      await expenses.load();

      final jar = await expenses.createSavingsJar(
        title: 'Concert Ticket',
        targetAmount: 1500000,
      );
      expect(jar, isNotNull);
      expect(jar!.title, 'concert ticket');
      expect(jar.progress, 0.0);

      await expenses.addDepositToJar(
        jarId: jar.id,
        amount: 500000,
        note: 'payday savings',
      );
      await expenses.addDepositToJar(
        jarId: jar.id,
        amount: 1000000,
      );

      final updated = expenses.savingsJars.first;
      expect(updated.savedAmount, 1500000);
      expect(updated.isCompleted, isTrue);
      expect(updated.progressPercent, 100);
      expect(expenses.depositsForJar(jar.id).length, 2);

      await expenses.deleteSavingsJar(jar.id);
      expect(expenses.savingsJars, isEmpty);
      expect(expenses.depositsForJar(jar.id), isEmpty);
    });
  });

  group('Part 14 — Night Wind-Down & Sleep Log', () {
    test('calculates overnight duration accurately & correlates sleep with mood energy', () async {
      // 23:30 (1410) -> 07:00 (420) = 7h 30m (450 mins)
      expect(SleepLog.computeDurationMinutes(23 * 60 + 30, 7 * 60), 450);

      final mood = MoodProvider(
        inMemoryOnly: true,
        initialLogs: [
          MoodLog(
            id: 'm1',
            date: DateTime(2026, 6, 10),
            emotion: 'happy',
            energy: 82,
            createdAt: DateTime(2026, 6, 10, 9, 0),
          ),
          MoodLog(
            id: 'm2',
            date: DateTime(2026, 6, 11),
            emotion: 'tired',
            energy: 36,
            createdAt: DateTime(2026, 6, 11, 9, 0),
          ),
        ],
      );

      final r1 = await mood.logSleepWindDown(
        bedTimeMinutes: 23 * 60,
        wakeTimeMinutes: 7 * 60,
        quality: 5,
        gratitude: ['warm matcha', 'finished project', ''],
        date: DateTime(2026, 6, 10),
      );
      expect(r1.isFirstToday, isTrue);
      expect(r1.log.durationLabel, '8h');
      expect(r1.log.gratitude, ['warm matcha', 'finished project']);

      final r2 = await mood.logSleepWindDown(
        bedTimeMinutes: 1 * 60 + 30,
        wakeTimeMinutes: 6 * 60 + 30,
        quality: 2,
        gratitude: ['quiet rain'],
        date: DateTime(2026, 6, 11),
      );
      expect(r2.log.durationLabel, '5h');

      final corr = mood.sleepEnergyCorrelation;
      expect(corr.pairedDays, 2);
      expect(corr.avgEnergyGoodSleep, 82.0);
      expect(corr.avgEnergyShortSleep, 36.0);
    });
  });

  group('Part 14 — Daet Scrapbook Albums', () {
    test('creates album, attaches entries, and returns them in chronological scrapbook order', () async {
      final e1 = EntryModel(
        id: 'e1',
        body: 'arrived in jogja!',
        createdAt: DateTime(2026, 5, 1, 9, 0),
        updatedAt: DateTime(2026, 5, 1, 9, 0),
      );
      final e2 = EntryModel(
        id: 'e2',
        body: 'sunset at parangtritis',
        createdAt: DateTime(2026, 5, 2, 17, 30),
        updatedAt: DateTime(2026, 5, 2, 17, 30),
      );
      final journal = JournalProvider(
        inMemoryOnly: true,
        initialEntries: [e2, e1], // reverse order in feed
      );

      final album = await journal.createAlbum(
        title: 'Trip Jogja',
        description: 'cozy weekend getaway',
      );
      expect(album, isNotNull);
      expect(album!.title, 'trip jogja');

      await journal.addEntryToAlbum(album.id, 'e2');
      await journal.addEntryToAlbum(album.id, 'e1');

      final pages = journal.entriesForAlbum(album.id);
      expect(pages.map((e) => e.id).toList(), ['e1', 'e2']); // chronological!
      expect(journal.albumsForEntry('e1').length, 1);

      await journal.removeEntryFromAlbum(album.id, 'e1');
      expect(journal.entriesForAlbum(album.id).length, 1);

      await journal.deleteAlbum(album.id);
      expect(journal.albums, isEmpty);
    });
  });
}
