import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/quest/quest_screen.dart';

void main() {
  group('RPG Combat Rebalance & Shop', () {
    test('hero at or above recommendedPower wins >= 90% of Stage 1–4 simulations', () async {
      // Stage 1: Rec. Power 120 -> Level 2 base stats give Power 120
      // Stage 2: Rec. Power 260 -> Level 5 + starter gear
      // Stage 3: Rec. Power 480 -> Level 8 + rare gear
      // Stage 4: Rec. Power 800 -> Level 12 + epic/legendary gear
      final configs = <({int level, List<RpgGear> gear, BossDefinition boss})>[
        (
          level: 2,
          gear: const [],
          boss: kDungeonBosses[0],
        ),
        (
          level: 5,
          gear: [
            RpgGear(
              id: 's2_w',
              templateId: 'matcha_wand',
              name: 'matcha wand',
              slot: GearSlot.weapon,
              rarity: GearRarity.uncommon,
              atk: 16,
              hp: 10,
              def: 2,
              crit: 4,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
            RpgGear(
              id: 's2_a',
              templateId: 'cozy_cardigan',
              name: 'cozy cardigan',
              slot: GearSlot.armor,
              rarity: GearRarity.uncommon,
              atk: 2,
              hp: 50,
              def: 10,
              crit: 1,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
          ],
          boss: kDungeonBosses[1],
        ),
        (
          level: 8,
          gear: [
            RpgGear(
              id: 's3_w',
              templateId: 'starlight_staff',
              name: 'starlight staff',
              slot: GearSlot.weapon,
              rarity: GearRarity.epic,
              atk: 34,
              hp: 14,
              def: 4,
              crit: 10,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
            RpgGear(
              id: 's3_a',
              templateId: 'ribbon_robe',
              name: 'ribbon robe',
              slot: GearSlot.armor,
              rarity: GearRarity.epic,
              atk: 6,
              hp: 110,
              def: 20,
              crit: 3,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
          ],
          boss: kDungeonBosses[2],
        ),
        (
          level: 12,
          gear: [
            RpgGear(
              id: 's4_w',
              templateId: 'starlight_staff',
              name: 'starlight staff',
              slot: GearSlot.weapon,
              rarity: GearRarity.legendary,
              atk: 64,
              hp: 25,
              def: 8,
              crit: 18,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
            RpgGear(
              id: 's4_a',
              templateId: 'ribbon_robe',
              name: 'ribbon robe',
              slot: GearSlot.armor,
              rarity: GearRarity.legendary,
              atk: 10,
              hp: 220,
              def: 35,
              crit: 5,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
            RpgGear(
              id: 's4_c',
              templateId: 'moon_crystal',
              name: 'moon crystal',
              slot: GearSlot.charm,
              rarity: GearRarity.epic,
              atk: 18,
              hp: 40,
              def: 8,
              crit: 8,
              isEquipped: true,
              obtainedAt: DateTime(2026, 12, 4),
            ),
          ],
          boss: kDungeonBosses[3],
        ),
      ];

      for (final cfg in configs) {
        var wins = 0;
        const trials = 50;
        for (int i = 0; i < trials; i++) {
          SharedPreferences.setMockInitialValues({'rpg_level': cfg.level});
          final store = List<RpgGear>.from(cfg.gear);
          final rpg = RpgProvider(
            random: math.Random(1000 + i),
            loadGear: () async => store,
            insertGear: (g) async => store.add(g),
            updateGear: (_) async {},
            deleteGear: (_) async {},
            hasClaim: (_) async => false,
            insertClaim: (_) async {},
          );
          await rpg.load();
          expect(
            rpg.totalPower,
            greaterThanOrEqualTo(cfg.boss.recommendedPower),
            reason: 'Setup for ${cfg.boss.name} must meet recommendedPower',
          );

          final result = await rpg.fightBoss(cfg.boss);
          if (result != null && result.victory) wins++;
        }

        expect(
          wins / trials,
          greaterThanOrEqualTo(0.90),
          reason: '${cfg.boss.name} win rate was $wins/$trials',
        );
      }
    });

    test('Star Shard Shop, autoEquipBest, and salvageExtras work', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_star_shards': 500,
        'rpg_raid_keys': 1,
      });
      final store = <RpgGear>[
        RpgGear(
          id: 'c1',
          templateId: 'matcha_wand',
          name: 'matcha wand',
          slot: GearSlot.weapon,
          rarity: GearRarity.common,
          atk: 10,
          hp: 6,
          def: 1,
          crit: 3,
          isEquipped: true,
          obtainedAt: DateTime(2026, 12, 4),
        ),
        RpgGear(
          id: 'r1',
          templateId: 'starlight_staff',
          name: 'starlight staff',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          atk: 24,
          hp: 8,
          def: 2,
          crit: 8,
          isEquipped: false,
          obtainedAt: DateTime(2026, 12, 4),
        ),
      ];

      final rpg = RpgProvider(
        random: math.Random(42),
        loadGear: () async => store,
        insertGear: (g) async => store.add(g),
        updateGear: (g) async {
          final i = store.indexWhere((e) => e.id == g.id);
          if (i >= 0) store[i] = g;
        },
        deleteGear: (id) async => store.removeWhere((e) => e.id == id),
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();

      // Auto-equip best swaps common weapon for rare weapon
      final equippedChanged = await rpg.autoEquipBest();
      expect(equippedChanged, 1);
      expect(rpg.equippedBySlot[GearSlot.weapon]!.id, 'r1');

      // Salvage extras removes unequipped common c1 (+12 shards)
      final preview = rpg.salvageExtrasPreview();
      expect(preview.count, 1);
      expect(preview.totalShards, 12);
      final salvaged = await rpg.salvageExtras();
      expect(salvaged.count, 1);
      expect(rpg.starShards, 512);

      // Buy Mystery Gear Box (55 shards)
      final boxRes = await rpg.buyShopItem(ShopItemType.mysteryGearBox);
      expect(boxRes.success, isTrue);
      expect(boxRes.droppedGear, isNotNull);
      expect(boxRes.droppedGear!.rarity.index, greaterThanOrEqualTo(GearRarity.uncommon.index));
      expect(rpg.starShards, 457);

      // Buy Royal Star Chest (160 shards)
      final chestRes = await rpg.buyShopItem(ShopItemType.royalStarChest);
      expect(chestRes.success, isTrue);
      expect(chestRes.droppedGear, isNotNull);
      expect(chestRes.droppedGear!.rarity.index, greaterThanOrEqualTo(GearRarity.rare.index));

      // Buy Raid Key (45 shards)
      final keyRes = await rpg.buyShopItem(ShopItemType.raidKey);
      expect(keyRes.success, isTrue);
      expect(keyRes.raidKeysGained, 1);
      expect(rpg.raidKeys, 2);

      // Buy Garden Fertilizer (55 shards)
      final fertRes = await rpg.buyShopItem(ShopItemType.fertilizerTicket);
      expect(fertRes.success, isTrue);
      expect(fertRes.fertilizerTicketsGained, 1);

      // Buy EXP Potion (30 shards)
      final expRes = await rpg.buyShopItem(ShopItemType.expPotion);
      expect(expRes.success, isTrue);
      expect(expRes.expGained, 60);
    });

    testWidgets('RaidKeyPopup displays story and key count', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => RaidKeyPopup.show(
                  context,
                  currentKeys: 3,
                  maxKeys: 10,
                  storyIndex: 0,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('rare raid key discovered!'), findsOneWidget);
      expect(find.text('raid keys: 3/10'), findsOneWidget);
      expect(find.text('keep key'), findsOneWidget);
      expect(find.text('go to quest'), findsOneWidget);
    });

    testWidgets('QuestScreen opens Shop & GearDetailSheet', (tester) async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 100});
      final gear = [
        RpgGear(
          id: 'g_test',
          templateId: 'matcha_wand',
          name: 'matcha wand',
          slot: GearSlot.weapon,
          rarity: GearRarity.common,
          atk: 10,
          hp: 6,
          def: 1,
          crit: 3,
          obtainedAt: DateTime(2026, 12, 4),
        ),
      ];
      final rpg = RpgProvider(
        loadGear: () async => gear,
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
          ],
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('shop'), findsOneWidget);
      await tester.tap(find.text('shop'));
      await tester.pumpAndSettle();
      expect(find.text('star shard shop'), findsOneWidget);
      expect(find.text('mystery gear box'), findsOneWidget);

      // Dismiss shop sheet
      Navigator.of(tester.element(find.text('star shard shop'))).pop();
      await tester.pumpAndSettle();

      // Switch to gear sub-tab and tap gear card to open GearDetailSheet
      await tester.tap(find.text('gear'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('matcha wand +1'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('matcha wand +1'));
      await tester.pumpAndSettle();

      expect(find.text('equip'), findsWidgets);
      expect(find.textContaining('upgrade ('), findsOneWidget);
      expect(find.text('salvage (+12 shards)'), findsOneWidget);
    });

    test('Dungeon Key vs Raid Key hierarchy & 5:1 crafting', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_dungeon_keys': 6,
        'rpg_raid_keys': 0,
        'rpg_level': 5,
      });
      final rpg = RpgProvider(
        random: math.Random(7),
        loadGear: () async => const [],
        insertGear: (_) async {},
        updateGear: (_) async {},
        deleteGear: (_) async {},
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();

      expect(kGearTemplates.length, greaterThanOrEqualTo(28));
      expect(rpg.dungeonKeys, 6);
      expect(rpg.raidKeys, 0);
      expect(rpg.canCraftRaidKey, isTrue);

      // Craft 5 dungeon keys -> 1 raid key
      expect(await rpg.craftRaidKeyFromDungeonKeys(), isTrue);
      expect(rpg.dungeonKeys, 1);
      expect(rpg.raidKeys, 1);

      // Dungeon stage consumes 1 dungeon key
      final stageRes = await rpg.fightBoss(kDungeonBosses.first);
      expect(stageRes, isNotNull);
      expect(rpg.dungeonKeys, 0);

      // Cannot enter dungeon stage with 0 dungeon keys
      expect(await rpg.fightBoss(kDungeonBosses.first), isNull);
    });

    test('ExpenseProvider exports monthly totals without legacy budgets', () async {
      SharedPreferences.setMockInitialValues({'expense_monthly_budget': 500000});
      final store = <ExpenseModel>[];
      final exp = ExpenseProvider(
        loadExpenses: () async => store,
        insertExpense: (e) async => store.add(e),
        updateExpense: (e) async {
          final i = store.indexWhere((x) => x.id == e.id);
          if (i >= 0) store[i] = e;
        },
        deleteExpense: (id) async => store.removeWhere((x) => x.id == id),
      );
      await exp.load();

      final added = await exp.addExpense(
        amount: 35000,
        title: 'iced matcha latte',
        categoryId: 'coffee',
        paymentMethod: 'qris',
        spentAt: DateTime(2026, 12, 6, 10, 0),
      );
      expect(exp.totalForMonth(2026, 12), 35000);

      await exp.updateExpense(added.copyWith(amount: 42000));
      expect(exp.totalForMonth(2026, 12), 42000);

      final summary = exp.exportMonthSummaryMarkdown(2026, 12);
      expect(summary, contains('rp 42.000'));
      expect(summary, contains('transactions: 1'));
      expect(summary, isNot(contains('budget')));
      expect(summary, isNot(contains('rp 500.000')));
      expect(summary, contains('iced matcha latte'));

      await exp.deleteExpense(added.id);
      expect(exp.totalForMonth(2026, 12), 0);
    });
  });
}
