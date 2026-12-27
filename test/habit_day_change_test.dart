import 'dart:io';

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/providers/habit_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late DateTime now;
  late HabitProvider habits;
  late String check, counter, rest;

  setUpAll(() async {
    initTestDatabase();
    temp = await Directory.systemTemp.createTemp('daeri_habit_day_');
    await databaseFactory.setDatabasesPath(temp.path);
  });

  tearDownAll(() async {
    await DatabaseHelper().close();
    await temp.delete(recursive: true);
  });

  setUp(() async {
    now = DateTime(2026, 12, 31, 23, 59, 59);
    final db = await DatabaseHelper().database;
    await db.delete('habits');
    habits = HabitProvider(now: () => now);
    await habits.loadHabits();
    await habits.addHabit(name: 'read', color: 1);
    await habits.addHabit(name: 'water', color: 2, targetCount: 3);
    await habits.addHabit(name: 'run', color: 3);
    check = habits.habits[0].id;
    counter = habits.habits[1].id;
    rest = habits.habits[2].id;
    await habits.toggleHabit(check);
    await habits.incrementHabit(counter, delta: 2);
    await habits.toggleFreezeToday(rest);
  });

  tearDown(() => habits.dispose());

  test('midnight refreshes daily state once and preserves history', () async {
    var updates = 0;
    habits.addListener(() => updates++);
    await habits.refreshDay();
    expect(updates, 0);
    expect(habits.completedToday, 1);
    expect(habits.progressToday(counter), 2);
    expect(habits.isFrozenToday(rest), isTrue);

    now = DateTime(2027, 1, 1);
    await Future.wait([habits.refreshDay(), habits.refreshDay()]);
    expect(updates, 1);
    expect(habits.completedToday, 0);
    expect(habits.progressToday(counter), 0);
    expect(habits.isFrozenToday(rest), isFalse);
    expect(habits.completedDatesFor(check), ['2026-12-31']);
    expect(habits.frozenDatesFor(rest), {'2026-12-31'});
    expect(habits.currentStreak(check), 1);
  });

  test('first check after midnight completes the new day', () async {
    now = DateTime(2027, 1, 1);
    expect(await habits.toggleHabit(check), isTrue);
    await habits.loadHabits();
    expect(habits.todayStatus[check], isTrue);
    expect(habits.currentStreak(check), 2);
  });

  test('first counter tap starts from today and restores saved days', () async {
    now = DateTime(2027, 1, 3, 8);
    expect(await habits.incrementHabit(counter), isFalse);
    expect(habits.progressToday(counter), 1);
    now = DateTime(2026, 12, 31);
    await habits.refreshDay();
    expect(habits.progressToday(counter), 2);
    now = DateTime(2027, 1, 3, 9);
    await habits.refreshDay();
    expect(habits.progressToday(counter), 1);
  });

  test('first rest action after midnight freezes the new day', () async {
    now = DateTime(2027, 1, 1);
    await habits.toggleFreezeToday(rest);
    await habits.loadHabits();
    expect(habits.isFrozenToday(rest), isTrue);
    expect(habits.frozenDatesFor(rest), {'2026-12-31', '2027-01-01'});
  });
}
