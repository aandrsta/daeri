import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/router.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/core/widgets/tweet_card.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/health/health_screen.dart';
import 'package:daeri/features/health/plan_tab.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/media/media_screen.dart';
import 'package:daeri/features/profile/profile_screen.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _StageFiveRpg extends RpgProvider {
  @override
  bool isWeeklyStageCleared(int stage) => stage < 5;
}

class _FakeHabitProvider extends HabitProvider {
  @override
  Future<void> loadHabits() async {}
}

class _FakeMediaProvider extends MediaProvider {
  @override
  Future<void> loadMedia() async {}
}

class _FakeTodoProvider extends TodoProvider {
  _FakeTodoProvider(this._seeded);
  final List<TodoModel> _seeded;

  @override
  List<TodoModel> get todos => _seeded;

  @override
  List<TodoModel> get pendingTodos =>
      _seeded.where((t) => !t.isDone).toList();

  @override
  List<TodoModel> get completedTodos =>
      _seeded.where((t) => t.isDone).toList();

  @override
  List<TodoModel> get unscheduledTodos =>
      pendingTodos.where((t) => t.dueDate == null).toList();

  @override
  List<TodoModel> todosForDate(DateTime date) => const [];

  @override
  Future<void> loadTodos() async {}
}

Widget _buildTestApp({
  required GoRouter router,
  JournalProvider? journal,
  TodoProvider? todos,
  RpgProvider? rpg,
}) {
  final defaultEntries = List.generate(
    25,
    (i) {
      final ts = DateTime(2026, 12, 9).subtract(Duration(hours: i));
      return EntryModel(
        id: 'entry_$i',
        body: 'journal entry number $i with enough text to scroll smoothly',
        createdAt: ts,
        updatedAt: ts,
      );
    },
  );
  final defaultTodos = List.generate(
    25,
    (i) => TodoModel(
      id: 'todo_$i',
      title: 'task item ${String.fromCharCode(65 + (i % 26))} $i',
      priority: i.isEven ? 1 : 0,
      createdAt: DateTime(2026, 12, 9).subtract(Duration(minutes: i)),
    ),
  );

  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider<JournalProvider>(
        create: (_) =>
            journal ??
            JournalProvider(
              inMemoryOnly: true,
              initialEntries: defaultEntries,
            ),
      ),
      ChangeNotifierProvider<HabitProvider>(
        create: (_) => _FakeHabitProvider(),
      ),
      ChangeNotifierProvider<MediaProvider>(
        create: (_) => _FakeMediaProvider(),
      ),
      ChangeNotifierProvider<TodoProvider>(
        create: (_) => todos ?? _FakeTodoProvider(defaultTodos),
      ),
      ChangeNotifierProvider(create: (_) => PlanEventProvider()),
      ChangeNotifierProvider(create: (_) => CycleProvider()),
      ChangeNotifierProvider(create: (_) => PlantProvider()),
      ChangeNotifierProvider(
        create: (_) => BadgeProvider(
          loadBadges: () async => const [],
          insertBadge: (_) async {},
          updatePin: (_, _) async {},
        ),
      ),
      ChangeNotifierProvider<RpgProvider>(create: (_) => rpg ?? RpgProvider()),
      ChangeNotifierProvider(create: (_) => CodexProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => HealthTagProvider()),
    ],
    child: MaterialApp.router(
      theme: AppTheme.light,
      routerConfig: router,
    ),
  );
}

void main() {
  setUp(() {
    UpdateChecker.disableAutoCheckForTest = true;
  });

  group('Navigation & Tab State Preservation', () {
    testWidgets('quest shows the full final stage above navigation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1236, 2600);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(bottom: 72);
      addTearDown(tester.view.reset);

      final router = createAppRouter()..go('/quest');
      await tester.pumpWidget(
        _buildTestApp(router: router, rpg: _StageFiveRpg()),
      );
      await tester.pumpAndSettle();
      final list = find.byKey(const PageStorageKey('quest_list'));
      final stage = find.textContaining('stage 5:');
      await tester.scrollUntilVisible(
        stage,
        300,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
      );
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();

      final card = find.ancestor(
        of: stage,
        matching: find.byType(PixelBox),
      );
      final barTop = tester.getTopLeft(find.byType(DaeriIosTabBar)).dy;
      expect(tester.getBottomRight(card).dy, lessThan(barTop));
      expect(
        tester.getTopLeft(card).dy,
        greaterThanOrEqualTo(tester.getTopLeft(list).dy),
      );
      final fight = find.descendant(of: card, matching: find.text('fight'));
      expect(fight.hitTestable(), findsOneWidget);
    });

    testWidgets('add buttons stay tappable above the bottom bar', (tester) async {
      tester.view.physicalSize = const Size(1236, 2600);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(bottom: 72);
      addTearDown(tester.view.reset);

      final router = createAppRouter();
      await tester.pumpWidget(_buildTestApp(router: router));
      await tester.pumpAndSettle();

      final homeButton = tester.getRect(find.byType(DaeriFloatingAddButton));
      void checkButton(String screen) {
        final button = find.byType(DaeriFloatingAddButton);
        final bar = find.byType(DaeriIosTabBar);
        expect(tester.getRect(button), homeButton, reason: screen);
        expect(
          tester.getBottomRight(button).dy,
          lessThanOrEqualTo(tester.getTopLeft(bar).dy),
          reason: screen,
        );
        expect(button.hitTestable(), findsOneWidget, reason: screen);
      }

      checkButton('home');
      final feed = find.byKey(const PageStorageKey('home_feed_all'));
      final list = find.descendant(of: feed, matching: find.byType(Scrollable));
      final position = tester.state<ScrollableState>(list).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.drag(feed, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomRight(find.byType(TweetCard).last).dy,
        lessThan(homeButton.top),
      );
      router.go('/health');
      await tester.pumpAndSettle();
      checkButton('plan');
      for (final section in ['habits', 'cycle']) {
        await tester.tap(find.text(section).first);
        await tester.pumpAndSettle();
        checkButton(section);
      }
      router.go('/media');
      await tester.pumpAndSettle();
      checkButton('media');
    });

    testWidgets('sliding the feed filter and sorting media keep the tab', (
      tester,
    ) async {
      final router = createAppRouter();
      await tester.pumpWidget(_buildTestApp(router: router));
      await tester.pumpAndSettle();

      final all = tester.getCenter(find.text('all'));
      final saved = tester.getCenter(find.text('saved'));
      await tester.timedDragFrom(
        all,
        saved - all,
        const Duration(milliseconds: 450),
      );
      await tester.pumpAndSettle();
      expect(find.text('nothing here yet'), findsOneWidget);
      final bar = tester.widget<DaeriIosTabBar>(find.byType(DaeriIosTabBar));
      expect(bar.selectedIndex, 0);

      router.go('/media');
      await tester.pumpAndSettle();
      await tester.tap(find.text('reads'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('sort diary'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActionSheet), findsOneWidget);
      expect(find.text('read at'), findsOneWidget);
      await tester.tap(find.text('highest rated'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('sort diary'));
      await tester.pumpAndSettle();
      final selected = find.ancestor(
        of: find.text('highest rated'),
        matching: find.byType(CupertinoActionSheetAction),
      );
      expect(
        find.descendant(
          of: selected,
          matching: find.byIcon(CupertinoIcons.check_mark),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoActionSheet), findsNothing);
    });

    testWidgets('swiping horizontally switches to the adjacent tab', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1236, 2600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final router = createAppRouter();
      await tester.pumpWidget(_buildTestApp(router: router));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(HomeScreen), const Offset(-500, 0));
      await tester.pumpAndSettle();
      final selectedAfterLeftSwipe = tester
          .widget<DaeriIosTabBar>(find.byType(DaeriIosTabBar))
          .selectedIndex;
      expect(selectedAfterLeftSwipe, 1);

      await tester.drag(find.byType(HealthScreen), const Offset(500, 0));
      await tester.pumpAndSettle();
      final selectedAfterRightSwipe = tester
          .widget<DaeriIosTabBar>(find.byType(DaeriIosTabBar))
          .selectedIndex;
      expect(selectedAfterRightSwipe, 0);
    });

    testWidgets(
      'switching bottom tabs preserves widget State instances, dropdown selections, and scroll offsets',
      (tester) async {
        tester.view.physicalSize = const Size(1236, 2600);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);
        final semantics = tester.ensureSemantics();
        try {

        final router = createAppRouter();
        await tester.pumpWidget(_buildTestApp(router: router));
        await tester.pumpAndSettle();

        // 1. Capture HomeScreen State & scroll down on Home feed
        final homeStateBefore = tester.state(find.byType(HomeScreen));
        final homeScrollable = find.descendant(
          of: find.byKey(const PageStorageKey('home_feed_all')),
          matching: find.byType(Scrollable),
        );
        final homeScrollState = tester.state<ScrollableState>(homeScrollable);
        homeScrollState.position.jumpTo(420.0);
        await tester.pumpAndSettle();
        expect(homeScrollState.position.pixels, closeTo(420.0, 1.0));

        // 2. Navigate to Health tab via bottom DaeriIosTabBar
        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('health'),
          ),
        );
        await tester.pumpAndSettle();

        final healthStateBefore = tester.state(find.byType(HealthScreen));
        final planStateBefore = tester.state(find.byType(PlanTab));

        // Switch PlanTab to 'tasks' mode and change sort dropdown to 'a-z'
        await tester.tap(find.text('tasks'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('sort: priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('sort: priority'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('sort: a-z').last);
        await tester.pumpAndSettle();
        expect(find.text('sort: az'), findsOneWidget);

        // Scroll Plan tasks list down (the vertical ListView is the first Scrollable)
        final planTasksScrollable = find
            .descendant(
              of: find.byKey(const PageStorageKey('plan_tasks_list')),
              matching: find.byType(Scrollable),
            )
            .first;
        final planTasksScrollState = tester.state<ScrollableState>(
          planTasksScrollable,
        );
        expect(planTasksScrollState.widget.axisDirection, AxisDirection.down);
        planTasksScrollState.position.jumpTo(350.0);
        await tester.pumpAndSettle();
        expect(planTasksScrollState.position.pixels, closeTo(350.0, 1.0));

        // 3. Switch Health Hub sub-tab to 'habits', then back to 'plan'
        await tester.tap(find.text('habits'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('plan'));
        await tester.pumpAndSettle();

        // PlanTab was NOT disposed; scroll offset is still 350.0 (top bar scrolled off)
        expect(identical(tester.state(find.byType(PlanTab)), planStateBefore), isTrue);
        expect(
          tester
              .state<ScrollableState>(planTasksScrollable)
              .position
              .pixels,
          closeTo(350.0, 1.0),
        );
        // Scroll back to top to confirm sort dropdown remained 'az', then scroll down again
        tester.state<ScrollableState>(planTasksScrollable).position.jumpTo(0.0);
        await tester.pumpAndSettle();
        expect(find.text('sort: az'), findsOneWidget);
        tester.state<ScrollableState>(planTasksScrollable).position.jumpTo(350.0);
        await tester.pumpAndSettle();

        // 4. Switch across Quest -> Media -> Profile tabs
        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('quest'),
          ),
        );
        await tester.pumpAndSettle();
        final questStateBefore = tester.state(find.byType(QuestScreen));
        await tester.tap(find.text('forge'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('media'),
          ),
        );
        await tester.pumpAndSettle();
        final mediaStateBefore = tester.state(find.byType(AnimeScreen));
        await tester.tap(find.text('reads'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('profile'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProfileScreen), findsOneWidget);

        // 5. Return to Health tab: State, mode, dropdown, and scroll preserved
        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('health'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          identical(tester.state(find.byType(HealthScreen)), healthStateBefore),
          isTrue,
        );
        expect(
          identical(tester.state(find.byType(PlanTab)), planStateBefore),
          isTrue,
        );
        expect(
          tester
              .state<ScrollableState>(planTasksScrollable)
              .position
              .pixels,
          closeTo(350.0, 1.0),
        );
        tester.state<ScrollableState>(planTasksScrollable).position.jumpTo(0.0);
        await tester.pumpAndSettle();
        expect(find.text('sort: az'), findsOneWidget);

        // 6. Verify Quest & Media kept their State instances too (skipOffstage: false)
        expect(
          identical(
            tester.state(find.byType(QuestScreen, skipOffstage: false)),
            questStateBefore,
          ),
          isTrue,
        );
        expect(
          identical(
            tester.state(find.byType(AnimeScreen, skipOffstage: false)),
            mediaStateBefore,
          ),
          isTrue,
        );

        // 7. Return to Home tab: State and scroll offset preserved
        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('home'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          identical(tester.state(find.byType(HomeScreen)), homeStateBefore),
          isTrue,
        );
        expect(
          tester.state<ScrollableState>(homeScrollable).position.pixels,
          closeTo(420.0, 1.0),
        );

        // 8. Re-tapping active Home tab scrolls smoothly back to top
        await tester.tap(
          find.descendant(
            of: find.byType(DaeriIosTabBar),
            matching: find.bySemanticsLabel('home'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.state<ScrollableState>(homeScrollable).position.pixels,
          closeTo(0.0, 1.0),
        );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'pushing full-page routes and popping back preserves shell tab state, and go("/quest") switches branch',
      (tester) async {
        tester.view.physicalSize = const Size(1236, 2600);
        tester.view.devicePixelRatio = 3.0;
        addTearDown(tester.view.reset);

        final router = createAppRouter();
        await tester.pumpWidget(_buildTestApp(router: router));
        await tester.pumpAndSettle();

        // Scroll Home feed
        final homeScrollable = find.descendant(
          of: find.byKey(const PageStorageKey('home_feed_all')),
          matching: find.byType(Scrollable),
        );
        tester.state<ScrollableState>(homeScrollable).position.jumpTo(300.0);
        await tester.pumpAndSettle();

        // Open compose through the same button used in the app.
        await tester.tap(find.byTooltip('new journal tweet'));
        await tester.pumpAndSettle();
        expect(router.state.uri.path, '/compose');
        expect(find.byType(DaeriIosTabBar), findsNothing);

        // Pop back -> Home scroll position is still preserved
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(DaeriIosTabBar), findsOneWidget);
        expect(
          tester.state<ScrollableState>(homeScrollable).position.pixels,
          closeTo(300.0, 1.0),
        );

        // Deep-link via router.go('/quest') switches StatefulShellRoute branch
        router.go('/quest');
        await tester.pumpAndSettle();
        final navBar = tester.widget<DaeriIosTabBar>(find.byType(DaeriIosTabBar));
        expect(navBar.selectedIndex, 2);
        expect(find.byType(QuestScreen), findsOneWidget);
      },
    );
  });
}
