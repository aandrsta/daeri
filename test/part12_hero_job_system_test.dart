import 'dart:math' as math;

import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/features/quest/job_roll_sheet.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

RpgProvider _buildRpg({
  required List<RpgGear> store,
  math.Random? random,
}) {
  final claims = <String>{};
  return RpgProvider(
    random: random ?? _SeqRandom(ints: [0], doubles: [0.5]),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 12 — Hero Job System (Lv. 5)', () {
    test(
      'novice (< lv. 5) cannot roll job or buy job scroll and can equip any gear',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_level': 4,
          'rpg_star_shards': 300,
        });
        final now = DateTime(2026, 12, 8);
        final store = <RpgGear>[
          RpgGear(
            id: 'w1',
            templateId: 'sakura_katana',
            name: 'sakura katana',
            slot: GearSlot.weapon,
            rarity: GearRarity.rare,
            atk: 20,
            hp: 8,
            def: 2,
            crit: 6,
            obtainedAt: now,
          ),
        ];
        final rpg = _buildRpg(store: store);
        await rpg.load();

        expect(rpg.isJobUnlocked, isFalse);
        expect(rpg.canAwakenJob, isFalse);
        expect((await rpg.rollJob()).success, isFalse);
        expect((await rpg.buyShopItem(ShopItemType.jobScroll)).success, isFalse);
        expect(await rpg.equipGear('w1'), isTrue);
        expect(rpg.equippedBySlot[GearSlot.weapon]?.id, 'w1');
      },
    );

    test(
      'lv. 5 awakening rolls job, unequips off-class gear safely, and grants rare starter weapon',
      () async {
        SharedPreferences.setMockInitialValues({'rpg_level': 5});
        final now = DateTime(2026, 12, 8);
        // Currently equipped with starlight_staff (starlightMage only)
        final store = <RpgGear>[
          RpgGear(
            id: 'staff_old',
            templateId: 'starlight_staff',
            name: 'starlight staff',
            slot: GearSlot.weapon,
            rarity: GearRarity.uncommon,
            atk: 16,
            hp: 6,
            def: 1,
            crit: 5,
            isEquipped: true,
            obtainedAt: now,
          ),
          RpgGear(
            id: 'pet1',
            templateId: 'mochi_bunny',
            name: 'mochi bunny',
            slot: GearSlot.companion,
            rarity: GearRarity.common,
            atk: 5,
            hp: 20,
            def: 4,
            crit: 2,
            isEquipped: true,
            obtainedAt: now,
          ),
        ];
        // int=0 rolls HeroJob.petalBlade
        final rpg = _buildRpg(store: store, random: _SeqRandom(ints: [0]));
        await rpg.load();

        expect(rpg.canAwakenJob, isTrue);
        final res = await rpg.rollJob();
        expect(res.success, isTrue);
        expect(res.newJob, HeroJob.petalBlade);
        expect(res.unequippedCount, 1);
        expect(res.starterWeapon, isNotNull);
        expect(res.starterWeapon!.templateId, 'sakura_katana');
        expect(res.starterWeapon!.rarity, GearRarity.rare);
        expect(res.starterWeapon!.isEquipped, isTrue);

        // Old off-class staff stays safely in bag, unequipped, and cannot be re-equipped
        final oldStaff = rpg.gear.firstWhere((g) => g.id == 'staff_old');
        expect(oldStaff.isEquipped, isFalse);
        expect(rpg.canEquipGear(oldStaff), isFalse);
        expect(await rpg.equipGear('staff_old'), isFalse);

        // Universal companion remains equipped & compatible
        final pet = rpg.gear.firstWhere((g) => g.id == 'pet1');
        expect(pet.isEquipped, isTrue);
        expect(rpg.canEquipGear(pet), isTrue);
      },
    );

    test(
      'free reroll (1x) and job scroll (120 shards) guarantee a different job',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_level': 6,
          'rpg_hero_job': HeroJob.petalBlade.name,
          'rpg_star_shards': 200,
        });
        final store = <RpgGear>[];
        final rpg = _buildRpg(store: store, random: _SeqRandom(ints: [0, 1]));
        await rpg.load();

        expect(rpg.canFreeRerollJob, isTrue);
        final reroll = await rpg.rollJob(isFreeReroll: true);
        expect(reroll.success, isTrue);
        expect(reroll.newJob, isNot(HeroJob.petalBlade));
        expect(rpg.canFreeRerollJob, isFalse);

        // Second free reroll fails
        expect((await rpg.rollJob(isFreeReroll: true)).success, isFalse);

        // Buy job scroll in shop (120 shards) and use it
        final buy = await rpg.buyShopItem(ShopItemType.jobScroll);
        expect(buy.success, isTrue);
        expect(buy.jobScrollsGained, 1);
        expect(rpg.jobScrolls, 1);
        expect(rpg.starShards, 80);

        final prevJob = rpg.heroJob;
        final scrollRoll = await rpg.rollJob(useScroll: true);
        expect(scrollRoll.success, isTrue);
        expect(scrollRoll.newJob, isNot(prevJob));
        expect(rpg.jobScrolls, 0);
      },
    );

    test(
      'passive class perks, active Turn-3 skills, and cloverRanger bonus shards work',
      () async {
        // Compare base stats at lv. 5 across jobs
        Future<({int atk, int hp, int def, int crit})> statsFor(
          HeroJob? job,
        ) async {
          SharedPreferences.setMockInitialValues({
            'rpg_level': 5,
            if (job != null) 'rpg_hero_job': job.name,
          });
          final rpg = _buildRpg(store: <RpgGear>[]);
          await rpg.load();
          return (
            atk: rpg.baseAtk,
            hp: rpg.baseHp,
            def: rpg.baseDef,
            crit: rpg.baseCrit,
          );
        }

        final novice = await statsFor(null);
        final blade = await statsFor(HeroJob.petalBlade);
        final mage = await statsFor(HeroJob.starlightMage);
        final guardian = await statsFor(HeroJob.honeyGuardian);
        final ranger = await statsFor(HeroJob.cloverRanger);

        expect(blade.atk, greaterThan(novice.atk));
        expect(mage.atk, greaterThan(blade.atk));
        expect(guardian.hp, greaterThan(novice.hp));
        expect(guardian.def, greaterThan(novice.def));
        expect(ranger.crit, novice.crit + 8);

        // Active Turn-3 skill triggers in fightBoss against a high-HP boss
        SharedPreferences.setMockInitialValues({
          'rpg_level': 6,
          'rpg_hero_job': HeroJob.starlightMage.name,
          'rpg_raid_keys': 2,
        });
        final mageRpg = _buildRpg(
          store: <RpgGear>[],
          random: _SeqRandom(ints: [50, 10], doubles: [0.5]),
        );
        await mageRpg.load();
        final battle = await mageRpg.fightBoss(kWeeklyRaidBoss);
        expect(battle, isNotNull);
        expect(
          battle!.turns.any((t) => t.message.contains('starlight burst')),
          isTrue,
        );

        // Clover Ranger earns +10% bonus shards on task reward
        SharedPreferences.setMockInitialValues({
          'rpg_level': 5,
          'rpg_hero_job': HeroJob.cloverRanger.name,
        });
        final rangerRpg = _buildRpg(store: <RpgGear>[]);
        await rangerRpg.load();
        final taskRes = await rangerRpg.claimTaskReward('todo_ranger_1');
        expect(taskRes.shardsGained, greaterThan(RpgProvider.taskRewardShards));
      },
    );

    test(
      'Gear Class Reforge converts off-class gear to active job while preserving rarity, level & stars',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_level': 6,
          'rpg_hero_job': HeroJob.honeyGuardian.name,
          'rpg_star_shards': 100,
          'rpg_star_prisms': 2,
        });
        final now = DateTime(2026, 12, 8);
        final store = <RpgGear>[
          RpgGear(
            id: 'off_w',
            templateId: 'sakura_katana', // petalBlade only
            name: 'sakura katana',
            slot: GearSlot.weapon,
            rarity: GearRarity.legendary,
            level: 5,
            rating: 3,
            atk: 80,
            hp: 30,
            def: 10,
            crit: 22,
            isEquipped: false,
            obtainedAt: now,
          ),
        ];
        final rpg = _buildRpg(store: store, random: _SeqRandom(ints: [0]));
        await rpg.load();

        expect(rpg.reforgableOffClassGear.length, 1);
        final res = await rpg.reforgeGearForJob('off_w');
        expect(res.success, isTrue);
        expect(res.resultGear, isNotNull);
        expect(res.resultGear!.isCompatibleWith(HeroJob.honeyGuardian), isTrue);
        expect(res.resultGear!.rarity, GearRarity.legendary);
        expect(res.resultGear!.level, 5);
        expect(res.resultGear!.rating, 3);
        expect(rpg.starPrisms, 1);
        expect(rpg.starShards, 55); // 100 - 45
        expect(rpg.reforgableOffClassGear, isEmpty);
      },
    );

    test(
      'smart loot bias picks compatible gear when random roll < 0.65',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_level': 5,
          'rpg_hero_job': HeroJob.honeyGuardian.name,
          'rpg_star_shards': 300,
        });
        final store = <RpgGear>[];
        // double 0.10 < 0.65 triggers compatible pool bias
        final rpg = _buildRpg(
          store: store,
          random: _SeqRandom(ints: [0], doubles: [0.10]),
        );
        await rpg.load();

        final res = await rpg.buyShopItem(ShopItemType.weaponCrate);
        expect(res.success, isTrue);
        expect(res.droppedGear, isNotNull);
        expect(res.droppedGear!.isCompatibleWith(HeroJob.honeyGuardian), isTrue);
      },
    );

    testWidgets(
      'QuestScreen shows Lv. 5 awakening banner and JobRollSheet uses DepartureMono',
      (tester) async {
        SharedPreferences.setMockInitialValues({'rpg_level': 5});
        final rpg = _buildRpg(store: <RpgGear>[]);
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
        final codex = CodexProvider(
          loadDiscoveries: () async => const [],
          upsertDiscovery: (_) async {},
        );
        await codex.load();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<RpgProvider>.value(value: rpg),
              ChangeNotifierProvider<PlantProvider>.value(value: plant),
              ChangeNotifierProvider<BadgeProvider>.value(value: badges),
              ChangeNotifierProvider<CodexProvider>.value(value: codex),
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
            child: MaterialApp(theme: AppTheme.light, home: const QuestScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('roll job!'), findsOneWidget);
        expect(find.textContaining('lv. 5 reached!'), findsOneWidget);

        // Verify JobRollSheet renders 100% DepartureMono
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<RpgProvider>.value(value: rpg),
              ChangeNotifierProvider<CodexProvider>.value(value: codex),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: JobRollSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('hero job awakening'), findsOneWidget);
        expect(find.text('roll hero job (free)'), findsOneWidget);
        for (final t in tester.widgetList<Text>(find.byType(Text))) {
          expect(
            t.style?.fontFamily,
            'DepartureMono',
            reason: 'Text "${t.data}" in JobRollSheet should use DepartureMono',
          );
        }
      },
    );
  });
}
