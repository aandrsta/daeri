import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:daeri/features/quest/hero_stats_breakdown_sheet.dart';

class _HighRollRandom implements math.Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.99; // Never triggers chance rolls

  @override
  int nextInt(int max) => 0;
}

class _LowRollRandom implements math.Random {
  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0.01; // Always triggers chance rolls

  @override
  int nextInt(int max) => 0;
}

RpgProvider _makeRpg({
  required math.Random random,
  required DateTime Function() clock,
  required List<RpgGear> store,
}) {
  final claims = <String>{};
  return RpgProvider(
    random: random,
    clock: clock,
    loadGear: () async => store,
    insertGear: (g) async => store.add(g),
    updateGear: (g) async {
      final idx = store.indexWhere((x) => x.id == g.id);
      if (idx >= 0) store[idx] = g;
    },
    deleteGear: (id) async => store.removeWhere((x) => x.id == id),
    hasClaim: (k) async => claims.contains(k),
    insertClaim: (k) async => claims.add(k),
  );
}

void main() {
  group('Part 15 — Daeri Quest Rebalance, Unique Drops, Raid Counter & Breakdown', () {
    test('dungeon key pity guarantees +1 key on the 3rd task without a key drop', () async {
      SharedPreferences.setMockInitialValues({'rpg_dungeon_keys': 1});
      final rpg = _makeRpg(
        random: _HighRollRandom(),
        clock: () => DateTime(2026, 12, 8, 10, 0),
        store: [],
      );
      await rpg.load();
      expect(rpg.dungeonKeys, 1);

      final r1 = await rpg.claimTaskReward('task_1');
      final r2 = await rpg.claimTaskReward('task_2');
      final r3 = await rpg.claimTaskReward('task_3');

      expect(r1.dungeonKeysGained, 0);
      expect(r2.dungeonKeysGained, 0);
      expect(r3.dungeonKeysGained, 1);
      expect(rpg.dungeonKeys, 2);
      expect(rpg.tasksSinceDungeonKey, 0);
    });

    test('each dungeon boss drops gear from its unique drop slot pool', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_dungeon_keys': 10,
        'rpg_level': 60,
      });
      final store = <RpgGear>[];
      final rpg = _makeRpg(
        random: _LowRollRandom(),
        clock: () => DateTime(2026, 12, 8, 12, 0),
        store: store,
      );
      await rpg.load();

      // Stage 1: sleepy slime -> armor + dungeon key chance
      final slimeRes = await rpg.fightBoss(kDungeonBosses[0]);
      expect(slimeRes?.victory, isTrue);
      expect(slimeRes?.droppedGear?.slot, GearSlot.armor);
      expect(slimeRes?.dungeonKeysGained, 1);

      // Stage 2: deadline goblin -> weapon
      final goblinRes = await rpg.fightBoss(kDungeonBosses[1]);
      expect(goblinRes?.victory, isTrue);
      expect(goblinRes?.droppedGear?.slot, GearSlot.weapon);

      // Stage 3: midnight overthinker -> charm
      final overthinkerRes = await rpg.fightBoss(kDungeonBosses[2]);
      expect(overthinkerRes?.victory, isTrue);
      expect(overthinkerRes?.droppedGear?.slot, GearSlot.charm);

      // Stage 4: burnout dragon -> companion + raid key chance
      final dragonRes = await rpg.fightBoss(kDungeonBosses[3]);
      expect(dragonRes?.victory, isTrue);
      expect(dragonRes?.droppedGear?.slot, GearSlot.companion);
      expect(dragonRes?.raidKeysGained, 1);

      // Stage 5: eclipse seraph -> weapon or armor, uncommon+
      final seraphRes = await rpg.fightBoss(kDungeonBosses[4]);
      expect(seraphRes?.victory, isTrue);
      expect(
        seraphRes?.droppedGear?.slot,
        anyOf(GearSlot.weapon, GearSlot.armor),
      );
      expect(
        seraphRes!.droppedGear!.rarity.index,
        greaterThanOrEqualTo(GearRarity.uncommon.index),
      );
    });

    test('weekly raid tracks attempts & clears and resets every Monday', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_raid_keys': 5,
        'rpg_level': 5,
      });
      var now = DateTime(2026, 12, 8, 15, 0); // Tuesday
      final rpg = _makeRpg(
        random: _HighRollRandom(),
        clock: () => now,
        store: [],
      );
      await rpg.load();
      expect(rpg.weeklyRaidAttempts, 0);

      final attempt1 = await rpg.fightBoss(kWeeklyRaidBoss);
      expect(attempt1, isNotNull);
      expect(rpg.weeklyRaidAttempts, 1);

      final attempt2 = await rpg.fightBoss(kWeeklyRaidBoss);
      expect(attempt2, isNotNull);
      expect(rpg.weeklyRaidAttempts, 2);

      // Persists on reload in the same week
      await rpg.load();
      expect(rpg.weeklyRaidAttempts, 2);

      // Resets on next Monday (Dec 14)
      now = DateTime(2026, 12, 14, 9, 0);
      expect(rpg.weeklyRaidAttempts, 0);
      expect(rpg.weeklyRaidClears, 0);
      expect(rpg.weeklyBossHp, kWeeklyRaidBoss.maxHp);
    });

    test('statBreakdown sums match RpgProvider totals 1:1', () async {
      final now = DateTime(2026, 12, 8);
      final sakuraWeapon = RpgGear(
        id: 'w1',
        templateId: 'sakura_katana',
        name: 'sakura katana',
        slot: GearSlot.weapon,
        rarity: GearRarity.rare,
        level: 3,
        rating: 2,
        atk: 30,
        hp: 20,
        def: 2,
        crit: 5,
        isEquipped: true,
        obtainedAt: now,
      );
      final sakuraArmor = RpgGear(
        id: 'a1',
        templateId: 'ribbon_robe',
        name: 'ribbon robe',
        slot: GearSlot.armor,
        rarity: GearRarity.rare,
        level: 2,
        rating: 1,
        atk: 4,
        hp: 80,
        def: 14,
        crit: 2,
        isEquipped: true,
        obtainedAt: now,
      );

      SharedPreferences.setMockInitialValues({
        'rpg_level': 12,
        'rpg_hero_job': HeroJob.petalBlade.name,
        'rpg_job_tier': 1,
      });
      final rpg = _makeRpg(
        random: _HighRollRandom(),
        clock: () => now,
        store: [sakuraWeapon, sakuraArmor],
      );
      await rpg.load();
      rpg.updatePassiveBonuses(
        unlockedSpeciesCount: 4,
        unlockedBadgesCount: 3,
        bouquetCritBonus: 2,
      );

      final bd = rpg.statBreakdown;
      final sumAtk = bd.baseRow.atk +
          (bd.jobRow?.atk ?? 0) +
          bd.gearRows.fold<int>(0, (s, r) => s + r.atk) +
          bd.setBonusRows.fold<int>(0, (s, r) => s + r.atk) +
          bd.passiveRows.fold<int>(0, (s, r) => s + r.atk);
      final sumHp = bd.baseRow.hp +
          (bd.jobRow?.hp ?? 0) +
          bd.gearRows.fold<int>(0, (s, r) => s + r.hp) +
          bd.setBonusRows.fold<int>(0, (s, r) => s + r.hp) +
          bd.passiveRows.fold<int>(0, (s, r) => s + r.hp);
      final sumDef = bd.baseRow.def +
          (bd.jobRow?.def ?? 0) +
          bd.gearRows.fold<int>(0, (s, r) => s + r.def) +
          bd.setBonusRows.fold<int>(0, (s, r) => s + r.def) +
          bd.passiveRows.fold<int>(0, (s, r) => s + r.def);
      final sumCrit = bd.baseRow.crit +
          (bd.jobRow?.crit ?? 0) +
          bd.gearRows.fold<int>(0, (s, r) => s + r.crit) +
          bd.setBonusRows.fold<int>(0, (s, r) => s + r.crit) +
          bd.passiveRows.fold<int>(0, (s, r) => s + r.crit);

      expect(sumAtk, rpg.totalAtk);
      expect(sumHp, rpg.totalHp);
      expect(sumDef, rpg.totalDef);
      expect(sumCrit.clamp(0, 85), rpg.totalCrit);
      expect(bd.totalPower, rpg.totalPower);
      expect(bd.setBonusRows, isNotEmpty);
      expect(bd.gearRows.length, 2);
      expect(bd.passiveRows.length, 2);
    });

    testWidgets('HeroStatsBreakdownSheet renders without overflow on 320dp screen', (tester) async {
      SharedPreferences.setMockInitialValues({'rpg_level': 10});
      final rpg = _makeRpg(
        random: _HighRollRandom(),
        clock: () => DateTime(2026, 12, 8),
        store: [],
      );
      await rpg.load();

      tester.view.physicalSize = const Size(960, 1920);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: rpg,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.5),
            ),
            child: MaterialApp(
              theme: AppTheme.light,
              builder: (context, child) =>
                  ResponsiveViewport(child: child ?? const SizedBox.shrink()),
              home: const Scaffold(body: HeroStatsBreakdownSheet()),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('hero status breakdown'), findsOneWidget);
      expect(find.text('base & job'), findsOneWidget);
      expect(find.text('equipped gear (0/4)'), findsOneWidget);
      expect(find.text('set bonuses'), findsOneWidget);
    });
  });

  group('Part 15 — NotificationService Local Timezone Resolution', () {
    test('resolves common offsets to canonical IANA timezones offline', () {
      final wib = NotificationService.resolveLocalLocation(
        offset: const Duration(hours: 7),
      );
      expect(wib.name, 'Asia/Jakarta');

      final wita = NotificationService.resolveLocalLocation(
        offset: const Duration(hours: 8),
      );
      expect(wita.name, 'Asia/Makassar');

      final wit = NotificationService.resolveLocalLocation(
        offset: const Duration(hours: 9),
      );
      expect(wit.name, 'Asia/Jayapura');

      final utc = NotificationService.resolveLocalLocation(
        offset: Duration.zero,
      );
      expect(utc.currentTimeZone.offset, 0);
    });
  });
}
