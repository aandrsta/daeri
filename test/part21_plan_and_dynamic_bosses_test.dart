import 'dart:math' as math;

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/app_colors.dart';
import 'package:daeri/core/utils/home_widget_sync.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _FixedRandom implements math.Random {
  _FixedRandom({this.ints = const [42], this.doubles = const [0.5]});

  final List<int> ints;
  final List<double> doubles;
  int _i = 0;
  int _d = 0;

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() {
    final val = doubles[_d % doubles.length];
    _d++;
    return val;
  }

  @override
  int nextInt(int max) {
    final val = ints[_i % ints.length];
    _i++;
    return max <= 0 ? 0 : val % max;
  }
}

class _FakeV17Db extends Fake implements Database {
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(todos)')) {
      return [
        {'name': 'id'},
        {'name': 'title'},
        {'name': 'due_date'},
      ];
    }
    return const [];
  }
}

RpgProvider _makeRpg({
  required List<RpgGear> store,
  math.Random? random,
  DateTime Function()? clock,
}) {
  return RpgProvider(
    random: random ?? _FixedRandom(ints: [12345, 98765], doubles: [0.5]),
    clock: clock ?? () => DateTime(2026, 12, 9, 12, 0),
    loadGear: () async => List<RpgGear>.from(store),
    insertGear: (g) async => store.add(g),
    updateGear: (g) async {
      final i = store.indexWhere((x) => x.id == g.id);
      if (i >= 0) store[i] = g;
    },
    deleteGear: (id) async => store.removeWhere((x) => x.id == id),
    hasClaim: (_) async => false,
    insertClaim: (_) async {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 21 — Plan Calendar (DB v17, Events, Provider)', () {
    test('runV17Migration adds todos time/reminder columns and creates plan_events', () async {
      final fakeDb = _FakeV17Db();
      await DatabaseHelper.runV17Migration(fakeDb);
      expect(
        fakeDb.executedSql.any((s) => s.contains('ADD COLUMN due_time TEXT')),
        isTrue,
      );
      expect(
        fakeDb.executedSql.any(
          (s) => s.contains('ADD COLUMN reminder_minutes_before INTEGER'),
        ),
        isTrue,
      );
      expect(
        fakeDb.executedSql.any(
          (s) => s.contains('CREATE TABLE IF NOT EXISTS plan_events'),
        ),
        isTrue,
      );
    });

    test(
      'PlanEventModel supports single-day, multi-day, and recurring schedules',
      () {
        final multiDay = PlanEventModel(
          id: 'e1',
          title: 'kyoto trip',
          startDate: '2026-12-10',
          endDate: '2026-12-12',
          isAllDay: true,
          color: AppColors.dustyRose.toARGB32(),
          createdAt: DateTime(2026, 12, 1),
        );
        expect(multiDay.occursOn(DateTime(2026, 12, 9)), isFalse);
        expect(multiDay.occursOn(DateTime(2026, 12, 10)), isTrue);
        expect(multiDay.occursOn(DateTime(2026, 12, 11)), isTrue);
        expect(multiDay.occursOn(DateTime(2026, 12, 12)), isTrue);
        expect(multiDay.occursOn(DateTime(2026, 12, 13)), isFalse);

        final weekly = PlanEventModel(
          id: 'e2',
          title: 'pilates class',
          startDate: '2026-12-09',
          startTime: '18:00',
          endTime: '19:00',
          isAllDay: false,
          color: AppColors.lavender.toARGB32(),
          recurrence: 'weekly',
          reminderMinutesBefore: 30,
          createdAt: DateTime(2026, 12, 1),
        );
        expect(weekly.occursOn(DateTime(2026, 12, 9)), isTrue);
        expect(weekly.occursOn(DateTime(2026, 12, 16)), isTrue);
        expect(weekly.occursOn(DateTime(2026, 12, 17)), isFalse);
        expect(weekly.startMinutes, 18 * 60);
        expect(weekly.endMinutes, 19 * 60);

        final nextOcc = weekly.nextOccurrenceAfter(
          DateTime(2026, 12, 9, 17, 45),
        );
        expect(nextOcc, DateTime(2026, 12, 16, 18, 0));
      },
    );

    test(
      'PlanEventProvider filters and sorts events by all-day then start time',
      () async {
        final prov = PlanEventProvider(inMemoryOnly: true);
        await prov.addEvent(
          title: 'dinner with friends',
          startDate: '2026-12-09',
          startTime: '19:00',
          endTime: '21:00',
          isAllDay: false,
        );
        await prov.addEvent(
          title: 'anniversary',
          startDate: '2026-12-09',
          isAllDay: true,
        );
        await prov.addEvent(
          title: 'coffee catch-up',
          startDate: '2026-12-09',
          startTime: '10:30',
          endTime: '11:30',
          isAllDay: false,
        );

        final list = prov.eventsForDate(DateTime(2026, 12, 9));
        expect(list.map((e) => e.title).toList(), [
          'anniversary',
          'coffee catch-up',
          'dinner with friends',
        ]);
      },
    );
  });

  group('Part 21 — Dynamic Weekly Dungeon & Raid Boss Power', () {
    test('weekly dungeon & raid bosses scale dynamically to hero power snapshot with varied tiers', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_level': 40,
        'rpg_dungeon_keys': 10,
        'rpg_raid_keys': 5,
      });
      final rpg = _makeRpg(
        random: _FixedRandom(ints: [777777, 888888], doubles: [0.5]),
        clock: () => DateTime(2026, 12, 9, 12, 0),
        store: [],
      );
      await rpg.load();

      final heroPwr = rpg.totalPower;
      expect(heroPwr, greaterThan(900));
      expect(rpg.weeklyPowerSnapshot, heroPwr);

      final bosses = rpg.weeklyDungeonBosses;
      expect(bosses.length, 5);
      // Stages scale progressively from Stage 1 (below hero power) up to Stage 5 (above hero power)
      for (var i = 1; i < bosses.length; i++) {
        expect(
          bosses[i].recommendedPower,
          greaterThan(bosses[i - 1].recommendedPower),
        );
      }
      expect(bosses.first.recommendedPower, lessThan(heroPwr));
      expect(bosses.last.recommendedPower, greaterThan(heroPwr));

      // Raid boss also scales to hero power snapshot (well above static 580)
      final raid = rpg.weeklyRaidBoss;
      expect(raid.threatTier, isNotNull);
      expect(raid.recommendedPower, greaterThan(900));
      expect(rpg.weeklyBossHp, raid.maxHp);
    });

    test(
      'weekly dungeon stages clear progressively and reroll on Monday',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_level': 25,
          'rpg_dungeon_keys': 10,
        });
        var now = DateTime(2026, 12, 9, 12, 0); // Wednesday
        final rpg = _makeRpg(
          random: _FixedRandom(ints: [55555, 99999], doubles: [0.5]),
          clock: () => now,
          store: [],
        );
        await rpg.load();

        final stage1Boss = rpg.weeklyDungeonBosses.first;
        final firstWeekSeedSnapshot = rpg.weeklyDungeonBosses
            .map((b) => b.recommendedPower)
            .toList();

        final res = await rpg.fightBoss(stage1Boss);
        expect(res, isNotNull);
        expect(res!.victory, isTrue);
        expect(rpg.isWeeklyStageCleared(stage1Boss.stage), isTrue);
        expect(rpg.weeklyDungeonStage, 1);

        // Next Monday resets clears and rolls a fresh weekly seed
        now = DateTime(2026, 12, 14, 9, 0);
        expect(rpg.weeklyDungeonStage, 0);
        expect(rpg.isWeeklyStageCleared(stage1Boss.stage), isFalse);
        final nextWeekPowers = rpg.weeklyDungeonBosses
            .map((b) => b.recommendedPower)
            .toList();
        expect(nextWeekPowers, isNot(equals(firstWeekSeedSnapshot)));
      },
    );
  });

  group('Plan Event Notifications & Android Home Widget Schedule', () {
    test('falls back to on-time trigger when reminder offset just passed', () {
      final now = DateTime(2026, 12, 15, 18, 45);
      final event = PlanEventModel(
        id: 'ev1',
        title: 'Dinner',
        startDate: '2026-12-15',
        startTime: '19:00',
        endTime: '20:00',
        isAllDay: false,
        color: AppColors.dustyRose.toARGB32(),
        reminderMinutesBefore: 30, // 18:30 already passed, 19:00 still ahead
        createdAt: now,
      );

      final trigger = NotificationService.computeEventReminderTrigger(event, now);
      expect(trigger, DateTime(2026, 12, 15, 19, 0));

      final futureEvent = event.copyWith(startTime: '20:00');
      expect(
        NotificationService.computeEventReminderTrigger(futureEvent, now),
        DateTime(2026, 12, 15, 19, 30),
      );
    });

    test('HomeWidgetSync builds GCal-ordered daily timetable payload', () {
      final anchor = DateTime(2026, 12, 15, 10, 0);
      final events = [
        PlanEventModel(
          id: 'e_timed',
          title: 'Team Sync',
          location: 'Zoom',
          startDate: '2026-12-15',
          startTime: '14:00',
          endTime: '15:00',
          isAllDay: false,
          color: AppColors.sky.toARGB32(),
          createdAt: anchor,
        ),
        PlanEventModel(
          id: 'e_allday',
          title: 'Anniversary',
          startDate: '2026-12-15',
          isAllDay: true,
          color: AppColors.dustyRose.toARGB32(),
          createdAt: anchor,
        ),
      ];
      final todos = [
        TodoModel(
          id: 't_timed',
          title: 'Submit Report',
          dueDate: '2026-12-15',
          dueTime: '11:30',
          priority: 1,
          createdAt: anchor,
        ),
        TodoModel(
          id: 't_untimed_done',
          title: 'Buy Milk',
          dueDate: '2026-12-15',
          isDone: true,
          createdAt: anchor,
        ),
        TodoModel(
          id: 't_untimed_pending',
          title: 'Call Mom',
          dueDate: '2026-12-15',
          createdAt: anchor,
        ),
      ];

      final payload = HomeWidgetSync.buildSchedulePayload(
        events: events,
        todos: todos,
        anchorDate: anchor,
      );
      final days = payload['days'] as Map<String, dynamic>;
      final todayItems = days['2026-12-15'] as List<dynamic>;

      expect(todayItems.length, 5);
      // 1. All-day event
      expect(todayItems[0]['title'], 'anniversary');
      expect(todayItems[0]['time'], 'all day');
      // 2. Timed task (11:30) before timed event (14:00)
      expect(todayItems[1]['title'], 'submit report');
      expect(todayItems[1]['time'], '11:30');
      expect(todayItems[1]['kind'], 'task');
      // 3. Timed event (14:00–15:00)
      expect(todayItems[2]['title'], 'team sync');
      expect(todayItems[2]['time'], '14:00–15:00');
      expect(todayItems[2]['subtitle'], 'zoom');
      // 4. Untimed pending task before untimed done task
      expect(todayItems[3]['title'], 'call mom');
      expect(todayItems[4]['title'], 'buy milk');
      expect(todayItems[4]['isDone'], isTrue);
    });
  });
}
