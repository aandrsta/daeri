import 'dart:math' as math;

import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/features/badges/badges_screen.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRandom implements math.Random {
  _FakeRandom({this.doubleValue = 0.5, List<int>? intValues})
      : _intValues = intValues ?? const [0];

  final double doubleValue;
  final List<int> _intValues;
  int _idx = 0;

  @override
  int nextInt(int max) {
    final v = _intValues[_idx % _intValues.length];
    _idx++;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() => doubleValue;
}

class _FakeJournalProvider extends JournalProvider {
  @override
  List<EntryModel> get entries => const [];
}

class _FakeTodoProvider extends TodoProvider {
  @override
  List<TodoModel> get todos => const [];
}

class _FakeHabitProvider extends HabitProvider {
  @override
  List<HabitModel> get habits => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 3 — BadgeProvider & BadgesScreen', () {
    test('catalog has 20 badges and checkAndUnlock unlocks matching badges once', () async {
      expect(kBadgeCatalog.length, 20);
      final store = <String, UnlockedBadge>{};
      final badges = BadgeProvider(
        loadBadges: () async => store.values.toList(),
        insertBadge: (b) async => store[b.badgeId] = b,
        updatePin: (id, pin) async =>
            store[id] = store[id]!.copyWith(isPinned: pin),
      );
      await badges.load();
      expect(badges.unlockedCount, 0);

      final first = await badges.checkAndUnlock(
        const BadgeProgressInput(
          plantTotalWaters: 3,
          plantTotalHarvests: 1,
          journalCount: 1,
          completedTodosCount: 10,
          rpgTotalGearCount: 1,
        ),
      );

      final firstIds = first.map((b) => b.id).toSet();
      expect(firstIds, containsAll([
        'first_sprout',
        'first_harvest',
        'dear_diary',
        'task_starter',
        'lucky_drop',
      ]));
      expect(badges.unlockedCount, 5);
      expect(badges.earnedPoints, greaterThan(0));

      // Re-evaluating with same input must not unlock duplicates
      final second = await badges.checkAndUnlock(
        const BadgeProgressInput(
          plantTotalWaters: 3,
          plantTotalHarvests: 1,
          journalCount: 1,
          completedTodosCount: 10,
          rpgTotalGearCount: 1,
        ),
      );
      expect(second, isEmpty);
    });

    test('togglePin enforces max 4 pinned badges and prioritizes preview', () async {
      final store = <String, UnlockedBadge>{};
      final badges = BadgeProvider(
        loadBadges: () async => store.values.toList(),
        insertBadge: (b) async => store[b.badgeId] = b,
        updatePin: (id, pin) async =>
            store[id] = store[id]!.copyWith(isPinned: pin),
      );
      await badges.load();

      await badges.checkAndUnlock(
        const BadgeProgressInput(
          plantTotalWaters: 3,
          plantBestStreak: 7,
          plantTotalHarvests: 1,
          hasRareOrHigherHarvest: true,
          unlockedFlowerSpeciesCount: 9,
        ),
      );
      expect(badges.unlockedCount, 5);
      expect(badges.earnedPoints, greaterThan(0));

      expect(await badges.togglePin('first_sprout'), isTrue);
      expect(await badges.togglePin('green_thumb'), isTrue);
      expect(await badges.togglePin('first_harvest'), isTrue);
      expect(await badges.togglePin('rare_bloom'), isTrue);
      expect(await badges.togglePin('flower_collector'), isFalse);
      expect(badges.pinnedCount, 4);
      expect(badges.previewBadges.length, 4);
    });

    testWidgets('BadgesScreen filters categories cleanly', (tester) async {
      final store = <String, UnlockedBadge>{};
      final badges = BadgeProvider(
        loadBadges: () async => store.values.toList(),
        insertBadge: (b) async => store[b.badgeId] = b,
        updatePin: (id, pin) async =>
            store[id] = store[id]!.copyWith(isPinned: pin),
      );
      await badges.load();
      await badges.checkAndUnlock(const BadgeProgressInput(journalCount: 1));

      SharedPreferences.setMockInitialValues({});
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

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<BadgeProvider>.value(value: badges),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<TodoProvider>.value(
              value: _FakeTodoProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
          ],
          child: const MaterialApp(home: BadgesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 20 achievements'), findsOneWidget);

      await tester.tap(find.text('journal'));
      await tester.pumpAndSettle();
      expect(find.text('dear diary'), findsOneWidget);

      await tester.tap(find.text('quest'));
      await tester.pumpAndSettle();
      expect(find.text('lucky drop'), findsOneWidget);
      expect(find.text('dear diary'), findsNothing);
    });
  });

  group('Part 4 — RpgProvider & QuestScreen', () {
    test('claimTaskReward enforces anti-exploit and handles 10% gear drop', () async {
      SharedPreferences.setMockInitialValues({});
      final gearStore = <RpgGear>[];
      final claims = <String>{};

      // doubleValue 0.05 < 0.10 guarantees drop; intValues [900, 0] -> Rare gear
      final rpg = RpgProvider(
        random: _FakeRandom(doubleValue: 0.05, intValues: [900, 0]),
        loadGear: () async => gearStore,
        insertGear: (g) async => gearStore.add(g),
        updateGear: (g) async {
          final i = gearStore.indexWhere((e) => e.id == g.id);
          if (i >= 0) gearStore[i] = g;
        },
        deleteGear: (id) async => gearStore.removeWhere((e) => e.id == id),
        hasClaim: (k) async => claims.contains(k),
        insertClaim: (k) async => claims.add(k),
      );
      await rpg.load();

      final first = await rpg.claimTaskReward('todo:abc');
      expect(first.claimed, isTrue);
      expect(first.expGained, RpgProvider.taskRewardExp);
      expect(first.shardsGained, RpgProvider.taskRewardShards);
      expect(first.droppedGear, isNotNull);
      expect(first.droppedGear!.rarity, GearRarity.rare);
      expect(rpg.gear.length, 1);

      // Re-checking the same task must NOT grant another reward or gear
      final duplicate = await rpg.claimTaskReward('todo:abc');
      expect(duplicate.claimed, isFalse);
      expect(rpg.gear.length, 1);
      expect(rpg.starShards, RpgProvider.taskRewardShards);
    });

    test('equip, upgrade, dismantle & passive power bonus work accurately', () async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 50});
      final w1 = RpgGear(
        id: 'g1',
        templateId: 'matcha_wand',
        name: 'matcha wand',
        slot: GearSlot.weapon,
        rarity: GearRarity.common,
        atk: 10,
        hp: 6,
        def: 1,
        crit: 3,
        obtainedAt: DateTime(2026, 12, 4),
      );
      final w2 = RpgGear(
        id: 'g2',
        templateId: 'starlight_staff',
        name: 'starlight staff',
        slot: GearSlot.weapon,
        rarity: GearRarity.rare,
        atk: 22,
        hp: 7,
        def: 2,
        crit: 7,
        obtainedAt: DateTime(2026, 12, 4),
      );
      final gearStore = <RpgGear>[w1, w2];
      final rpg = RpgProvider(
        loadGear: () async => gearStore,
        insertGear: (g) async => gearStore.add(g),
        updateGear: (g) async {
          final i = gearStore.indexWhere((e) => e.id == g.id);
          if (i >= 0) gearStore[i] = g;
        },
        deleteGear: (id) async => gearStore.removeWhere((e) => e.id == id),
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();

      final basePower = rpg.totalPower;
      await rpg.equipGear('g1');
      expect(rpg.equippedSlotsCount, 1);
      expect(rpg.totalPower, greaterThan(basePower));

      // Equipping g2 in same slot unequips g1
      await rpg.equipGear('g2');
      expect(rpg.equippedSlotsCount, 1);
      expect(rpg.equippedBySlot[GearSlot.weapon]!.id, 'g2');

      // Upgrade g2 (costs 15 shards)
      final upgraded = await rpg.upgradeGear('g2');
      expect(upgraded, isTrue);
      expect(rpg.starShards, 35);
      expect(rpg.equippedBySlot[GearSlot.weapon]!.level, 2);

      // Cannot dismantle equipped gear, can dismantle unequipped g1
      expect(await rpg.dismantleGear('g2'), 0);
      final dismantledShards = await rpg.dismantleGear('g1');
      expect(dismantledShards, GearRarity.common.dismantleBaseShards);
      expect(rpg.gear.length, 1);

      // Passive bonus from garden & badges channels into real combat stats
      final beforePassive = rpg.totalPower;
      final beforeAtk = rpg.totalAtk;
      final beforeHp = rpg.totalHp;
      final beforeDef = rpg.totalDef;
      rpg.updatePassiveBonuses(unlockedSpeciesCount: 3, unlockedBadgesCount: 4);
      expect(rpg.totalAtk, beforeAtk + 7);
      expect(rpg.totalHp, beforeHp + 28);
      expect(rpg.totalDef, beforeDef + 3);
      expect(rpg.totalPower, greaterThan(beforePassive));
    });

    test('dungeon boss and persistent weekly raid boss work', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_level': 10,
        'rpg_raid_keys': 2,
      });
      final gearStore = <RpgGear>[];
      final rpg = RpgProvider(
        random: _FakeRandom(doubleValue: 0.1, intValues: [10]),
        loadGear: () async => gearStore,
        insertGear: (g) async => gearStore.add(g),
        updateGear: (_) async {},
        deleteGear: (_) async {},
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();

      // Fight Stage 1 Sleepy Slime
      final stage1Result = await rpg.fightBoss(kDungeonBosses.first);
      expect(stage1Result, isNotNull);
      expect(stage1Result!.victory, isTrue);
      expect(rpg.highestStage, 1);
      expect(stage1Result.fertilizerTicketsGained, 1);

      // Raid Weekly Boss (consumes 1 key; if not defeated, HP stays reduced)
      final raidResult = await rpg.fightBoss(kWeeklyRaidBoss);
      expect(raidResult, isNotNull);
      expect(rpg.raidKeys, 1);
      expect(raidResult!.totalDamageDealt, greaterThan(0));
    });

    testWidgets('QuestScreen renders hero stats, slots, and bosses', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'rpg_level': 2, 'rpg_raid_keys': 3});
      final rpg = RpgProvider(
        loadGear: () async => const [],
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();
      final plant = PlantProvider(
        loadHarvests: () async => const [],
        insertHarvest: (_) async {},
      );
      await plant.load();
      final badges = BadgeProvider(
        loadBadges: () async => const [],
        insertBadge: (_) async {},
      );
      await badges.load();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<BadgeProvider>.value(value: badges),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<TodoProvider>.value(
              value: _FakeTodoProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
          ],
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('daeri quest'), findsOneWidget);
      expect(find.textContaining('lv. 2'), findsOneWidget);
      expect(find.text('battle'), findsOneWidget);
      expect(find.text('gear'), findsOneWidget);

      await tester.tap(find.text('gear'));
      await tester.pumpAndSettle();
      expect(find.text('equipped'), findsOneWidget);

      await tester.tap(find.text('battle'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('weekly raid'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('weekly raid'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('dungeon stages'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('dungeon stages'), findsOneWidget);
    });
  });
}
