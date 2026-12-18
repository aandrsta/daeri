import 'dart:math' as math;

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:daeri/features/quest/quest_shop_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

RpgProvider _makeRpg({
  required DateTime Function() clock,
  List<RpgGear>? gearStore,
  int seed = 7,
}) {
  final store = gearStore ?? <RpgGear>[];
  return RpgProvider(
    random: math.Random(seed),
    clock: clock,
    loadGear: () async => List<RpgGear>.from(store),
    insertGear: (g) async => store.insert(0, g),
    updateGear: (g) async {
      final idx = store.indexWhere((x) => x.id == g.id);
      if (idx >= 0) store[idx] = g;
    },
    deleteGear: (id) async => store.removeWhere((x) => x.id == id),
    hasClaim: (_) async => false,
    insertClaim: (_) async {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 31 — Shop Daily Purchase Limits', () {
    test('every shop item defines a positive dailyLimit and blocks excess purchases', () async {
      var now = DateTime(2026, 12, 8, 10, 0);
      SharedPreferences.setMockInitialValues({
        'rpg_star_shards': 50000,
        'rpg_level': 10,
        'rpg_dungeon_keys': 0,
        'rpg_raid_keys': 0,
      });
      final rpg = _makeRpg(clock: () => now);
      await rpg.load();

      expect(kShopItems.length, ShopItemType.values.length);
      for (final item in kShopItems) {
        expect(item.dailyLimit, greaterThan(0));
        expect(rpg.shopRemainingToday(item.type), item.dailyLimit);

        for (var i = 0; i < item.dailyLimit; i++) {
          final res = await rpg.buyShopItem(item.type);
          expect(
            res.success,
            isTrue,
            reason: '${item.type.name} purchase #${i + 1} should succeed',
          );
        }

        expect(rpg.isShopItemSoldOutToday(item.type), isTrue);
        expect(rpg.shopRemainingToday(item.type), 0);

        final shardsBeforeBlocked = rpg.starShards;
        final blocked = await rpg.buyShopItem(item.type);
        expect(blocked.success, isFalse);
        expect(blocked.message, contains('daily limit reached'));
        expect(rpg.starShards, shardsBeforeBlocked);
      }

      // Reload on same day preserves daily counters
      await rpg.load();
      expect(rpg.isShopItemSoldOutToday(ShopItemType.dungeonKey), isTrue);
      expect(rpg.shopPurchasedToday(ShopItemType.dungeonKey), 2);
      expect(rpg.shopPurchasedToday(ShopItemType.raidKey), 1);

      // Next day resets daily shop limits cleanly
      now = DateTime(2026, 12, 9, 8, 0);
      expect(rpg.isShopItemSoldOutToday(ShopItemType.dungeonKey), isFalse);
      expect(
        rpg.shopRemainingToday(ShopItemType.dungeonKey),
        rpg.shopDailyLimitFor(ShopItemType.dungeonKey),
      );
      final nextDayBuy = await rpg.buyShopItem(ShopItemType.dungeonKey);
      expect(nextDayBuy.success, isTrue);
    });
  });

  group('Part 31 — Weekly Limits for Dungeon, Raid & Starlight Tower', () {
    test('dungeon enforces maxWeeklyDungeonAttempts and resets on Monday', () async {
      var now = DateTime(2026, 12, 8, 12, 0); // Tuesday
      SharedPreferences.setMockInitialValues({
        'rpg_dungeon_keys': 15,
        'rpg_level': 20,
      });
      final rpg = _makeRpg(clock: () => now);
      await rpg.load();

      expect(rpg.weeklyDungeonAttemptsRemaining, RpgProvider.maxWeeklyDungeonAttempts);

      for (var i = 0; i < RpgProvider.maxWeeklyDungeonAttempts; i++) {
        final res = await rpg.fightBoss(kDungeonBosses.first);
        expect(res, isNotNull, reason: 'dungeon run #${i + 1} should succeed');
      }

      expect(rpg.weeklyDungeonAttempts, RpgProvider.maxWeeklyDungeonAttempts);
      expect(rpg.weeklyDungeonAttemptsRemaining, 0);
      expect(rpg.canEnterWeeklyDungeon, isFalse);

      final keysBeforeCap = rpg.dungeonKeys;
      final blocked = await rpg.fightBoss(kDungeonBosses.first);
      expect(blocked, isNull);
      expect(rpg.dungeonKeys, keysBeforeCap);

      // Persists across reload in the same week
      await rpg.load();
      expect(rpg.canEnterWeeklyDungeon, isFalse);
      expect(rpg.weeklyDungeonAttemptsRemaining, 0);

      // Resets on next Monday (2026-12-14)
      now = DateTime(2026, 12, 14, 0, 5);
      expect(rpg.weeklyDungeonAttempts, 0);
      expect(rpg.weeklyDungeonAttemptsRemaining, RpgProvider.maxWeeklyDungeonAttempts);
      expect(rpg.canEnterWeeklyDungeon, isTrue);
      expect(await rpg.fightBoss(kDungeonBosses.first), isNotNull);
    });

    test('weekly raid enforces maxWeeklyRaidAttempts and resets on Monday', () async {
      var now = DateTime(2026, 12, 9, 14, 0); // Wednesday
      SharedPreferences.setMockInitialValues({
        'rpg_raid_keys': 8,
        'rpg_level': 15,
      });
      final rpg = _makeRpg(clock: () => now);
      await rpg.load();

      expect(rpg.weeklyRaidAttemptsRemaining, RpgProvider.maxWeeklyRaidAttempts);

      for (var i = 0; i < RpgProvider.maxWeeklyRaidAttempts; i++) {
        final res = await rpg.fightBoss(kWeeklyRaidBoss);
        expect(res, isNotNull, reason: 'raid attempt #${i + 1} should succeed');
      }

      expect(rpg.weeklyRaidAttempts, RpgProvider.maxWeeklyRaidAttempts);
      expect(rpg.weeklyRaidAttemptsRemaining, 0);
      expect(rpg.canEnterWeeklyRaid, isFalse);

      final raidKeysBeforeCap = rpg.raidKeys;
      expect(await rpg.fightBoss(kWeeklyRaidBoss), isNull);
      expect(rpg.raidKeys, raidKeysBeforeCap);

      // Next Monday resets weekly raid attempts
      now = DateTime(2026, 12, 14, 9, 0);
      expect(rpg.weeklyRaidAttempts, 0);
      expect(rpg.weeklyRaidAttemptsRemaining, RpgProvider.maxWeeklyRaidAttempts);
      expect(rpg.canEnterWeeklyRaid, isTrue);
    });

    test('starlight tower enforces both 3/day and 12/week limits independently of monthly floor', () async {
      // Monday Dec 7, 2026
      var now = DateTime(2026, 12, 7, 10, 0);
      SharedPreferences.setMockInitialValues({
        'rpg_level': 60,
      });
      final rpg = _makeRpg(clock: () => now);
      await rpg.load();

      // 4 days * 3 attempts = 12 weekly attempts
      for (var day = 0; day < 4; day++) {
        now = DateTime(2026, 12, 7 + day, 10, 0);
        expect(rpg.towerDailyAttemptsRemaining, RpgProvider.maxDailyTowerAttempts);
        for (var t = 0; t < RpgProvider.maxDailyTowerAttempts; t++) {
          final res = await rpg.fightTowerFloor();
          expect(res, isNotNull);
        }
        // 4th attempt on the same day is blocked by daily cap
        expect(await rpg.fightTowerFloor(), isNull);
      }

      expect(rpg.towerWeeklyAttemptsUsed, RpgProvider.maxWeeklyTowerAttempts);
      expect(rpg.towerWeeklyAttemptsRemaining, 0);
      expect(rpg.isTowerWeeklyLimitReached, isTrue);

      // Day 5 (Friday Dec 11) in the same week: daily quota is 3, but weekly cap is 0
      now = DateTime(2026, 12, 11, 10, 0);
      expect(rpg.towerDailyAttemptsRemaining, RpgProvider.maxDailyTowerAttempts);
      expect(rpg.towerWeeklyAttemptsRemaining, 0);
      expect(rpg.towerAttemptsRemaining, 0);
      expect(await rpg.fightTowerFloor(), isNull);

      final clearedFloorBeforeMonday = rpg.towerFloor;
      expect(clearedFloorBeforeMonday, greaterThan(0));

      // Next Monday (Dec 14, same month) resets weekly quota, keeps monthly towerFloor
      now = DateTime(2026, 12, 14, 10, 0);
      expect(rpg.towerWeeklyAttemptsUsed, 0);
      expect(rpg.towerWeeklyAttemptsRemaining, RpgProvider.maxWeeklyTowerAttempts);
      expect(rpg.isTowerWeeklyLimitReached, isFalse);
      expect(rpg.towerAttemptsRemaining, RpgProvider.maxDailyTowerAttempts);
      expect(rpg.towerFloor, clearedFloorBeforeMonday);
      expect(await rpg.fightTowerFloor(), isNotNull);
    });

    test('daily bounties skip bounty_raid and bounty_battle when weekly quotas are exhausted', () async {
      for (var dayOffset = 0; dayOffset < 35; dayOffset++) {
        final date = DateTime(2026, 12, 7).add(Duration(days: dayOffset));
        final monday = DateTime(date.year, date.month, date.day)
            .subtract(Duration(days: date.weekday - 1));
        final weekKey =
            '${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';

        SharedPreferences.setMockInitialValues({
          'rpg_raid_keys': 3,
          'rpg_dungeon_keys': 5,
          'rpg_weekly_raid_week': weekKey,
          'rpg_weekly_raid_attempts': RpgProvider.maxWeeklyRaidAttempts,
          'rpg_weekly_dungeon_week': weekKey,
          'rpg_weekly_dungeon_attempts':
              RpgProvider.maxWeeklyDungeonAttempts - 1,
        });

        final rpg = _makeRpg(clock: () => date);
        await rpg.load();
        rpg.updateBountyContext(
          const BountyContextSnapshot(
            pendingHighPriorityTodosCount: 1,
            pendingTodosCount: 3,
            scheduledHabitsTodayCount: 3,
            fertilizerTicketsCount: 2,
          ),
        );

        final bounties = rpg.dailyBounties;
        expect(bounties.any((b) => b.id == 'bounty_raid'), isFalse);
        expect(bounties.any((b) => b.id == 'bounty_battle'), isFalse);
      }
    });
  });

  group('Part 31 — Quest UI Limit Indicators', () {
    testWidgets('QuestShopSheet displays daily remaining count and sold out state', (tester) async {
      final now = DateTime(2026, 12, 8, 12, 0);
      SharedPreferences.setMockInitialValues({
        'rpg_star_shards': 500,
        'rpg_dungeon_keys': 0,
      });
      final rpg = _makeRpg(clock: () => now);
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
          child: const MaterialApp(
            home: Scaffold(body: QuestShopSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('dungeon key'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('daily: 2/2 left'), findsWidgets);

      // Buy 2 dungeon keys to hit daily limit
      await rpg.buyShopItem(ShopItemType.dungeonKey);
      await rpg.buyShopItem(ShopItemType.dungeonKey);
      await tester.pumpAndSettle();

      expect(find.text('daily: 0/2 left'), findsOneWidget);
      expect(find.text('sold out'), findsOneWidget);
    });

    testWidgets('QuestScreen shows weekly remaining limits and cap labels', (tester) async {
      final now = DateTime(2026, 12, 8, 12, 0);
      SharedPreferences.setMockInitialValues({
        'rpg_level': 20,
        'rpg_dungeon_keys': 5,
        'rpg_raid_keys': 2,
        'rpg_weekly_dungeon_week': '2026-12-07',
        'rpg_weekly_dungeon_attempts': RpgProvider.maxWeeklyDungeonAttempts,
        'rpg_weekly_raid_week': '2026-12-07',
        'rpg_weekly_raid_attempts': RpgProvider.maxWeeklyRaidAttempts,
        'rpg_tower_attempts_date': '2026-12-08',
        'rpg_tower_attempts_used': 0,
        'rpg_tower_weekly_attempts_week': '2026-12-07',
        'rpg_tower_weekly_attempts_used': RpgProvider.maxWeeklyTowerAttempts,
      });
      final rpg = _makeRpg(clock: () => now);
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

      await tester.scrollUntilVisible(
        find.text('0/${RpgProvider.maxWeeklyRaidAttempts} tries left'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('0/${RpgProvider.maxWeeklyRaidAttempts} tries left'),
        findsOneWidget,
      );
      expect(find.text('weekly cap'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text(
          'best f.0 · 3/${RpgProvider.maxDailyTowerAttempts} today · 0/${RpgProvider.maxWeeklyTowerAttempts} wk',
        ),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'best f.0 · 3/${RpgProvider.maxDailyTowerAttempts} today · 0/${RpgProvider.maxWeeklyTowerAttempts} wk',
        ),
        findsOneWidget,
      );
      expect(find.text('weekly cap'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('0/${RpgProvider.maxWeeklyDungeonAttempts} runs left · 0/5'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(
        find.text('0/${RpgProvider.maxWeeklyDungeonAttempts} runs left · 0/5'),
        findsOneWidget,
      );
      expect(find.text('limit reached'), findsOneWidget);
    });
  });
}
