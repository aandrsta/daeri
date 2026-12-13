import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:daeri/features/home/daet_albums_screen.dart';
import 'package:daeri/features/home/day_recap_sheet.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/home/rollcall_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _FakeV19Db extends Fake implements Database {
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 26 — DB v19 Migration & RollcallModel', () {
    test('runV19Migration creates rollcalls table with required columns', () async {
      final fakeDb = _FakeV19Db();
      await DatabaseHelper.runV19Migration(fakeDb);

      expect(fakeDb.executedSql, hasLength(1));
      final ddl = fakeDb.executedSql.first;
      expect(ddl, contains('CREATE TABLE IF NOT EXISTS rollcalls'));
      for (final col in [
        'date_key',
        'photo_path',
        'selfie_path',
        'prompt',
        'caption',
        'mood_id',
        'location_name',
        'scheduled_at',
        'captured_at',
        'linked_entry_id',
        'created_at',
      ]) {
        expect(ddl, contains(col));
      }
    });

    test('RollcallModel serializes cleanly and computes timeliness labels', () {
      final scheduled = DateTime(2026, 12, 13, 14, 0);

      final onTime = RollcallModel(
        id: 'rc_1',
        dateKey: '2026-12-13',
        photoPath: '/tmp/main.jpg',
        selfiePath: '/tmp/selfie.jpg',
        prompt: 'pov right now',
        caption: 'iced matcha break',
        moodId: 'cozy',
        scheduledAt: scheduled,
        capturedAt: scheduled.add(const Duration(minutes: 8)),
        createdAt: scheduled,
      );
      expect(onTime.hasSelfie, isTrue);
      expect(onTime.isOnTime, isTrue);
      expect(onTime.timelinessLabel, 'on time');

      final roundTrip = RollcallModel.fromMap(onTime.toMap());
      expect(roundTrip.id, onTime.id);
      expect(roundTrip.dateKey, '2026-12-13');
      expect(roundTrip.selfiePath, '/tmp/selfie.jpg');
      expect(roundTrip.caption, 'iced matcha break');

      final lateMin = onTime.copyWith(
        capturedAt: scheduled.add(const Duration(minutes: 25)),
      );
      expect(lateMin.isOnTime, isFalse);
      expect(lateMin.timelinessLabel, '25m late');

      final lateHours = onTime.copyWith(
        capturedAt: scheduled.add(const Duration(hours: 2, minutes: 10)),
      );
      expect(lateHours.timelinessLabel, '2h late');

      final early = onTime.copyWith(
        capturedAt: scheduled.subtract(const Duration(minutes: 30)),
      );
      expect(early.isOnTime, isTrue);
      expect(early.timelinessLabel, 'early snap');

      final spontaneous = RollcallModel(
        id: 'rc_2',
        dateKey: '2026-12-12',
        photoPath: '/tmp/a.jpg',
        prompt: 'your current view',
        capturedAt: scheduled,
        createdAt: scheduled,
      );
      expect(spontaneous.timelinessLabel, 'spontaneous');
    });
  });

  group('Part 26 — RollcallProvider Streak, Prompts & CRUD', () {
    test('computes currentStreak, longestStreak, retake, and month filter', () async {
      final fakeNow = DateTime(2026, 12, 13, 15, 0);
      final provider = RollcallProvider(
        inMemoryOnly: true,
        nowBuilder: () => fakeNow,
      );

      // Save 3 consecutive days ending yesterday -> streak should stay alive at 3
      for (final day in [10, 11, 12]) {
        await provider.saveRollcall(
          photoPath: '/tmp/p_$day.jpg',
          prompt: 'pov right now',
          date: DateTime(2026, 12, day, 14, 0),
        );
      }
      expect(provider.hasCompletedToday, isFalse);
      expect(provider.currentStreak, 3);
      expect(provider.longestStreak, 3);

      // Save today's rollcall -> streak increments to 4 and wasFirst == true
      final (todaySaved, wasFirst) = await provider.saveRollcall(
        photoPath: '/tmp/p_13.jpg',
        prompt: 'your current view',
        caption: 'first snap',
      );
      expect(wasFirst, isTrue);
      expect(provider.hasCompletedToday, isTrue);
      expect(provider.currentStreak, 4);
      expect(provider.longestStreak, 4);

      // Retake on same date replaces existing without duplicating dateKey
      final (retakeSaved, wasFirstRetake) = await provider.saveRollcall(
        photoPath: '/tmp/p_13_v2.jpg',
        prompt: 'your current view',
        caption: 'better lighting',
      );
      expect(wasFirstRetake, isFalse);
      expect(retakeSaved.id, todaySaved.id);
      expect(provider.rollcallsForMonth(2026, 12), hasLength(4));

      // Delete today -> back to 3
      await provider.deleteRollcall(retakeSaved.id);
      expect(provider.hasCompletedToday, isFalse);
      expect(provider.currentStreak, 3);
    });

    test('promptForDate is deterministic and shuffles cleanly with offset', () {
      final d = DateTime(2026, 12, 13);
      final p0 = RollcallProvider.promptForDate(d);
      final p0Again = RollcallProvider.promptForDate(d);
      final p1 = RollcallProvider.promptForDate(d, offset: 1);
      expect(p0, p0Again);
      expect(p0, isNot(p1));
    });
  });

  group('Part 26 — NotificationService Rollcall Schedule', () {
    test('random window stays within bounds & fixed mode matches exact time', () {
      final day = DateTime(2026, 12, 13);
      const randomCfg = RollcallReminderConfig(
        enabled: true,
        randomWindow: true,
        windowStartHour: 10,
        windowEndHour: 20,
      );
      final t1 = NotificationService.computeRollcallTimeForDate(day, randomCfg);
      final t2 = NotificationService.computeRollcallTimeForDate(day, randomCfg);
      expect(t1, t2);
      expect(t1.hour, greaterThanOrEqualTo(10));
      expect(t1.hour, lessThan(20));

      const fixedCfg = RollcallReminderConfig(
        enabled: true,
        randomWindow: false,
        fixedHour: 18,
        fixedMinute: 45,
      );
      final fixedTime = NotificationService.computeRollcallTimeForDate(
        day,
        fixedCfg,
      );
      expect(fixedTime.hour, 18);
      expect(fixedTime.minute, 45);
    });
  });

  group('Part 26 — Rollcall UI & Ecosystem Integrations', () {
    testWidgets('RollcallScreen displays prompt card, shuffles prompt, and switches views', (
      tester,
    ) async {
      final rollcall = RollcallProvider(inMemoryOnly: true);
      final journal = JournalProvider(inMemoryOnly: true);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rollcall),
            ChangeNotifierProvider.value(value: journal),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const RollcallScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('rollcall'), findsOneWidget);
      expect(find.text('snap rollcall'), findsOneWidget);

      final initialPrompt = RollcallProvider.promptForDate(DateTime.now());
      expect(find.text(initialPrompt), findsOneWidget);

      await tester.tap(find.text('shuffle'));
      await tester.pumpAndSettle();
      final nextPrompt = RollcallProvider.promptForDate(
        DateTime.now(),
        offset: 1,
      );
      expect(find.text(nextPrompt), findsOneWidget);

      // Switch to feed tab (scroll down on compact test viewport if needed)
      await tester.scrollUntilVisible(
        find.text('feed'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('feed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('feed'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('no rollcalls yet'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('no rollcalls yet'), findsOneWidget);
    });

    testWidgets('HomeScreen shows dismissible rollcall banner, Albums has hub pill, DayRecap renders rollcall', (
      tester,
    ) async {
      final fakeNow = DateTime(2026, 12, 13, 15, 0);
      final rollcall = RollcallProvider(
        inMemoryOnly: true,
        nowBuilder: () => fakeNow,
      );
      final journal = JournalProvider(inMemoryOnly: true);
      final settings = SettingsProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rollcall),
            ChangeNotifierProvider.value(value: journal),
            ChangeNotifierProvider.value(value: settings),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("today's rollcall"), findsOneWidget);
      expect(find.text('snap'), findsOneWidget);

      // Dismiss banner for today
      await rollcall.dismissBannerForToday();
      await tester.pumpAndSettle();
      expect(find.text("today's rollcall"), findsNothing);

      // Memories Hub in DaetAlbumsScreen includes rollcall pill
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rollcall),
            ChangeNotifierProvider.value(value: journal),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const DaetAlbumsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('rollcall'), findsOneWidget);
      expect(find.text('mixtape'), findsOneWidget);
      expect(find.text('places'), findsOneWidget);

      // DayRecapSheet shows rollcall section when date has a rollcall
      await rollcall.saveRollcall(
        photoPath: '/tmp/nonexistent_test.jpg',
        prompt: 'pov right now',
        caption: 'afternoon sunlight',
        date: fakeNow,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: rollcall),
            ChangeNotifierProvider.value(value: journal),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: DayRecapSheet(date: fakeNow)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('rollcall'), findsOneWidget);
      expect(find.text('afternoon sunlight'), findsOneWidget);
    });
  });
}
