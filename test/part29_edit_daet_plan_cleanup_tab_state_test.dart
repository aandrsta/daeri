import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/router.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/features/habits/habits_screen.dart';
import 'package:daeri/features/health/plan_tab.dart';
import 'package:daeri/features/home/daet_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_db_helper.dart';

Widget _buildRouterApp({
  required SettingsProvider settings,
  required JournalProvider journal,
  String initialLocation = '/',
}) {
  final router = createAppRouter(initialLocation: initialLocation);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<JournalProvider>.value(value: journal),
      ChangeNotifierProvider(create: (_) => HabitProvider()),
      ChangeNotifierProvider(create: (_) => MediaProvider()),
      ChangeNotifierProvider(create: (_) => TodoProvider()),
      ChangeNotifierProvider(create: (_) => PlanEventProvider()),
      ChangeNotifierProvider(create: (_) => CycleProvider()),
      ChangeNotifierProvider(create: (_) => PlantProvider()),
      ChangeNotifierProvider(create: (_) => BadgeProvider()),
      ChangeNotifierProvider(create: (_) => RpgProvider()),
      ChangeNotifierProvider(create: (_) => CodexProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => HealthTagProvider()),
      ChangeNotifierProvider(create: (_) => RollcallProvider(inMemoryOnly: true)),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    initTestDatabase();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UpdateChecker.disableAutoCheckForTest = true;
  });

  testWidgets('profile keeps photo upload without an emoji badge', (tester) async {
    await tester.pumpWidget(_buildRouterApp(
      settings: SettingsProvider(),
      journal: JournalProvider(inMemoryOnly: true),
      initialLocation: '/profile/edit',
    ));
    await tester.pumpAndSettle();
    expect(find.text('edit profile'), findsOneWidget);
    expect(find.text('upload photo'), findsOneWidget);
    expect(find.text('profile emoji'), findsNothing);
  });

  group('Part 29 — Toggleable Edit Daet', () {
    test('SettingsProvider.allowEditDaets defaults to false and toggles cleanly', () async {
      final settings = SettingsProvider();
      expect(settings.allowEditDaets, isFalse);

      await settings.setAllowEditDaets(true, persist: false);
      expect(settings.allowEditDaets, isTrue);

      await settings.setAllowEditDaets(false, persist: false);
      expect(settings.allowEditDaets, isFalse);
    });

    test('EntryModel serializes edited_at and preserves updatedAt on non-edit copyWith', () {
      final created = DateTime(2026, 12, 10, 9, 30);
      final entry = EntryModel(
        id: 'e1',
        body: 'morning matcha',
        createdAt: created,
        updatedAt: created,
      );
      expect(entry.isEdited, isFalse);

      final liked = entry.copyWith(isLiked: true);
      expect(liked.isEdited, isFalse);
      expect(liked.updatedAt, created);

      final editedAt = DateTime(2026, 12, 10, 10, 0);
      final edited = entry.copyWith(
        body: 'iced oat matcha',
        editedAt: editedAt,
        updatedAt: editedAt,
      );
      expect(edited.isEdited, isTrue);
      expect(edited.toMap(), isNot(contains('mood_id')));

      final roundTripped = EntryModel.fromMap(edited.toMap());
      expect(roundTripped.isEdited, isTrue);
      expect(roundTripped.editedAt, editedAt);
      expect(roundTripped.body, 'iced oat matcha');
    });

    test('JournalProvider.updateEntry updates content, preserves metadata, and blocks locked capsules', () async {
      final created = DateTime(2026, 12, 1, 8, 0);
      final entry = EntryModel(
        id: 'e_open',
        body: 'original #cozy',
        tags: const ['cozy'],
        isPinned: true,
        isSaved: true,
        quotedEntryId: 'q_1',
        locationName: 'cafe',
        weatherId: 'sunny',
        songTitle: 'song a',
        songArtist: 'artist a',
        createdAt: created,
        updatedAt: created,
      );
      final locked = EntryModel(
        id: 'e_locked',
        body: 'secret future note',
        unlockAt: DateTime.now().add(const Duration(days: 30)),
        createdAt: created,
        updatedAt: created,
      );
      final journal = JournalProvider(
        inMemoryOnly: true,
        initialEntries: [entry, locked],
      );

      final updated = await journal.updateEntry(
        'e_open',
        'revised #matcha',
        tags: const ['matcha'],
        location: null,
        weatherId: null,
      );
      expect(updated, isNotNull);
      expect(updated!.body, 'revised #matcha');
      expect(updated.tags, ['matcha']);
      expect(updated.toMap(), isNot(contains('mood_id')));
      expect(updated.location, isNull);
      expect(updated.weatherId, isNull);
      expect(updated.songTitle, isNull);
      expect(updated.isEdited, isTrue);
      expect(updated.createdAt, created);
      expect(updated.isPinned, isTrue);
      expect(updated.isSaved, isTrue);
      expect(updated.quotedEntryId, 'q_1');

      final lockedResult = await journal.updateEntry(
        'e_locked',
        'tampered body',
      );
      expect(lockedResult, isNull);
      expect(journal.getEntryById('e_locked')!.body, 'secret future note');
    });

    testWidgets(
      'HomeScreen hides edit icon when toggle is OFF and enables full edit flow when ON',
      (tester) async {
        final created = DateTime.now().subtract(const Duration(hours: 2));
        final openEntry = EntryModel(
          id: 'open_1',
          body: 'hello world',
          createdAt: created,
          updatedAt: created,
        );
        final lockedEntry = EntryModel(
          id: 'locked_1',
          body: 'future letter',
          unlockAt: DateTime.now().add(const Duration(days: 14)),
          createdAt: created.subtract(const Duration(minutes: 5)),
          updatedAt: created.subtract(const Duration(minutes: 5)),
        );
        final settings = SettingsProvider();
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [openEntry, lockedEntry],
        );

        await tester.pumpWidget(
          _buildRouterApp(settings: settings, journal: journal),
        );
        await tester.pumpAndSettle();

        // Default OFF: edit button must be hidden.
        expect(find.byIcon(Icons.edit_rounded), findsNothing);

        // Turn toggle ON: edit button appears only for the unlocked entry.
        await settings.setAllowEditDaets(true, persist: false);
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.edit_rounded), findsOneWidget);

        // Tap edit -> opens ComposeScreen in edit mode with pre-filled body.
        await tester.tap(find.byIcon(Icons.edit_rounded));
        await tester.pumpAndSettle();
        expect(find.text('edit daets'), findsOneWidget);
        expect(find.text('save'), findsOneWidget);
        expect(find.text('hello world'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'hello edited world');
        await tester.pumpAndSettle();
        await tester.tap(find.text('save'));
        await tester.pumpAndSettle();

        expect(journal.getEntryById('open_1')!.body, 'hello edited world');
        expect(journal.getEntryById('open_1')!.isEdited, isTrue);
        expect(find.textContaining('· edited'), findsOneWidget);
      },
    );

    testWidgets(
      'TweetDetailScreen shows edit button only when allowEditDaets is ON',
      (tester) async {
        final created = DateTime(2026, 12, 16, 14, 0);
        final entry = EntryModel(
          id: 'detail_1',
          body: 'cozy afternoon',
          editedAt: DateTime(2026, 12, 16, 15, 0),
          createdAt: created,
          updatedAt: DateTime(2026, 12, 16, 15, 0),
        );
        final settings = SettingsProvider();
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [entry],
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<SettingsProvider>.value(value: settings),
              ChangeNotifierProvider<JournalProvider>.value(value: journal),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: TweetDetailScreen(entryId: entry.id),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('edit daets'), findsNothing);
        expect(find.textContaining('· edited'), findsOneWidget);

        await settings.setAllowEditDaets(true, persist: false);
        await tester.pumpAndSettle();

        expect(find.byTooltip('edit daets'), findsOneWidget);
      },
    );
  });

  group('Part 29 — Plan Calendar Cycle Overlay Removal', () {
    testWidgets(
      'PlanTab renders clean calendar without cycle toggle pill or period/fertile legend bars',
      (tester) async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => TodoProvider()),
              ChangeNotifierProvider(create: (_) => PlanEventProvider()),
              ChangeNotifierProvider(create: (_) => CycleProvider()),
              ChangeNotifierProvider(create: (_) => HealthTagProvider()),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: PlanTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('event'), findsOneWidget);
        expect(find.text('task'), findsOneWidget);
        expect(find.text('cycle'), findsNothing);
        expect(find.text('period'), findsNothing);
        expect(find.text('fertile'), findsNothing);
      },
    );
  });

  group('Part 29 — Tab View Preservation Across Navigation', () {
    testWidgets(
      'switching Home -> Health (Habits) -> Profile -> Health keeps Habits tab open',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        final semantics = tester.ensureSemantics();
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        try {

        final settings = SettingsProvider();
        final journal = JournalProvider(inMemoryOnly: true);

        await tester.pumpWidget(
          _buildRouterApp(settings: settings, journal: journal),
        );
        await tester.pumpAndSettle();

        // Switch Home -> Health
        await tester.tap(find.bySemanticsLabel('health'));
        await tester.pumpAndSettle();
        expect(find.byType(PlanTab), findsOneWidget);

        // Switch sub-tab Plan -> Habits inside Health
        await tester.tap(find.text('habits'));
        await tester.pumpAndSettle();
        expect(find.byType(HabitsScreen), findsOneWidget);

        // Switch Health -> Profile
        await tester.tap(find.bySemanticsLabel('profile'));
        await tester.pumpAndSettle();

        // Switch Profile -> Health: Habits must still be active!
        await tester.tap(find.bySemanticsLabel('health'));
        await tester.pumpAndSettle();
        expect(find.byType(HabitsScreen), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'switching Home (saved filter) -> Profile -> Home preserves saved filter state',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        final semantics = tester.ensureSemantics();
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        try {

        final created = DateTime.now().subtract(const Duration(hours: 1));
        final settings = SettingsProvider();
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [
            EntryModel(
              id: 'unsaved_1',
              body: 'regular unsaved daet',
              isSaved: false,
              createdAt: created,
              updatedAt: created,
            ),
            EntryModel(
              id: 'saved_1',
              body: 'cherished saved daet',
              isSaved: true,
              createdAt: created.subtract(const Duration(minutes: 10)),
              updatedAt: created.subtract(const Duration(minutes: 10)),
            ),
          ],
        );

        await tester.pumpWidget(
          _buildRouterApp(settings: settings, journal: journal),
        );
        await tester.pumpAndSettle();

        expect(find.text('regular unsaved daet'), findsOneWidget);
        expect(find.text('cherished saved daet'), findsOneWidget);

        // Select 'saved' segment in Home (first match is the top segment tab).
        await tester.tap(find.text('saved').first);
        await tester.pumpAndSettle();
        expect(find.text('regular unsaved daet'), findsNothing);
        expect(find.text('cherished saved daet'), findsOneWidget);

        // Switch Home -> Profile -> Home
        await tester.tap(find.bySemanticsLabel('profile'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('home'));
        await tester.pumpAndSettle();

        // Saved view must still be active
        expect(find.text('regular unsaved daet'), findsNothing);
        expect(find.text('cherished saved daet'), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      },
    );
  });
}
