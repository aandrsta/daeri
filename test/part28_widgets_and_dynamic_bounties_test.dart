import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/rpg_provider.dart';
import 'package:daeri/core/utils/home_widget_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 28 — Context-Aware Dynamic Daily Bounties', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test(
      'never assigns bounty_high_todo across 45 days when pendingHighPriorityTodosCount == 0',
      () async {
        for (var dayOffset = 0; dayOffset < 45; dayOffset++) {
          SharedPreferences.setMockInitialValues({});
          final date = DateTime(2026, 1, 1).add(Duration(days: dayOffset));
          final rpg = RpgProvider(clock: () => date);
          rpg.updateBountyContext(
            const BountyContextSnapshot(
              pendingHighPriorityTodosCount: 0,
              pendingTodosCount: 2,
              scheduledHabitsTodayCount: 2,
              fertilizerTicketsCount: 0,
            ),
          );

          final bounties = rpg.dailyBounties;
          expect(bounties.length, 3);
          expect(
            bounties.any((b) => b.id == 'bounty_high_todo'),
            isFalse,
            reason: 'bounty_high_todo should not appear on $date',
          );
          expect(
            bounties.any((b) => b.id == 'bounty_garden_item'),
            isFalse,
            reason: 'bounty_garden_item should not appear when tickets == 0',
          );

          // No duplicate BountyType across the 3 daily slots
          final types = bounties.map((b) => b.type).toSet();
          expect(types.length, 3);
        }
      },
    );

    test(
      'scales bounty_todos target dynamically when pendingTodosCount is 1 or 2',
      () {
        var foundScaled = false;
        for (var dayOffset = 0; dayOffset < 60; dayOffset++) {
          SharedPreferences.setMockInitialValues({});
          final date = DateTime(2026, 3, 1).add(Duration(days: dayOffset));
          final rpg = RpgProvider(clock: () => date);
          rpg.updateBountyContext(
            const BountyContextSnapshot(
              pendingHighPriorityTodosCount: 0,
              pendingTodosCount: 1,
              scheduledHabitsTodayCount: 0,
              fertilizerTicketsCount: 0,
            ),
          );

          for (final b in rpg.dailyBounties) {
            if (b.id == 'bounty_todos') {
              expect(b.target, 1);
              expect(b.title, 'complete 1 to-do');
              foundScaled = true;
            }
          }
        }
        expect(foundScaled, isTrue);
      },
    );

    test(
      'keeps completed/in-progress high-priority bounty claimable after last high-priority task finishes, and auto-swaps unstarted one if deleted',
      () async {
        // Find a date where bounty_high_todo is selected when high-priority tasks exist
        DateTime? targetDate;
        for (var d = 0; d < 60; d++) {
          SharedPreferences.setMockInitialValues({});
          final candidate = DateTime(2026, 5, 1).add(Duration(days: d));
          final probe = RpgProvider(clock: () => candidate);
          probe.updateBountyContext(
            const BountyContextSnapshot(
              pendingHighPriorityTodosCount: 1,
              pendingTodosCount: 1,
              scheduledHabitsTodayCount: 1,
              fertilizerTicketsCount: 1,
            ),
          );
          if (probe.dailyBounties.any((b) => b.id == 'bounty_high_todo')) {
            targetDate = candidate;
            break;
          }
        }
        expect(targetDate, isNotNull);

        // Case A: User completes their only high-priority task -> progress becomes 1,
        // pendingHighPriorityTodosCount drops to 0 -> bounty MUST stay claimable!
        SharedPreferences.setMockInitialValues({});
        final rpgKeep = RpgProvider(clock: () => targetDate!);
        rpgKeep.updateBountyContext(
          const BountyContextSnapshot(
            pendingHighPriorityTodosCount: 1,
            pendingTodosCount: 1,
            scheduledHabitsTodayCount: 1,
            fertilizerTicketsCount: 1,
          ),
        );
        await rpgKeep.incrementBountyProgress(BountyType.clearHighPriorityTodo);
        rpgKeep.updateBountyContext(
          const BountyContextSnapshot(
            pendingHighPriorityTodosCount: 0,
            pendingTodosCount: 0,
            scheduledHabitsTodayCount: 1,
            fertilizerTicketsCount: 1,
          ),
        );
        final kept = rpgKeep.dailyBounties
            .where((b) => b.id == 'bounty_high_todo')
            .toList();
        expect(kept.length, 1);
        expect(kept.first.canClaim, isTrue);
        final claimRes = await rpgKeep.claimBounty('bounty_high_todo');
        expect(claimRes.claimed, isTrue);

        // Case B: User deletes their only high-priority task while progress == 0
        // -> bounty MUST auto-swap to another eligible hard bounty!
        SharedPreferences.setMockInitialValues({});
        final rpgSwap = RpgProvider(clock: () => targetDate!);
        rpgSwap.updateBountyContext(
          const BountyContextSnapshot(
            pendingHighPriorityTodosCount: 1,
            pendingTodosCount: 1,
            scheduledHabitsTodayCount: 1,
            fertilizerTicketsCount: 1,
          ),
        );
        expect(
          rpgSwap.dailyBounties.any((b) => b.id == 'bounty_high_todo'),
          isTrue,
        );
        rpgSwap.updateBountyContext(
          const BountyContextSnapshot(
            pendingHighPriorityTodosCount: 0,
            pendingTodosCount: 0,
            scheduledHabitsTodayCount: 1,
            fertilizerTicketsCount: 1,
          ),
        );
        expect(
          rpgSwap.dailyBounties.any((b) => b.id == 'bounty_high_todo'),
          isFalse,
        );
        expect(rpgSwap.dailyBounties.length, 3);
      },
    );

    test('rerollDailyBounties works once per day and preserves started slots', () async {
      final rpg = RpgProvider(clock: () => DateTime(2026, 7, 10));
      rpg.updateBountyContext(
        const BountyContextSnapshot(
          pendingHighPriorityTodosCount: 0,
          pendingTodosCount: 3,
          scheduledHabitsTodayCount: 3,
          fertilizerTicketsCount: 1,
        ),
      );
      expect(rpg.canRerollDailyBounties, isTrue);

      // Start the first bounty so reroll must keep it
      final firstBounty = rpg.dailyBounties.first;
      await rpg.incrementBountyProgress(firstBounty.type);

      final ok = await rpg.rerollDailyBounties();
      expect(ok, isTrue);
      expect(rpg.canRerollDailyBounties, isFalse);

      // Started slot preserved, and still 3 unique bounty types
      final after = rpg.dailyBounties;
      expect(after.first.id, firstBounty.id);
      expect(after.first.progress, greaterThan(0));
      expect(after.map((b) => b.type).toSet().length, 3);

      // Second reroll on same day rejected
      final second = await rpg.rerollDailyBounties();
      expect(second, isFalse);
    });
  });

  group('Part 28 — Unified Multi-Widget HomeWidgetSync Payloads', () {
    test('includes app themeMode and builds today media payload prioritizing watching', () {
      final now = DateTime(2026, 12, 16, 20, 0);
      final media = [
        MediaEntry(
          id: 'm1',
          title: 'Frieren',
          type: 'anime',
          status: 'watching',
          progress: 12,
          total: 28,
          createdAt: now.subtract(const Duration(days: 5)),
          updatedAt: now.subtract(const Duration(hours: 1)),
        ),
        MediaEntry(
          id: 'm2',
          title: 'Witch Hat Atelier',
          type: 'manga',
          status: 'watching',
          progress: 40,
          total: 80,
          createdAt: now.subtract(const Duration(days: 10)),
          updatedAt: now,
        ),
        MediaEntry(
          id: 'm3',
          title: 'Spirited Away',
          type: 'anime',
          status: 'completed',
          progress: 1,
          total: 1,
          createdAt: now.subtract(const Duration(days: 20)),
          updatedAt: now.add(const Duration(minutes: 5)),
        ),
      ];

      final payload = HomeWidgetSync.buildMediaPayload(
        items: media,
        localCoverPaths: const {'m2': '/tmp/cover_m2.jpg'},
        anchorDate: now,
      );

      expect(payload['isFallback'], isFalse);
      final items = payload['items'] as List<dynamic>;
      expect(items.length, 2);
      expect(items[0]['id'], 'm2');
      expect(items[0]['title'], 'witch hat atelier');
      expect(items[0]['unit'], 'ch');
      expect(items[0]['status'], 'reading');
      expect(items[0]['coverPath'], '/tmp/cover_m2.jpg');
      expect(items[1]['id'], 'm1');
      expect(items[1]['unit'], 'ep');
      expect(items[1]['status'], 'watching');
    });

    test('builds habits, memories (skipping locked capsules), companion, and unified themeMode', () {
      final wednesday = DateTime(2026, 12, 16, 10, 0); // Wednesday (weekday=3)
      final habits = [
        HabitModel(
          id: 'h1',
          name: 'Drink Water',
          icon: '💧',
          color: 0xFFC2DCF0,
          scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
          targetCount: 4,
          createdAt: wednesday,
        ),
        HabitModel(
          id: 'h2',
          name: 'Sunday Stretch',
          icon: '🧘',
          color: 0xFFB5C9B7,
          scheduledDays: const [7],
          createdAt: wednesday,
        ),
      ];

      final entries = [
        EntryModel(
          id: 'e_locked',
          body: 'Secret future note',
          imagePaths: const ['/photos/locked.jpg'],
          unlockAt: wednesday.add(const Duration(days: 30)),
          createdAt: wednesday,
          updatedAt: wednesday,
        ),
        EntryModel(
          id: 'e_open',
          body: 'Matcha afternoon daeri://daets/abc',
          imagePaths: const ['/photos/matcha.jpg'],
          locationName: 'Bandung',
          createdAt: wednesday.subtract(const Duration(days: 2)),
          updatedAt: wednesday.subtract(const Duration(days: 2)),
        ),
      ];

      final unified = HomeWidgetSync.buildAllWidgetsPayload(
        themeMode: 'dark',
        events: const [],
        todos: const [],
        mediaItems: const [],
        habits: habits,
        habitTodayStatus: const {'h1': false},
        habitTodayProgress: const {'h1': 2},
        habitStreakFor: (_) => 5,
        entries: entries,
        rollcalls: const [],
        plantSpeciesName: 'Sakura',
        plantStageLabel: 'blooming',
        plantStageEmoji: '🌷',
        plantWateredToday: false,
        plantIsWilted: false,
        plantWaterPoints: 21,
        plantHarvestThreshold: 30,
        plantStreak: 6,
        heroLevel: 9,
        dungeonKeys: 4,
        raidKeys: 1,
        dailyBounties: const [
          DailyBounty(
            id: 'bounty_journal',
            title: 'write 1 daets entry',
            type: BountyType.journalEntry,
            target: 1,
            progress: 1,
            rewardExp: 22,
            rewardShards: 16,
            claimed: false,
          ),
        ],
        anchorDate: wednesday,
        verifyMemoryFilesExist: false,
      );

      expect(unified['themeMode'], 'dark');
      final habitsPayload = unified['habits'] as Map<String, dynamic>;
      expect(habitsPayload['totalCount'], 1);
      expect((habitsPayload['items'] as List).first['name'], 'drink water');
      expect((habitsPayload['items'] as List).first['streak'], 5);

      final memoriesPayload = unified['memories'] as Map<String, dynamic>;
      final memItems = memoriesPayload['items'] as List<dynamic>;
      expect(memItems.length, 1);
      expect(memItems.first['id'], 'e_open');
      expect(memItems.first['caption'], 'matcha afternoon');
      expect(memItems.first['location'], 'bandung');

      final compPayload = unified['companion'] as Map<String, dynamic>;
      expect((compPayload['plant'] as Map)['speciesName'], 'sakura');
      expect((compPayload['quest'] as Map)['heroLevel'], 9);
      expect((compPayload['quest'] as Map)['completedBounties'], 1);
    });
  });
}
