import 'dart:ui' show PointerDeviceKind;

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/router.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/core/widgets/desktop_nav_sidebar.dart';
import 'package:daeri/core/widgets/desktop_title_bar.dart';
import 'package:daeri/features/compose/compose_screen.dart';
import 'package:daeri/features/health/health_screen.dart';
import 'package:daeri/features/quest/quest_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _NoopHabitProvider extends HabitProvider {
  @override
  Future<void> loadHabits() async {}
}

class _NoopMediaProvider extends MediaProvider {
  @override
  Future<void> loadMedia() async {}
}

class _NoopTodoProvider extends TodoProvider {
  @override
  Future<void> loadTodos() async {}
}

Widget _buildAdaptiveTestApp(GoRouter router) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(
        create: (_) => JournalProvider(inMemoryOnly: true),
      ),
      ChangeNotifierProvider<HabitProvider>(
        create: (_) => _NoopHabitProvider(),
      ),
      ChangeNotifierProvider<MediaProvider>(
        create: (_) => _NoopMediaProvider(),
      ),
      ChangeNotifierProvider<TodoProvider>(create: (_) => _NoopTodoProvider()),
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
      ChangeNotifierProvider(create: (_) => RpgProvider()),
      ChangeNotifierProvider(create: (_) => CodexProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => HealthTagProvider()),
      ChangeNotifierProvider(create: (_) => RollcallProvider()),
    ],
    child: MaterialApp.router(
      scrollBehavior: const DaeriScrollBehavior(),
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => ResponsiveViewport(
        scaleFactor: UiScalePreset.cozy.factor,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

void main() {
  setUp(() {
    UpdateChecker.disableAutoCheckForTest = true;
  });

  group('Desktop Phase 2 — ResponsiveViewport & ScrollBehavior', () {
    testWidgets(
      'renders 1:1 on desktop widths (>= 720dp) without FittedBox scaling',
      (tester) async {
        MediaQueryData? captured;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(1280, 800),
              devicePixelRatio: 1.5,
              textScaler: TextScaler.linear(1.4),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ResponsiveViewport(
                scaleFactor: UiScalePreset.cozy.factor,
                child: Builder(
                  builder: (context) {
                    captured = MediaQuery.of(context);
                    return const SizedBox.expand();
                  },
                ),
              ),
            ),
          ),
        );

        expect(captured, isNotNull);
        expect(captured!.size.width, closeTo(1280.0, 0.01));
        expect(captured!.size.height, closeTo(800.0, 0.01));
        expect(captured!.devicePixelRatio, closeTo(1.5, 0.01));
        expect(captured!.textScaler.scale(14.0), closeTo(14.0, 0.001));
      },
    );

    test('DaeriScrollBehavior enables mouse and trackpad dragging', () {
      const behavior = DaeriScrollBehavior();
      expect(behavior.dragDevices, contains(PointerDeviceKind.mouse));
      expect(behavior.dragDevices, contains(PointerDeviceKind.trackpad));
      expect(behavior.dragDevices, contains(PointerDeviceKind.touch));
    });
  });

  group('Desktop Phase 2 — Adaptive Shell & Keyboard Shortcuts', () {
    testWidgets(
      'shows expanded DesktopNavSidebar on wide desktop (1200x800) and switches tabs via sidebar & shortcuts',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = createAppRouter();
        await tester.pumpWidget(_buildAdaptiveTestApp(router));
        await tester.pumpAndSettle();

        // Wide desktop uses DesktopNavSidebar instead of mobile NavigationBar
        expect(find.byType(DesktopNavSidebar), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(find.text('new daets'), findsOneWidget);

        // Tap 'health' in sidebar
        await tester.tap(
          find.descendant(
            of: find.byType(DesktopNavSidebar),
            matching: find.text('health'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HealthScreen), findsOneWidget);

        // Switch to Quest via Ctrl+3
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.digit3);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.digit3);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(QuestScreen), findsOneWidget);

        // Open Compose via Ctrl+N
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.keyN);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.keyN);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byType(ComposeScreen), findsOneWidget);
      },
    );

    testWidgets(
      'uses compact DesktopNavSidebar at 800x700 and falls back to NavigationBar at 412x850',
      (tester) async {
        tester.view.physicalSize = const Size(800, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final router = createAppRouter();
        await tester.pumpWidget(_buildAdaptiveTestApp(router));
        await tester.pumpAndSettle();

        expect(find.byType(DesktopNavSidebar), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        // Compact rail hides 'new daets' text label
        expect(find.text('new daets'), findsNothing);

        // Resize down to mobile width
        tester.view.physicalSize = const Size(412, 850);
        await tester.pumpAndSettle();

        expect(find.byType(DesktopNavSidebar), findsNothing);
        expect(find.byType(NavigationBar), findsOneWidget);
      },
    );

    testWidgets(
      'DesktopTitleBar renders padded icon, title, and window controls',
      (tester) async {
        var minimized = false;
        var toggled = false;
        var closed = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: DesktopTitleBar(
                onMinimize: () => minimized = true,
                onToggleMaximize: () => toggled = true,
                onClose: () => closed = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('daeri'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        expect(tester.getSize(find.byType(DesktopTitleBar)).height, 42);

        await tester.tap(find.byTooltip('minimize'));
        await tester.tap(find.byTooltip('maximize'));
        await tester.tap(find.byTooltip('close'));
        expect(minimized, isTrue);
        expect(toggled, isTrue);
        expect(closed, isTrue);
      },
    );
  });
}
