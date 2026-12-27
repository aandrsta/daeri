import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/features/home/daet_detail_screen.dart';
import 'package:daeri/features/home/daet_reply_card.dart';
import 'package:daeri/features/home/edit_reply_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'test_db_helper.dart';

void main() {
  setUpAll(() {
    initTestDatabase();
  });

  group('Part 30 — DB v23 migration & EntryReply model', () {
    test('runV23Migration adds entry_replies.edited_at idempotently', () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        version: 22,
        onCreate: (d, _) async {
          await d.execute('''
            CREATE TABLE entry_replies (
              id TEXT PRIMARY KEY,
              entry_id TEXT NOT NULL,
              body TEXT NOT NULL,
              created_at INTEGER NOT NULL
            )
          ''');
        },
      );
      addTearDown(db.close);

      await DatabaseHelper.runV23Migration(db);
      await DatabaseHelper.runV23Migration(db); // idempotent second call

      final cols = await db.rawQuery('PRAGMA table_info(entry_replies)');
      final names = {for (final c in cols) c['name'].toString()};
      expect(names, contains('edited_at'));
    });

    test('EntryReply serializes editedAt and clears optional attachments', () {
      final created = DateTime(2026, 12, 17, 10, 0);
      final edited = DateTime(2026, 12, 17, 11, 30);

      final reply = EntryReply(
        id: 'r1',
        entryId: 'e1',
        body: 'initial thought',
        voiceNotePath: '/tmp/vn.m4a',
        voiceNoteDurationMs: 4200,
        songTitle: 'Blue',
        songArtist: 'Yung Kai',
        locationName: 'Matcha Bar',
        weatherId: 'sunny',
        createdAt: created,
      );
      expect(reply.isEdited, isFalse);

      final updated = reply.copyWith(
        body: 'revised thought',
        clearVoiceNote: true,
        clearSong: true,
        clearLocation: true,
        clearWeatherId: true,
        editedAt: edited,
      );
      expect(updated.isEdited, isTrue);
      expect(updated.voiceNotePath, isNull);
      expect(updated.songTitle, isNull);
      expect(updated.location, isNull);
      expect(updated.weatherId, isNull);
      expect(updated.createdAt, created);

      final restored = EntryReply.fromMap(updated.toMap());
      expect(restored.body, 'revised thought');
      expect(restored.isEdited, isTrue);
      expect(restored.editedAt, edited);
      expect(restored.createdAt, created);
    });
  });

  group('Part 30 — JournalProvider.updateReply integrity', () {
    test('updates reply body/attachments while preserving createdAt and syncing views',
        () async {
      final created = DateTime(2026, 12, 17, 9, 0);
      final entry = EntryModel(
        id: 'e1',
        body: 'morning walk',
        createdAt: created,
        updatedAt: created,
      );
      final reply = EntryReply(
        id: 'r1',
        entryId: 'e1',
        body: 'forgot to mention coffee',
        createdAt: created.add(const Duration(minutes: 5)),
      );
      final album = DaetAlbum(
        id: 'a1',
        title: 'december',
        color: 0xFFF2C4CE,
        createdAt: created,
      );
      final journal = JournalProvider(
        inMemoryOnly: true,
        initialEntries: [entry],
        initialReplies: {
          'e1': [reply],
        },
        initialAlbums: [album],
        initialAlbumReplyIds: {
          'a1': ['r1'],
        },
      );

      final updated = await journal.updateReply(
        'e1',
        'r1',
        body: 'had iced hojicha latte',
        songTitle: 'From The Start',
        songArtist: 'Laufey',
        location: const LocationAttachment(name: 'Cozy Cafe'),
        weatherId: 'cloudy',
      );

      expect(updated, isNotNull);
      expect(updated!.body, 'had iced hojicha latte');
      expect(updated.createdAt, reply.createdAt);
      expect(updated.isEdited, isTrue);
      expect(journal.getReplyById('e1', 'r1')?.body, 'had iced hojicha latte');
      expect(journal.itemsForAlbum('a1').first.body, 'had iced hojicha latte');
      expect(journal.mixtapeTracks.any((t) => t.title == 'From The Start'), isTrue);
      expect(
        journal.recentLocations.any((location) => location.name == 'Cozy Cafe'),
        isTrue,
      );
    });

    test('rejects editing replies on locked Time Capsule or empty content',
        () async {
      final now = DateTime.now();
      final lockedEntry = EntryModel(
        id: 'locked',
        body: 'secret future note',
        unlockAt: now.add(const Duration(days: 30)),
        createdAt: now,
        updatedAt: now,
      );
      final normalEntry = EntryModel(
        id: 'open',
        body: 'normal daet',
        createdAt: now,
        updatedAt: now,
      );
      final journal = JournalProvider(
        inMemoryOnly: true,
        initialEntries: [lockedEntry, normalEntry],
        initialReplies: {
          'locked': [
            EntryReply(
              id: 'r_locked',
              entryId: 'locked',
              body: 'sealed reply',
              createdAt: now,
            ),
          ],
          'open': [
            EntryReply(
              id: 'r_open',
              entryId: 'open',
              body: 'valid reply',
              createdAt: now,
            ),
          ],
        },
      );

      final lockedRes = await journal.updateReply(
        'locked',
        'r_locked',
        body: 'tampered',
      );
      expect(lockedRes, isNull);
      expect(journal.getReplyById('locked', 'r_locked')?.body, 'sealed reply');

      final emptyRes = await journal.updateReply('open', 'r_open', body: '   ');
      expect(emptyRes, isNull);
      expect(journal.getReplyById('open', 'r_open')?.body, 'valid reply');
    });
  });

  group('Part 30 — Edit reply UI toggle & UpdateChecker desktop safety', () {
    testWidgets('hides reply edit icon when allowEditDaets is OFF, edits when ON',
        (tester) async {
      final now = DateTime.now();
      final entry = EntryModel(
        id: 'e1',
        body: 'main daet post',
        createdAt: now.subtract(const Duration(minutes: 10)),
        updatedAt: now.subtract(const Duration(minutes: 10)),
      );
      final reply = EntryReply(
        id: 'r1',
        entryId: 'e1',
        body: 'typo in my reply',
        createdAt: now.subtract(const Duration(minutes: 2)),
      );
      final journal = JournalProvider(
        inMemoryOnly: true,
        initialEntries: [entry],
        initialReplies: {
          'e1': [reply],
        },
      );
      final settings = SettingsProvider();

      Widget buildApp() => MultiProvider(
        providers: [
          ChangeNotifierProvider<JournalProvider>.value(value: journal),
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ],
        child: const MaterialApp(
          home: TweetDetailScreen(entryId: 'e1'),
        ),
      );

      // Default OFF -> no edit icons shown (neither appbar nor reply card)
      await tester.pumpWidget(buildApp());
      expect(find.byIcon(Icons.edit_rounded), findsNothing);

      // Turn ON -> both main daet appbar edit icon & reply card edit icon appear
      await settings.setAllowEditDaets(true, persist: false);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.edit_rounded), findsNWidgets(2));

      // Tap reply edit icon inside DaetReplyCard (not the AppBar edit button)
      final replyEditBtn = find.descendant(
        of: find.byType(DaetReplyCard),
        matching: find.byIcon(Icons.edit_rounded),
      );
      expect(replyEditBtn, findsOneWidget);
      await tester.tap(replyEditBtn);
      await tester.pumpAndSettle();

      expect(find.text('edit reply'), findsOneWidget);

      // Update reply text and save inside EditReplySheet
      final sheetTextField = find.descendant(
        of: find.byType(EditReplySheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(sheetTextField, 'fixed my reply');
      final saveBtn = find.descendant(
        of: find.byType(EditReplySheet),
        matching: find.text('save'),
      );
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(journal.getReplyById('e1', 'r1')?.body, 'fixed my reply');
      expect(journal.getReplyById('e1', 'r1')?.isEdited, isTrue);
      expect(find.textContaining('· edited'), findsOneWidget);
    });

    test('UpdateChecker.currentPatchNumber is safe on non-Android hosts',
        () async {
      final patch = await UpdateChecker.currentPatchNumber();
      expect(patch, isNull);
    });
  });
}
