import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/daet_link_parser.dart';
import 'package:daeri/core/widgets/tweet_card.dart';
import 'package:daeri/features/compose/compose_screen.dart';
import 'package:daeri/features/home/daet_albums_screen.dart';
import 'package:daeri/features/home/daet_detail_screen.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/media/media_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithProviders(
  Widget child, {
  JournalProvider? journal,
  SettingsProvider? settings,
  RollcallProvider? rollcall,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<JournalProvider>.value(
        value: journal ?? JournalProvider(inMemoryOnly: true),
      ),
      ChangeNotifierProvider<SettingsProvider>.value(
        value: settings ?? SettingsProvider(),
      ),
      if (rollcall != null)
        ChangeNotifierProvider<RollcallProvider>.value(value: rollcall),
    ],
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Part 25 — DaetLinkParser', () {
    test('formats, extracts unique ids, strips, and removes links cleanly', () {
      final linkA = DaetLinkParser.format('abc-123');
      final linkB = DaetLinkParser.format('xyz_789');
      expect(linkA, 'daeri://daets/abc-123');

      final raw = 'remember this moment $linkA\nand also $linkB\n$linkA';
      expect(DaetLinkParser.hasLinks(raw), isTrue);
      expect(DaetLinkParser.extractIds(raw), ['abc-123', 'xyz_789']);

      final stripped = DaetLinkParser.stripLinks(raw);
      expect(stripped, 'remember this moment\nand also');

      final removedA = DaetLinkParser.removeLink(raw, 'abc-123');
      expect(DaetLinkParser.extractIds(removedA), ['xyz_789']);

      expect(DaetLinkParser.stripLinks(linkA), isEmpty);
    });
  });

  group('Part 25 — RPG Gear Set Effect Completeness', () {
    test('every GearTemplate has a valid setId registered in kGearSets', () {
      final validSetIds = {for (final s in kGearSets) s.id};
      for (final template in kGearTemplates) {
        expect(
          template.setId,
          isNotNull,
          reason: '${template.templateId} must have a setId',
        );
        expect(
          validSetIds.contains(template.setId),
          isTrue,
          reason:
              '${template.templateId} has unknown setId "${template.setId}"',
        );
      }
    });

    test(
      'honeycomb_bow belongs to honey set and every set covers all 4 slots',
      () {
        expect(findGearTemplate('honeycomb_bow')?.setId, 'honey');
        expect(findGearTemplate('paper_crane')?.setId, 'cloud');
        expect(findGearTemplate('lavender_lantern')?.setId, 'lunar');
        expect(findGearTemplate('crystal_dagger')?.setId, 'starlight');
        expect(findGearTemplate('cozy_cardigan')?.setId, 'honey');
        expect(findGearTemplate('velvet_cape')?.setId, 'lunar');
        expect(findGearTemplate('aurora_brooch')?.setId, 'starlight');
        expect(findGearTemplate('mochi_bunny')?.setId, 'cloud');
        expect(findGearTemplate('sleepy_kitten')?.setId, 'lunar');
        expect(findGearTemplate('strawberry_frog')?.setId, 'matcha');

        for (final setDef in kGearSets) {
          for (final slot in GearSlot.values) {
            final count = kGearTemplates
                .where((t) => t.setId == setDef.id && t.slot == slot)
                .length;
            expect(
              count,
              greaterThan(0),
              reason: 'set "${setDef.id}" is missing slot ${slot.name}',
            );
          }
        }
      },
    );
  });

  group('Part 25 — Typography Parity', () {
    test(
      'AppTextStyles.daetBody inherits the selected font in bold with DaeriEmoji fallback',
      () {
        expect(AppTextStyles.daetBody.fontFamily, isNull);
        expect(AppTextStyles.daetBody.fontWeight, FontWeight.w700);
        expect(
          AppTextStyles.daetBody.fontFamilyFallback,
          contains('DaeriEmoji'),
        );
      },
    );

    testWidgets(
      'ComposeScreen and TweetDetailScreen reply input use bold daetBody',
      (tester) async {
        final entry = EntryModel(
          id: 'e1',
          body: 'hello world',
          createdAt: DateTime(2026, 12, 13, 10, 0),
          updatedAt: DateTime(2026, 12, 13, 10, 0),
        );
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [entry],
        );

        await tester.pumpWidget(
          _wrapWithProviders(const ComposeScreen(), journal: journal),
        );
        await tester.pumpAndSettle();

        final composeField = tester.widget<TextField>(find.byType(TextField));
        expect(composeField.style?.fontWeight, FontWeight.w700);

        await tester.pumpWidget(
          _wrapWithProviders(
            const TweetDetailScreen(entryId: 'e1'),
            journal: journal,
          ),
        );
        await tester.pumpAndSettle();

        final replyField = tester.widget<TextField>(find.byType(TextField));
        expect(replyField.style?.fontWeight, FontWeight.w700);
      },
    );
  });

  group('Part 25 — Home Filter Pill Redesign & AppBar Declutter', () {
    testWidgets(
      'removes calendar button from AppBar and moves date pill into filter tray',
      (tester) async {
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [
            EntryModel(
              id: 'e_photo',
              body: 'cozy matcha afternoon',
              createdAt: DateTime(2026, 12, 13, 12, 0),
              updatedAt: DateTime(2026, 12, 13, 12, 0),
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithProviders(const HomeScreen(), journal: journal),
        );
        await tester.pumpAndSettle();

        // Calendar icon button should no longer clutter the AppBar.
        expect(find.byTooltip('jump to date'), findsNothing);
        expect(find.byTooltip('random throwback'), findsNothing);
        expect(find.byTooltip('scrapbook albums').hitTestable(), findsOneWidget);
        expect(find.byTooltip('weekly rollcall').hitTestable(), findsOneWidget);
        expect(
          find.descendant(
            of: find.byTooltip('scrapbook albums'),
            matching: find.byIcon(Icons.sticky_note_2_outlined),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byTooltip('weekly rollcall'),
            matching: find.byIcon(Icons.photo_library_outlined),
          ),
          findsOneWidget,
        );
        expect(find.byTooltip('filter feed'), findsOneWidget);

        // Verify that the remaining media filters still work.
        await tester.tap(find.byTooltip('filter feed'));
        await tester.pumpAndSettle();

        expect(find.text('date'), findsOneWidget);
        expect(find.text('any mood'), findsNothing);
        expect(find.text('cozy'), findsNothing);
        await tester.tap(find.text('media'));
        await tester.pumpAndSettle();

        expect(find.text('1'), findsOneWidget);
        expect(find.text('clear all'), findsOneWidget);

        await tester.tap(find.text('clear all'));
        await tester.pumpAndSettle();

        expect(find.text('clear all'), findsNothing);
      },
    );
  });

  group('Part 25 — Long-Press Save Copies Link & Embed Renders Cleanly', () {
    testWidgets(
      'long-press on save triggers onCopyLink and embedded link hides raw URL',
      (tester) async {
        var copied = false;
        final target = EntryModel(
          id: 'target_99',
          body: 'sunset walk by the lake',
          createdAt: DateTime(2026, 12, 10, 17, 30),
          updatedAt: DateTime(2026, 12, 10, 17, 30),
        );
        final sealed = EntryModel(
          id: 'capsule_1',
          body: 'secret future letter',
          unlockAt: DateTime.now().add(const Duration(days: 30)),
          createdAt: DateTime(2026, 12, 11, 9, 0),
          updatedAt: DateTime(2026, 12, 11, 9, 0),
        );
        final parent = EntryModel(
          id: 'parent_1',
          body:
              'thinking back to this\n${DaetLinkParser.format(target.id)}\n${DaetLinkParser.format(sealed.id)}',
          createdAt: DateTime(2026, 12, 13, 14, 0),
          updatedAt: DateTime(2026, 12, 13, 14, 0),
        );

        final lookup = {target.id: target, sealed.id: sealed};

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: TweetCard(
                  entry: parent,
                  displayName: 'dinn',
                  nickname: '@dinn',
                  onReply: () {},
                  onRetweet: () {},
                  onSave: () {},
                  onCopyLink: () => copied = true,
                  resolveLinkedEntry: (id) => lookup[id],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Raw scheme URL is stripped from rendered body, embedded preview shows target text.
        expect(find.textContaining('daeri://daets/'), findsNothing);
        expect(find.text('sunset walk by the lake'), findsOneWidget);
        // Sealed time capsule never leaks its body inside linked preview.
        expect(find.text('secret future letter'), findsNothing);
        expect(find.textContaining('sealed time capsule'), findsOneWidget);

        await tester.longPress(find.text('save'));
        await tester.pumpAndSettle();
        expect(copied, isTrue);
      },
    );
  });

  group('Part 25 — Scrapbook Picker Hold-to-Preview', () {
    testWidgets(
      'holding a daets in scrapbook picker opens preview modal and allows adding',
      (tester) async {
        final longBody =
            'this is a full detailed memory from our cozy weekend trip with matcha cake and rain outside the cafe window';
        final album = DaetAlbum(
          id: 'alb_1',
          title: 'weekend diary',
          color: AppColors.dustyRose.toARGB32(),
          createdAt: DateTime(2026, 12, 1),
        );
        final entry = EntryModel(
          id: 'daet_1',
          body: longBody,
          createdAt: DateTime(2026, 12, 12, 16, 45),
          updatedAt: DateTime(2026, 12, 12, 16, 45),
        );
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [entry],
          initialAlbums: [album],
        );

        await tester.pumpWidget(
          _wrapWithProviders(
            const DaetAlbumDetailScreen(albumId: 'alb_1'),
            journal: journal,
          ),
        );
        await tester.pumpAndSettle();

        // Open the add-daets picker
        await tester.tap(find.byTooltip('add daets'));
        await tester.pumpAndSettle();

        expect(
          find.text('tap to add · hold any daets to preview'),
          findsOneWidget,
        );

        // Hold the daets item to open the preview dialog
        await tester.longPress(find.textContaining('this is a full detailed'));
        await tester.pumpAndSettle();

        expect(find.text('daets preview'), findsOneWidget);
        expect(find.text('add to album'), findsOneWidget);

        // Add directly from preview dialog
        await tester.tap(find.text('add to album'));
        await tester.pumpAndSettle();

        expect(journal.isEntryInAlbum('alb_1', 'daet_1'), isTrue);
        expect(find.text('remove from album'), findsOneWidget);
      },
    );
  });

  group('Part 25 — Media Review Quick +1 Preserves Order', () {
    testWidgets(
      'tapping +1 ep keeps item order stable instead of jumping to #1',
      (tester) async {
        final newer = MediaEntry(
          id: 'm_new',
          title: 'frieren',
          type: 'anime',
          status: 'watching',
          progress: 2,
          total: 28,
          createdAt: DateTime(2026, 12, 12, 10, 0),
          updatedAt: DateTime(2026, 12, 12, 10, 0),
        );
        final older = MediaEntry(
          id: 'm_old',
          title: 'violet evergarden',
          type: 'anime',
          status: 'watching',
          progress: 4,
          total: 13,
          createdAt: DateTime(2026, 12, 10, 10, 0),
          updatedAt: DateTime(2026, 12, 10, 10, 0),
        );
        final media = MediaProvider(
          inMemoryOnly: true,
          initialItems: [newer, older],
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<MediaProvider>.value(value: media),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const AnimeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially newer ('frieren') is first (left/top), older ('violet evergarden') is second
        expect(media.items.map((m) => m.id).toList(), ['m_new', 'm_old']);
        final newPosBefore = tester.getTopLeft(find.text('frieren'));
        final oldPosBefore = tester.getTopLeft(find.text('violet evergarden'));
        expect(newPosBefore.dx <= oldPosBefore.dx, isTrue);

        // Step +1 on the second/older item
        await media.stepProgress('m_old', 1);
        await tester.pumpAndSettle();

        // Progress incremented, order unchanged (did not jump to #1)
        expect(media.items.map((m) => m.id).toList(), ['m_new', 'm_old']);
        expect(media.items[1].progress, 5);
        final newPosAfter = tester.getTopLeft(find.text('frieren'));
        final oldPosAfter = tester.getTopLeft(find.text('violet evergarden'));
        expect(newPosAfter, newPosBefore);
        expect(oldPosAfter, oldPosBefore);
      },
    );
  });
}
