import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

class _FakeV20HabitsDb extends Fake implements Database {
  _FakeV20HabitsDb({required this.columns});

  final List<String> columns;
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
    if (sql.contains('ADD COLUMN reminder_time')) {
      columns.add('reminder_time');
    }
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(habits)')) {
      return [
        for (final col in columns) {'name': col},
      ];
    }
    return const [];
  }
}

void main() {
  group('HabitModel reminderTime serialization', () {
    test('round-trips reminderTime through toMap / fromMap and copyWith', () {
      final created = DateTime(2026, 12, 15, 8, 0);
      final habit = HabitModel(
        id: 'h1',
        name: 'drink water',
        icon: '💧',
        color: 0xFF88B4D4,
        scheduledDays: const [1, 3, 5],
        reminderTime: '08:30',
        createdAt: created,
      );

      expect(habit.reminderMinutes, 8 * 60 + 30);

      final restored = HabitModel.fromMap(habit.toMap());
      expect(restored.reminderTime, '08:30');
      expect(restored.reminderMinutes, 510);

      final updated = restored.copyWith(reminderTime: '21:15');
      expect(updated.reminderTime, '21:15');

      final cleared = updated.copyWith(clearReminderTime: true);
      expect(cleared.reminderTime, isNull);
      expect(cleared.reminderMinutes, isNull);
    });
  });

  group('DatabaseHelper.runV21Migration', () {
    test('adds reminder_time to legacy v20 habits table idempotently', () async {
      final db = _FakeV20HabitsDb(
        columns: ['id', 'name', 'scheduled_days', 'is_active', 'created_at'],
      );

      await DatabaseHelper.runV21Migration(db);
      expect(
        db.executedSql,
        contains('ALTER TABLE habits ADD COLUMN reminder_time TEXT'),
      );

      // Second run must be a no-op because the column now exists.
      await DatabaseHelper.runV21Migration(db);
      expect(db.executedSql.length, 1);
    });
  });

  group('NotificationService.computeNextHabitReminderTime', () {
    final baseHabit = HabitModel(
      id: 'h_rem',
      name: 'meditate',
      color: 0xFFB8A9C9,
      scheduledDays: const [1, 2, 3, 4, 5, 6, 7],
      reminderTime: '09:00',
      createdAt: DateTime(2026, 12, 1),
    );

    test('returns null when reminder is off, inactive, or unscheduled', () {
      final now = DateTime(2026, 12, 14, 8, 0); // Monday
      expect(
        NotificationService.computeNextHabitReminderTime(
          baseHabit.copyWith(clearReminderTime: true),
          now,
        ),
        isNull,
      );
      expect(
        NotificationService.computeNextHabitReminderTime(
          baseHabit.copyWith(isActive: false),
          now,
        ),
        isNull,
      );
      expect(
        NotificationService.computeNextHabitReminderTime(
          baseHabit.copyWith(scheduledDays: const []),
          now,
        ),
        isNull,
      );
    });

    test('schedules today or rolls over to tomorrow for daily habits', () {
      // Monday 08:30 -> same day 09:00
      final morning = DateTime(2026, 12, 14, 8, 30);
      expect(
        NotificationService.computeNextHabitReminderTime(baseHabit, morning),
        DateTime(2026, 12, 14, 9, 0),
      );

      // Monday 09:00 exact -> tomorrow 09:00
      final exact = DateTime(2026, 12, 14, 9, 0);
      expect(
        NotificationService.computeNextHabitReminderTime(baseHabit, exact),
        DateTime(2026, 12, 15, 9, 0),
      );

      // Monday 14:15 -> tomorrow 09:00
      final afternoon = DateTime(2026, 12, 14, 14, 15);
      expect(
        NotificationService.computeNextHabitReminderTime(baseHabit, afternoon),
        DateTime(2026, 12, 15, 9, 0),
      );
    });

    test('respects scheduledDays for per-weekday weekly alarms', () {
      final mwfHabit = baseHabit.copyWith(
        scheduledDays: const [1, 3, 5], // Mon, Wed, Fri
        reminderTime: '08:00',
      );

      // Monday 2026-12-14 at 07:30 -> Mon 08:00, Wed 08:00, Fri 08:00
      final monEarly = DateTime(2026, 12, 14, 7, 30);
      expect(
        NotificationService.computeNextHabitReminderTime(
          mwfHabit,
          monEarly,
          forWeekday: DateTime.monday,
        ),
        DateTime(2026, 12, 14, 8, 0),
      );
      expect(
        NotificationService.computeNextHabitReminderTime(
          mwfHabit,
          monEarly,
          forWeekday: DateTime.wednesday,
        ),
        DateTime(2026, 12, 16, 8, 0),
      );
      // Unscheduled weekday returns null
      expect(
        NotificationService.computeNextHabitReminderTime(
          mwfHabit,
          monEarly,
          forWeekday: DateTime.tuesday,
        ),
        isNull,
      );

      // Monday 2026-12-14 at 10:00 -> Monday slot rolls to next Monday Dec 21,
      // while overall next reminder is Wednesday Dec 16.
      final monLate = DateTime(2026, 12, 14, 10, 0);
      expect(
        NotificationService.computeNextHabitReminderTime(
          mwfHabit,
          monLate,
          forWeekday: DateTime.monday,
        ),
        DateTime(2026, 12, 21, 8, 0),
      );
      expect(
        NotificationService.computeNextHabitReminderTime(mwfHabit, monLate),
        DateTime(2026, 12, 16, 8, 0),
      );
    });
  });
}
