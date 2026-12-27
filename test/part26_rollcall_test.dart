import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch;
import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/notification_service.dart';
import 'package:daeri/core/utils/time_formatter.dart';
import 'package:daeri/features/home/daet_albums_screen.dart';
import 'package:daeri/features/home/day_recap_sheet.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/home/rollcall_editor_sheet.dart';
import 'package:daeri/features/home/rollcall_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

EntryModel _upload(String id, DateTime date, List<String> paths) => EntryModel(
  id: id,
  body: 'upload',
  imagePaths: paths,
  createdAt: date,
  updatedAt: date,
);

class _FakeRollcallDb extends Fake implements Database {
  final List<String> executedSql = [];
  final List<Map<String, Object?>> rows;
  final List<Map<String, Object?>> tableInfo;

  _FakeRollcallDb({
    List<Map<String, Object?>>? initialRows,
    List<Map<String, Object?>>? tableInfo,
  }) : rows = List<Map<String, Object?>>.from(initialRows ?? const []),
       tableInfo = List<Map<String, Object?>>.from(tableInfo ?? const []);

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
    if (sql.contains('ADD COLUMN photo_paths')) {
      tableInfo.add({'name': 'photo_paths'});
    }
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(rollcalls)')) {
      return List<Map<String, Object?>>.from(tableInfo);
    }
    return const [];
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final copy = List<Map<String, Object?>>.from(rows);
    copy.sort(
      (a, b) => (a['date_key']?.toString() ?? '').compareTo(
        b['date_key']?.toString() ?? '',
      ),
    );
    return copy;
  }

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async {
    final id = whereArgs?.first;
    final before = rows.length;
    rows.removeWhere((r) => r['id'] == id);
    return before - rows.length;
  }

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    rows.removeWhere(
      (r) => r['id'] == values['id'] || r['date_key'] == values['date_key'],
    );
    rows.add(Map<String, Object?>.from(values));
    return 1;
  }
}

void main() {
  test('rollcall sorts newest first, preserving ties and manual cover', () {
    final paths = ['legacy', 'older', 'new', 'same', 'legacy2'];
    final dates = {
      'older': DateTime(2026, 12, 15),
      'new': DateTime(2026, 12, 20),
      'same': DateTime(2026, 12, 20),
    };
    sortRollcallPhotos(paths, dates);
    expect(paths, ['new', 'same', 'older', 'legacy', 'legacy2']);
    sortRollcallPhotos(paths, dates, cover: 'legacy2');
    expect(paths, ['legacy2', 'new', 'same', 'older', 'legacy']);
  });

  test('photo dates stay aligned through storage and media path changes', () {
    final now = DateTime.utc(2026, 12, 20);
    final model = RollcallModel(
      id: 'weekly',
      weekKey: '2026-12-14',
      photoPaths: const ['legacy', 'camera'],
      photoDates: {'camera': now},
      prompt: 'weekly',
      capturedAt: now,
      createdAt: now,
    );
    final row = model.toMap();
    row['photo_paths'] = jsonEncode(['legacy', 'restored']);
    expect(RollcallModel.fromMap(row).photoDates, {'restored': now});
    row.remove('photo_dates');
    expect(RollcallModel.fromMap(row).photoDates, isEmpty);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 26 — DB v19/v20 Migrations & Weekly RollcallModel', () {
    test(
      'runV19Migration creates rollcalls table with required columns',
      () async {
        final fakeDb = _FakeRollcallDb();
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
          'captured_at',
          'linked_entry_id',
          'created_at',
        ]) {
          expect(ddl, contains(col));
        }
      },
    );

    test('runV20Migration adds photo_paths and merges legacy daily rows into Monday-keyed weeks (max 10)', () async {
      final fakeDb = _FakeRollcallDb(
        tableInfo: [
          {'name': 'id'},
          {'name': 'date_key'},
          {'name': 'photo_path'},
          {'name': 'selfie_path'},
        ],
        initialRows: [
          for (var i = 0; i < 6; i++)
            {
              'id': 'rc_day_$i',
              // Mon 2026-12-07 .. Sat 2026-12-12 (all same week)
              'date_key': '2026-12-${(7 + i).toString().padLeft(2, '0')}',
              'photo_path': '/tmp/main_$i.jpg',
              'selfie_path': '/tmp/selfie_$i.jpg',
              'prompt': 'old daily prompt',
              'caption': 'caption $i',
              'mood_id': 'cozy',
              'captured_at': DateTime(2026, 12, 7 + i).millisecondsSinceEpoch,
              'created_at': DateTime(2026, 12, 7 + i).millisecondsSinceEpoch,
            },
        ],
      );

      await DatabaseHelper.runV20Migration(fakeDb);

      expect(
        fakeDb.executedSql.any((s) => s.contains('ADD COLUMN photo_paths')),
        isTrue,
      );
      expect(fakeDb.rows, hasLength(1));
      final consolidated = fakeDb.rows.first;
      expect(consolidated['date_key'], '2026-12-07');
      final decoded = List<String>.from(
        jsonDecode(consolidated['photo_paths'] as String),
      );
      expect(decoded, hasLength(kRollcallMaxPhotos));
      expect(consolidated['photo_path'], decoded.first);
    });

    test(
      'RollcallModel serializes up to 10 photos and formats week ranges',
      () {
        final now = DateTime(2026, 12, 13, 14, 0); // Sunday of week 2026-12-07
        final photos = [for (var i = 1; i <= 5; i++) '/tmp/p_$i.jpg'];

        final model = RollcallModel(
          id: 'rc_w1',
          weekKey: formatWeekKey(now),
          photoPaths: photos,
          prompt: 'highlights from this week',
          caption: 'cozy december week',
          capturedAt: now,
          createdAt: now,
        );

        expect(model.weekKey, '2026-12-07');
        expect(model.coverPhotoPath, '/tmp/p_1.jpg');
        expect(model.photoCount, 5);
        expect(model.weekRangeLabel, '7–13 dec 2026');
        expect(model.shortWeekRangeLabel, '7–13 dec');
        expect(model.containsDate(DateTime(2026, 12, 10)), isTrue);
        expect(model.containsDate(DateTime(2026, 12, 14)), isFalse);

        final roundTrip = RollcallModel.fromMap(model.toMap());
        expect(roundTrip.id, model.id);
        expect(roundTrip.weekKey, '2026-12-07');
        expect(roundTrip.photoPaths, photos);
        expect(roundTrip.caption, 'cozy december week');

        // Cross-month week range formatting
        expect(formatWeekRange(DateTime(2026, 12, 2)), '30 nov–6 dec 2026');
      },
    );
  });

  group('Part 26 — Weekly RollcallProvider Streak, Cap & CRUD', () {
    test(
      'tracks streaks, limits photos and requires deletion before recreating',
      () async {
        final fakeNow = DateTime(2026, 12, 13, 15, 0); // Sun of week 2026-12-07
        final provider = RollcallProvider(
          inMemoryOnly: true,
          nowBuilder: () => fakeNow,
        );

        final twelvePhotos = [for (var i = 1; i <= 12; i++) '/tmp/cur_$i.jpg'];
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [
            _upload('w1', DateTime(2026, 11, 23), [
              '/tmp/w1_a.jpg',
              '/tmp/w1_b.jpg',
            ]),
            _upload('w2', DateTime(2026, 12, 6, 23, 59), ['/tmp/w2_a.jpg']),
            _upload('current', fakeNow, twelvePhotos),
          ],
        );
        await expectLater(
          provider.saveRollcall(
            journal: journal,
            photoPaths: ['/tmp/w2_a.jpg'],
            prompt: 'outside this week',
          ),
          throwsArgumentError,
        );
        await expectLater(
          provider.saveRollcall(
            journal: journal,
            photoPaths: ['/tmp/unposted.jpg'],
            prompt: 'not uploaded',
          ),
          throwsArgumentError,
        );

        // Save 2 consecutive previous weeks (Nov 23 & Nov 30) -> streak alive at 2
        await provider.saveRollcall(
          journal: journal,
          photoPaths: const ['/tmp/w1_a.jpg', '/tmp/w1_b.jpg'],
          prompt: 'highlights from this week',
          weekDate: DateTime(2026, 11, 25),
        );
        await provider.saveRollcall(
          journal: journal,
          photoPaths: const ['/tmp/w2_a.jpg'],
          prompt: 'best frames of the week',
          weekDate: DateTime(2026, 12, 3),
        );
        expect(provider.hasCompletedThisWeek, isFalse);
        expect(provider.currentStreak, 2);
        expect(provider.longestStreak, 2);

        // Attempt to save 12 photos for current week -> capped at 10
        final saved = await provider.saveRollcall(
          journal: journal,
          photoPaths: twelvePhotos,
          prompt: 'your week in snapshots',
          caption: 'full roll',
        );
        expect(provider.canCreateWeek(fakeNow), isFalse);
        expect(saved.weekKey, '2026-12-07');
        expect(saved.photoPaths, hasLength(kRollcallMaxPhotos));
        expect(provider.hasCompletedThisWeek, isTrue);
        expect(provider.currentStreak, 3);
        expect(provider.longestStreak, 3);
        expect(provider.totalPhotosCount, 13);

        await expectLater(
          provider.saveRollcall(
            journal: journal,
            photoPaths: twelvePhotos.take(2).toList(),
            prompt: 'changed',
            weekDate: DateTime(2026, 12, 9),
          ),
          throwsStateError,
        );
        expect(provider.currentWeekRollcall?.id, saved.id);
        expect(provider.currentWeekRollcall?.photoCount, 10);
        expect(provider.rollcallsForMonth(2026, 12), hasLength(2));

        // Delete current week -> streak drops back to 2
        await provider.deleteRollcall(saved.id);
        expect(provider.hasCompletedThisWeek, isFalse);
        expect(provider.currentStreak, 2);
        expect(provider.canCreateWeek(fakeNow), isTrue);
        final recreated = await provider.saveRollcall(
          journal: journal,
          photoPaths: twelvePhotos.take(2).toList(),
          prompt: 'new',
        );
        expect(recreated.id, isNot(saved.id));
        expect(recreated.photoCount, 2);
        await provider.linkDaet(recreated.id, 'new-daet');
        expect(provider.currentWeekRollcall?.linkedEntryId, 'new-daet');
        expect(provider.currentWeekRollcall?.photoDates, recreated.photoDates);
      },
    );

    test('promptForWeek is deterministic across days in same week and shuffles cleanly', () {
      final mon = DateTime(2026, 12, 7);
      final sun = DateTime(2026, 12, 13);
      final pMon = RollcallProvider.promptForWeek(mon);
      final pSun = RollcallProvider.promptForWeek(sun);
      final pShuffled = RollcallProvider.promptForWeek(mon, offset: 1);
      expect(pMon, pSun);
      expect(pMon, isNot(pShuffled));
    });
  });

  group('Part 26 — NotificationService Weekly Rollcall Schedule', () {
    test(
      'computeNextWeeklyRollcallTime picks next matching weekday and time',
      () {
        // Sun 2026-12-13 15:00 -> Sun 19:00 is later the same day
        const sunEvening = RollcallReminderConfig(
          enabled: true,
          weekday: DateTime.sunday,
          hour: 19,
          minute: 0,
        );
        expect(sunEvening.summaryLabel, 'sun · 19:00');

        final sameDay = NotificationService.computeNextWeeklyRollcallTime(
          DateTime(2026, 12, 13, 15, 0),
          sunEvening,
        );
        expect(sameDay, DateTime(2026, 12, 13, 19, 0));

        // After 19:00 on Sunday -> schedules next Sunday (Dec 20)
        final nextWeek = NotificationService.computeNextWeeklyRollcallTime(
          DateTime(2026, 12, 13, 20, 0),
          sunEvening,
        );
        expect(nextWeek, DateTime(2026, 12, 20, 19, 0));

        // Midweek (Wednesday Dec 9 12:00) -> always targets upcoming Sunday (Dec 13 10:30)
        const sunMorning = RollcallReminderConfig(
          enabled: true,
          weekday: DateTime.sunday,
          hour: 10,
          minute: 30,
        );
        final nextSun = NotificationService.computeNextWeeklyRollcallTime(
          DateTime(2026, 12, 9, 12, 0),
          sunMorning,
        );
        expect(nextSun, DateTime(2026, 12, 13, 10, 30));
      },
    );
  });

  group(
    'Part 26 — Weekly Rollcall UI, Uploaded Media Picker & Integrations',
    () {
      testWidgets(
        'RollcallScreen shuffles weekly prompt, picks from uploaded media, saves & switches views',
        (tester) async {
          final tempDir = Directory.systemTemp.createTempSync('daeri_rc_test_');
          addTearDown(() {
            if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
          });
          final pngBytes = base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
          );
          final img1 = File('${tempDir.path}/u1.png')
            ..writeAsBytesSync(pngBytes);
          final img2 = File('${tempDir.path}/u2.png')
            ..writeAsBytesSync(pngBytes);

          final fakeNow = DateTime(2026, 12, 13, 15, 0);
          final rollcall = RollcallProvider(
            inMemoryOnly: true,
            nowBuilder: () => fakeNow,
          );
          final other = File('${tempDir.path}/other.png')
            ..writeAsBytesSync(pngBytes);
          final monday = DateTime(2026, 12, 7);
          final journal = JournalProvider(
            inMemoryOnly: true,
            initialEntries: [
              _upload('next', DateTime(2026, 12, 14), [other.path, img1.path]),
              _upload('monday', monday, [img1.path]),
              _upload('previous', DateTime(2026, 12, 6, 23, 59), [other.path]),
            ],
            initialReplies: {
              'previous': [
                EntryReply(
                  id: 'r1',
                  entryId: 'previous',
                  body: 'sunday',
                  imagePaths: [img2.path],
                  createdAt: DateTime(2026, 12, 13, 23, 59),
                ),
                EntryReply(
                  id: 'r2',
                  entryId: 'previous',
                  body: 'next',
                  imagePaths: [other.path],
                  createdAt: DateTime(2026, 12, 14),
                ),
              ],
            },
          );
          final uploads = collectUploadedDaeriPhotos(
            journal,
            weekStart: fakeNow,
          );
          expect(uploads.map((p) => p.path), [img2.path, img1.path]);
          expect(uploads.last.createdAt, monday);
          expect(
            collectUploadedDaeriPhotos(
              journal,
              weekStart: DateTime(2026, 12, 6),
            ).single.path,
            other.path,
          );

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
          expect(find.text('create rollcall'), findsOneWidget);
          expect(find.byTooltip('sunday rollcall reminder'), findsNothing);
          expect(find.text('gallery'), findsNothing);

          final initialPrompt = RollcallProvider.promptForWeek(fakeNow);
          expect(find.text(initialPrompt), findsOneWidget);

          await tester.tap(find.text('shuffle'));
          await tester.pumpAndSettle();
          final nextPrompt = RollcallProvider.promptForWeek(fakeNow, offset: 1);
          expect(find.text(nextPrompt), findsOneWidget);

          // Open editor sheet directly
          await tester.tap(find.text('create rollcall'));
          await tester.pumpAndSettle();
          expect(find.text('weekly rollcall'), findsOneWidget);
          expect(find.text('0 / 10'), findsOneWidget);
          expect(find.text('gallery'), findsNothing);
          expect(find.byTooltip('take photo'), findsNothing);
          expect(find.text('cozy'), findsNothing);

          // Open uploaded media picker and select both uploaded photos
          await tester.tap(
            find.descendant(
              of: find.byType(RollcallEditorSheet),
              matching: find.text('uploaded media'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('uploaded media (0/10)'), findsOneWidget);
          expect(find.textContaining(RegExp(r'^all \(')), findsNothing);

          final tiles = find.byType(RollcallPhotoTile);
          expect(tiles, findsNWidgets(2));
          await tester.tap(tiles.at(0));
          await tester.pumpAndSettle();
          await tester.tap(tiles.at(1));
          await tester.pumpAndSettle();
          expect(find.text('uploaded media (2/10)'), findsOneWidget);

          await tester.tap(find.text('done'));
          await tester.pumpAndSettle();
          expect(find.text('save rollcall (2/10)'), findsOneWidget);

          // Save weekly rollcall
          final editorVerticalScroll = find
              .descendant(
                of: find.byType(RollcallEditorSheet),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                ),
              )
              .first;
          await tester.scrollUntilVisible(
            find.text('save rollcall (2/10)'),
            150,
            scrollable: editorVerticalScroll,
          );
          await tester.ensureVisible(find.text('save rollcall (2/10)'));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(CupertinoSwitch));
          await tester.pumpAndSettle();
          await tester.tap(find.text('save rollcall (2/10)'));
          await tester.pumpAndSettle();

          expect(rollcall.hasCompletedThisWeek, isTrue);
          expect(rollcall.currentWeekRollcall?.photoCount, 2);
          final post = journal.entries.singleWhere(
            (e) => e.tags.contains('rollcall'),
          );
          expect(rollcall.currentWeekRollcall?.linkedEntryId, post.id);
          expect(post.imagePaths, [img2.path, img1.path]);
          expect(find.text('edit photos'), findsNothing);
          final share = find.text('share card');
          await tester.ensureVisible(share);
          await tester.pumpAndSettle();
          await tester.tap(share);
          await tester.pumpAndSettle();
          expect(
            find.text('daeri · weekly rollcall · 7–13 dec 2026'),
            findsOneWidget,
          );
          expect(find.textContaining('2 photos'), findsNothing);
          Navigator.of(tester.element(find.text('share weekly rollcall')))
              .pop();
          await tester.pumpAndSettle();

          // Switch to feed tab and confirm weekly entry renders
          final screenVerticalScroll = find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first;
          await tester.scrollUntilVisible(
            find.text('feed'),
            200,
            scrollable: screenVerticalScroll,
          );
          await tester.ensureVisible(find.text('feed'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('feed'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('2 photos'),
            200,
            scrollable: screenVerticalScroll,
          );
          expect(find.text('2 photos'), findsOneWidget);
          expect(find.byTooltip('edit rollcall'), findsNothing);
        },
      );

      testWidgets(
        'HomeScreen shows dismissible weekly banner, Albums has hub pill, DayRecap renders weekly rollcall',
        (tester) async {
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

          expect(find.text('sunday rollcall'), findsOneWidget);
          expect(find.text('pick'), findsOneWidget);

          // Dismiss banner for this week
          await rollcall.dismissBannerForThisWeek();
          await tester.pumpAndSettle();
          expect(find.text('sunday rollcall'), findsNothing);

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
          expect(find.text('places'), findsNothing);

          // DayRecapSheet shows weekly rollcall for any day in that week
          await rollcall.saveRollcall(
            journal: JournalProvider(
              inMemoryOnly: true,
              initialEntries: [
                _upload('recap', fakeNow, [
                  '/tmp/nonexistent_1.jpg',
                  '/tmp/nonexistent_2.jpg',
                ]),
              ],
            ),
            photoPaths: const [
              '/tmp/nonexistent_1.jpg',
              '/tmp/nonexistent_2.jpg',
            ],
            prompt: 'highlights from this week',
            caption: 'afternoon sunlight',
            weekDate: DateTime(2026, 12, 9),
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
          expect(find.text('weekly rollcall'), findsOneWidget);
          expect(find.text('afternoon sunlight'), findsOneWidget);
          expect(find.text('7–13 dec · 2 photos'), findsOneWidget);
        },
      );
    },
  );
}
