import 'dart:convert';
import 'dart:io';

import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:daeri/core/utils/time_formatter.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/features/health/health_screen.dart';
import 'package:daeri/features/home/daet_albums_screen.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/home/rollcall_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UpdateChecker.disableAutoCheckForTest = true;
  });

  group('Part 27 — Scrapbook Editable Cover Page', () {
    test(
      'JournalProvider.updateAlbum normalizes title/subtitle and supports clearing cover & description',
      () async {
        final journal = JournalProvider(inMemoryOnly: true);
        final created = await journal.createAlbum(
          title: 'Jogja Trip',
          description: 'Coffee & Museums',
          coverImagePath: '/tmp/cover_a.jpg',
          color: AppColors.pastelSwatches.first.toARGB32(),
          paperTheme: ScrapbookPaperTheme.cream.storageKey,
        );
        expect(created, isNotNull);
        expect(created!.title, 'jogja trip');
        expect(created.description, 'coffee & museums');
        expect(created.coverImagePath, '/tmp/cover_a.jpg');

        await journal.updateAlbum(
          created.copyWith(
            title: '  Jogja 2026  ',
            clearDescription: true,
            clearCoverImage: true,
            color: AppColors.pastelSwatches[2].toARGB32(),
            paperTheme: ScrapbookPaperTheme.lavenderDot.storageKey,
          ),
        );

        final updated = journal.albums.first;
        expect(updated.title, 'jogja 2026');
        expect(updated.description, isNull);
        expect(updated.coverImagePath, isNull);
        expect(updated.color, AppColors.pastelSwatches[2].toARGB32());
        expect(updated.theme, ScrapbookPaperTheme.lavenderDot);
      },
    );

    testWidgets(
      'DaetAlbumDetailScreen opens edit scrapbook cover sheet and saves updated cover',
      (tester) async {
        final album = DaetAlbum(
          id: 'alb_1',
          title: 'autumn memories',
          description: 'october snapshots',
          color: AppColors.pastelSwatches.first.toARGB32(),
          paperTheme: ScrapbookPaperTheme.cream.storageKey,
          createdAt: DateTime(2026, 10, 1),
        );
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialAlbums: [album],
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<JournalProvider>.value(
            value: journal,
            child: MaterialApp(
              theme: AppTheme.light,
              home: DaetAlbumDetailScreen(albumId: album.id),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('autumn memories'), findsWidgets);
        expect(find.text('0 memories'), findsOneWidget);
        expect(find.textContaining('cream paper'), findsNothing);
        expect(find.text('edit cover'), findsOneWidget);

        await tester.tap(find.text('edit cover'));
        await tester.pumpAndSettle();

        expect(find.text('edit scrapbook cover'), findsOneWidget);
        expect(find.text('save cover'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'winter journal');
        await tester.enterText(fields.at(1), 'cozy december nights');
        await tester.pumpAndSettle();

        // Pick a different paper style
        await tester.tap(find.text('blush grid'));
        await tester.pumpAndSettle();
        expect(find.text('cover preview · blush grid'), findsOneWidget);

        // Save changes
        await tester.ensureVisible(find.text('save cover'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('save cover'));
        await tester.pumpAndSettle();

        final saved = journal.albums.first;
        expect(saved.title, 'winter journal');
        expect(saved.description, 'cozy december nights');
        expect(saved.theme, ScrapbookPaperTheme.blushGrid);
        expect(find.text('winter journal'), findsWidgets);
        expect(find.text('cozy december nights'), findsOneWidget);
      },
    );
  });

  group('Part 27 — Health Mood Removal', () {
    testWidgets(
      'HealthScreen displays only plan, habits, and cycle tabs without mood',
      (tester) async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => TodoProvider()),
              ChangeNotifierProvider(create: (_) => PlanEventProvider()),
              ChangeNotifierProvider(create: (_) => HabitProvider()),
              ChangeNotifierProvider(create: (_) => CycleProvider()),
              ChangeNotifierProvider(create: (_) => HealthTagProvider()),
              ChangeNotifierProvider(create: (_) => SettingsProvider()),
              ChangeNotifierProvider(create: (_) => JournalProvider(inMemoryOnly: true)),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const HealthScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final segmentBar = find.byWidgetPredicate(
          (w) => w.runtimeType.toString().startsWith('DaeriSegmentBar'),
        );
        expect(segmentBar, findsOneWidget);
        expect(
          find.descendant(of: segmentBar, matching: find.text('plan')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: segmentBar, matching: find.text('habits')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: segmentBar, matching: find.text('cycle')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: segmentBar, matching: find.text('mood')),
          findsNothing,
        );
        expect(find.text('mood'), findsNothing);
      },
    );
  });

  group('Part 27 — Sunday-Only Rollcall & Tap-to-Next Photo Stack', () {
    test(
      'RollcallProvider gates banner & creation strictly to Sunday and ReminderConfig locks to Sunday',
      () {
        // Wednesday Dec 9, 2026
        final wednesday = DateTime(2026, 12, 9, 14, 0);
        final wedProvider = RollcallProvider(
          inMemoryOnly: true,
          nowBuilder: () => wednesday,
        );
        expect(wedProvider.isRollcallDay, isFalse);
        expect(wedProvider.daysUntilSunday, 4);
        expect(wedProvider.shouldShowHomeBanner, isFalse);
        expect(wedProvider.canCreateWeek(startOfWeek(wednesday)), isFalse);

        // Sunday Dec 13, 2026
        final sunday = DateTime(2026, 12, 13, 18, 0);
        final sunProvider = RollcallProvider(
          inMemoryOnly: true,
          nowBuilder: () => sunday,
        );
        expect(sunProvider.isRollcallDay, isTrue);
        expect(sunProvider.daysUntilSunday, 0);
        expect(sunProvider.shouldShowHomeBanner, isTrue);
        expect(sunProvider.canCreateWeek(startOfWeek(sunday)), isTrue);

        // Reminder config always locks to Sunday
        const cfg = RollcallReminderConfig(
          enabled: true,
          hour: 20,
          minute: 15,
        );
        final copied = cfg.copyWith(weekday: DateTime.wednesday);
        expect(copied.weekday, DateTime.sunday);
        expect(copied.summaryLabel, 'sun · 20:15');
      },
    );

    testWidgets(
      'HomeScreen hides rollcall banner on weekdays and RollcallScreen shows Sunday countdown',
      (tester) async {
        final wednesday = DateTime(2026, 12, 9, 11, 0);
        final rollcall = RollcallProvider(
          inMemoryOnly: true,
          nowBuilder: () => wednesday,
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
        expect(find.text('sunday rollcall'), findsNothing);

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

        expect(find.text('rollcall opens on sunday'), findsOneWidget);
        expect(find.text('sunday only'), findsOneWidget);
        expect(find.text('create rollcall'), findsNothing);
      },
    );

    testWidgets(
      'WeeklyPhotoStackCard displays photo stack and cycles through photos on each tap',
      (tester) async {
        final tempDir = Directory.systemTemp.createTempSync('daeri_stack_');
        addTearDown(() {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        });
        final pngBytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        );
        final photos = [
          for (var i = 1; i <= 3; i++)
            (File('${tempDir.path}/p_$i.png')..writeAsBytesSync(pngBytes)).path,
        ];

        final sunday = DateTime(2026, 12, 13, 18, 0);
        final item = RollcallModel(
          id: 'rc_stack_1',
          weekKey: formatWeekKey(sunday),
          photoPaths: photos,
          prompt: 'highlights from this week',
          caption: 'three cozy frames',
          capturedAt: sunday,
          createdAt: sunday,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: WeeklyPhotoStackCard(item: item),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('tap photo for next'), findsOneWidget);

        final stackTapTarget = find.byKey(
          ValueKey('rollcall_photo_stack_${item.weekKey}'),
        );
        expect(stackTapTarget, findsOneWidget);

        // Tap 1 -> 2 / 3
        await tester.tap(stackTapTarget);
        await tester.pumpAndSettle();
        expect(find.text('2 / 3'), findsOneWidget);

        // Tap 2 -> 3 / 3
        await tester.tap(stackTapTarget);
        await tester.pumpAndSettle();
        expect(find.text('3 / 3'), findsOneWidget);

        // Tap 3 -> wraps smoothly back to 1 / 3
        await tester.tap(stackTapTarget);
        await tester.pumpAndSettle();
        expect(find.text('1 / 3'), findsOneWidget);
      },
    );
  });
}
