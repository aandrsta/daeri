import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/home/daet_share_card_sheet.dart';
import 'package:daeri/features/home/memory_places_screen.dart';
import 'package:daeri/features/home/mixtape_screen.dart';
import 'package:daeri/features/media/media_share_card_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

class _FakeV18Db extends Fake implements Database {
  _FakeV18Db({this.alreadyMigrated = false});

  final bool alreadyMigrated;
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
    if (sql.contains('PRAGMA table_info(entries)') ||
        sql.contains('PRAGMA table_info(entry_replies)')) {
      return [
        {'name': 'id'},
        {'name': 'body'},
        if (alreadyMigrated) ...[
          {'name': 'location_name'},
          {'name': 'location_address'},
          {'name': 'location_lat'},
          {'name': 'location_lng'},
          {'name': 'weather_id'},
        ],
      ];
    }
    if (sql.contains('PRAGMA table_info(daet_albums)')) {
      return [
        {'name': 'id'},
        {'name': 'title'},
        if (alreadyMigrated) {'name': 'paper_theme'},
      ];
    }
    return const [];
  }
}

Widget _wrapTestApp(
  Widget child, {
  JournalProvider? journal,
  ThemeData? theme,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<JournalProvider>.value(
        value: journal ?? JournalProvider(inMemoryOnly: true),
      ),
    ],
    child: MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 22 — DB v18 Migration, Location & Weather Models', () {
    test(
      'runV18Migration adds location/weather cols and album paper_theme',
      () async {
        final fakeDb = _FakeV18Db();
        await DatabaseHelper.runV18Migration(fakeDb);

        for (final table in ['entries', 'entry_replies']) {
          for (final col in [
            'location_name TEXT',
            'location_address TEXT',
            'location_lat REAL',
            'location_lng REAL',
            'weather_id TEXT',
          ]) {
            expect(
              fakeDb.executedSql.any(
                (s) => s.contains('ALTER TABLE $table ADD COLUMN $col'),
              ),
              isTrue,
              reason: 'expected $table to add $col',
            );
          }
        }
        expect(
          fakeDb.executedSql.any(
            (s) => s.contains(
              "ALTER TABLE daet_albums ADD COLUMN paper_theme TEXT NOT NULL DEFAULT 'cream'",
            ),
          ),
          isTrue,
        );
      },
    );

    test('runV18Migration is idempotent when columns already exist', () async {
      final fakeDb = _FakeV18Db(alreadyMigrated: true);
      await DatabaseHelper.runV18Migration(fakeDb);
      expect(fakeDb.executedSql, isEmpty);
    });

    test('LocationAttachment serializes, parses, and formats shortLabel', () {
      const loc = LocationAttachment(
        name: 'kopi kenangan',
        address: 'yogyakarta, indonesia',
        lat: -7.7956,
        lng: 110.3695,
      );
      expect(loc.hasCoordinates, isTrue);
      expect(loc.shortLabel, 'kopi kenangan · yogyakarta');

      final raw = loc.toJsonString();
      final decoded = LocationAttachment.tryFromJsonString(raw);
      expect(decoded, equals(loc));
      expect(LocationAttachment.tryFromJsonString('not-json'), isNull);
    });

    test(
      'EntryModel & EntryReply roundtrip location & weather in SQLite maps',
      () {
        final now = DateTime(2026, 12, 10, 19, 30);
        final entry = EntryModel(
          id: 'e1',
          body: 'late afternoon matcha',
          locationName: 'tugu jogja',
          locationAddress: 'yogyakarta, indonesia',
          locationLat: -7.7829,
          locationLng: 110.3670,
          weatherId: 'rainy',
          createdAt: now,
          updatedAt: now,
        );
        final entryRestored = EntryModel.fromMap(entry.toMap());
        expect(entryRestored.location?.name, 'tugu jogja');
        expect(entryRestored.location?.address, 'yogyakarta, indonesia');
        expect(entryRestored.location?.lat, closeTo(-7.7829, 0.0001));
        expect(entryRestored.weatherId, 'rainy');

        final cleared = entryRestored.copyWith(
          clearLocation: true,
          clearWeatherId: true,
        );
        expect(cleared.location, isNull);
        expect(cleared.weatherId, isNull);

        final reply = EntryReply(
          id: 'r1',
          entryId: 'e1',
          body: 'still raining here',
          locationName: 'tugu jogja',
          weatherId: 'rainy',
          createdAt: now,
        );
        final replyRestored = EntryReply.fromMap(reply.toMap());
        expect(replyRestored.location?.name, 'tugu jogja');
        expect(replyRestored.weatherId, 'rainy');
      },
    );

    test(
      'DaetAlbum roundtrips paperTheme and defaults unknown keys to cream',
      () {
        final album = DaetAlbum(
          id: 'a1',
          title: 'jogja trip',
          color: AppColors.dustyRose.toARGB32(),
          paperTheme: ScrapbookPaperTheme.blushGrid.storageKey,
          createdAt: DateTime(2026, 12, 10),
        );
        final restored = DaetAlbum.fromMap(album.toMap());
        expect(restored.theme, ScrapbookPaperTheme.blushGrid);
        expect(
          ScrapbookPaperTheme.fromKey('unknown_key'),
          ScrapbookPaperTheme.cream,
        );
      },
    );
  });

  group(
    'Part 22 & 24 — JournalProvider Places, Mixtape & Scrapbook Themes',
    () {
      test('recentLocations, placeMemoryGroups, and mixtapeTracks aggregate unlocked daets & replies', () async {
        final journal = JournalProvider(inMemoryOnly: true);

        await journal.addEntry(
          'morning coffee',
          moodId: 'cozy',
          location: const LocationAttachment(
            name: 'tugu jogja',
            address: 'yogyakarta',
            lat: -7.7829,
            lng: 110.3670,
          ),
          weatherId: 'sunny',
          songTitle: 'blue bird',
          songArtist: 'ikimonogakari',
          songPreviewUrl: 'https://example.com/preview1.m4a',
          songStartMs: 5000,
          songEndMs: 20000,
        );
        final firstId = journal.entries.first.id;

        await journal.addReply(
          firstId,
          'came back at dusk',
          location: const LocationAttachment(name: 'Tugu Jogja'),
          weatherId: 'starry',
          songTitle: 'night dancer',
          songArtist: 'imase',
          songStartMs: 2000,
          songEndMs: 12000,
        );

        // Locked time capsule should never leak into recent places or mixtape
        await journal.addEntry(
          'secret future note',
          unlockAt: DateTime.now().add(const Duration(days: 60)),
          location: const LocationAttachment(name: 'secret island'),
          songTitle: 'hidden track',
          songArtist: 'mystery',
        );

        expect(journal.recentLocations.length, 1);
        expect(journal.recentLocations.first.name.toLowerCase(), 'tugu jogja');

        final groups = journal.placeMemoryGroups;
        expect(groups.length, 1);
        expect(groups.first.memoryCount, 2);
        expect(groups.first.location.hasCoordinates, isTrue);

        final tracks = journal.mixtapeTracks;
        expect(tracks.length, 2);
        expect(tracks.any((t) => t.title == 'hidden track'), isFalse);
        expect(
          tracks.any((t) => t.title == 'blue bird' && t.endMs == 20000),
          isTrue,
        );
        expect(
          tracks.any((t) => t.title == 'night dancer' && t.isReply),
          isTrue,
        );

        final album = await journal.createAlbum(
          title: 'december',
          paperTheme: ScrapbookPaperTheme.lavenderDot.storageKey,
        );
        expect(album, isNotNull);
        expect(album!.theme, ScrapbookPaperTheme.lavenderDot);

        await journal.updateAlbum(
          album.copyWith(paperTheme: ScrapbookPaperTheme.sageLined.storageKey),
        );
        expect(journal.albums.first.theme, ScrapbookPaperTheme.sageLined);
      });
    },
  );

  group('Part 22–24 — Widget Tests', () {
    testWidgets(
      'MediaAttachmentToolbar renders scrollable location/weather pills and preview clears them',
      (tester) async {
        var draft = const MediaAttachmentDraft(
          location: LocationAttachment(name: 'fore coffee', address: 'bandung'),
          weatherId: 'rainy',
        );

        await tester.pumpWidget(
          _wrapTestApp(
            StatefulBuilder(
              builder: (context, setState) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MediaAttachmentPreviewList(
                    draft: draft,
                    onChanged: (next) => setState(() => draft = next),
                  ),
                  MediaAttachmentToolbar(
                    draft: draft,
                    onChanged: (next) => setState(() => draft = next),
                    onWrapMarkdown: (_, _, _) {},
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byTooltip('add location'), findsOneWidget);
        expect(find.byTooltip('weather stamp'), findsOneWidget);
        expect(find.text('fore coffee · bandung'), findsOneWidget);
        expect(find.text('rainy'), findsOneWidget);

        // Tap clear button on location pill
        await tester.tap(find.byIcon(CupertinoIcons.xmark_circle_fill).first);
        await tester.pumpAndSettle();
        expect(draft.location, isNull);
        expect(draft.weatherId, 'rainy');
      },
    );

    testWidgets(
      'DaetShareCardSheet renders daets body, song, location, weather',
      (tester) async {
        final entry = EntryModel(
          id: 'e-card',
          body: 'warm tea while listening to rain',
          moodId: 'cozy',
          songTitle: 'sparkle',
          songArtist: 'radwimps',
          locationName: 'my room',
          weatherId: 'rainy',
          createdAt: DateTime(2026, 12, 10, 20, 15),
          updatedAt: DateTime(2026, 12, 10, 20, 15),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            DaetShareCardSheet(
              entry: entry,
              displayName: 'dinn',
              nickname: '@dinn',
            ),
          ),
        );

        expect(find.text('share daets card'), findsOneWidget);
        expect(find.text('warm tea while listening to rain'), findsOneWidget);
        expect(find.text('sparkle — radwimps'), findsOneWidget);
        expect(find.text('daeri'), findsOneWidget);
      },
    );

    testWidgets(
      'MediaShareCardSheet switches between cinema ticket and library card',
      (tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            const MediaShareCardSheet(
              title: 'Your Name',
              mediaType: 'film',
              rating: 4.5,
              review: 'made me tear up again',
              status: 'completed',
              dateLabel: 'dec 10, 2026',
            ),
          ),
        );

        expect(find.text('cinema ticket card'), findsOneWidget);
        expect(find.text('daeri cinema · admit one'), findsOneWidget);

        await tester.tap(find.text('library card'));
        await tester.pumpAndSettle();

        expect(find.text('library loan card'), findsOneWidget);
        expect(
          find.text('daeri little library · checkout card'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'MixtapeScreen and MemoryPlacesScreen render populated queues',
      (tester) async {
        final journal = JournalProvider(inMemoryOnly: true);
        await journal.addEntry(
          'sunset walk by the river',
          location: const LocationAttachment(
            name: 'kamogawa river',
            address: 'kyoto, japan',
            lat: 35.0116,
            lng: 135.7681,
          ),
          weatherId: 'breezy',
          songTitle: 'autumn leaves',
          songArtist: 'lofi girl',
          songStartMs: 0,
          songEndMs: 15000,
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<JournalProvider>.value(
            value: journal,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MixtapeScreen(),
            ),
          ),
        );
        expect(find.text('daeri mixtape'), findsOneWidget);
        expect(find.text('autumn leaves'), findsWidgets);
        expect(find.text('kamogawa river'), findsOneWidget);

        await tester.pumpWidget(
          ChangeNotifierProvider<JournalProvider>.value(
            value: journal,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MemoryPlacesScreen(),
            ),
          ),
        );
        expect(find.text('memory places (1)'), findsOneWidget);
        expect(find.text('kamogawa river'), findsWidgets);
        expect(find.text('travel pinboard · tap a pin'), findsOneWidget);
      },
    );

    testWidgets(
      'ScrapbookPaperBackground renders all themes in light & dark mode',
      (tester) async {
        for (final theme in ScrapbookPaperTheme.values) {
          await tester.pumpWidget(
            _wrapTestApp(
              ScrapbookPaperBackground(
                theme: theme,
                child: const Stack(
                  children: [
                    Center(child: Text('page 1')),
                    Positioned(
                      top: 0,
                      left: 0,
                      child: WashiTapeStrip(color: AppColors.dustyRose),
                    ),
                  ],
                ),
              ),
              theme: AppTheme.dark,
            ),
          );
          expect(find.text('page 1'), findsOneWidget);
        }
      },
    );
  });
}
