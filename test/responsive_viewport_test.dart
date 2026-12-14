import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/features/health/health_screen.dart';
import 'package:daeri/features/home/home_screen.dart';
import 'package:daeri/features/media/media_screen.dart';
import 'package:daeri/features/profile/profile_screen.dart';
import 'package:daeri/features/quest/quest_screen.dart';

Widget _wrapWithProviders({
  required Size size,
  required TextScaler textScaler,
  required Widget screen,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(create: (_) => JournalProvider()),
      ChangeNotifierProvider(create: (_) => HabitProvider()),
      ChangeNotifierProvider(create: (_) => MediaProvider()),
      ChangeNotifierProvider(create: (_) => TodoProvider()),
      ChangeNotifierProvider(create: (_) => CycleProvider()),
      ChangeNotifierProvider(create: (_) => PlantProvider()),
      ChangeNotifierProvider(create: (_) => BadgeProvider()),
      ChangeNotifierProvider(create: (_) => RpgProvider()),
      ChangeNotifierProvider(create: (_) => CodexProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => HealthTagProvider()),
    ],
    child: MediaQuery(
      data: MediaQueryData(
        size: size,
        devicePixelRatio: 3.0,
        padding: const EdgeInsets.only(top: 24, bottom: 16),
        textScaler: textScaler,
      ),
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) =>
            ResponsiveViewport(child: child ?? const SizedBox.shrink()),
        home: screen,
      ),
    ),
  );
}

void main() {
  group('ResponsiveViewport', () {
    testWidgets(
      'scales narrow screen zoom (320dp) proportionally to 412dp minimum width',
      (tester) async {
        MediaQueryData? captured;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 680),
              devicePixelRatio: 3.0,
              padding: EdgeInsets.only(top: 24, bottom: 16),
              viewInsets: EdgeInsets.only(bottom: 200),
              textScaler: TextScaler.linear(1.6),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ResponsiveViewport(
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
        const expectedScale = 320.0 / ResponsiveViewport.kMinLogicalWidth;
        expect(
          captured!.size.width,
          closeTo(ResponsiveViewport.kMinLogicalWidth, 0.01),
        );
        expect(captured!.size.height, closeTo(680.0 / expectedScale, 0.01));
        expect(captured!.padding.top, closeTo(24.0 / expectedScale, 0.01));
        expect(captured!.padding.bottom, closeTo(16.0 / expectedScale, 0.01));
        expect(
          captured!.viewInsets.bottom,
          closeTo(200.0 / expectedScale, 0.01),
        );
        expect(captured!.devicePixelRatio, closeTo(3.0 * expectedScale, 0.01));
        // System font scaling is locked to 1.0 (noScaling).
        expect(captured!.textScaler.scale(14.0), closeTo(14.0, 0.001));
      },
    );

    testWidgets(
      'keeps screens >= 412dp at 1:1 scale and ignores OS font scaling',
      (tester) async {
        MediaQueryData? captured;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(440, 920),
              textScaler: TextScaler.linear(1.8),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ResponsiveViewport(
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
        expect(captured!.size.width, closeTo(440.0, 0.01));
        expect(captured!.size.height, closeTo(920.0, 0.01));
        expect(captured!.textScaler.scale(16.0), closeTo(16.0, 0.001));
      },
    );

    testWidgets(
      'applies user UI scaleFactor presets proportionally across the viewport',
      (tester) async {
        expect(UiScalePreset.fromKey(null), UiScalePreset.cozy);
        expect(UiScalePreset.cozy.factor, 0.92);
        expect(UiScalePreset.compact.factor, 0.85);
        expect(UiScalePreset.standard.factor, 1.0);
        expect(SettingsProvider().uiScalePreset, UiScalePreset.cozy);

        MediaQueryData? captured;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(412, 900),
              devicePixelRatio: 3.0,
              padding: EdgeInsets.only(top: 24, bottom: 16),
              textScaler: TextScaler.linear(1.2),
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
        expect(captured!.size.width, closeTo(412.0 / 0.92, 0.05));
        expect(captured!.size.height, closeTo(900.0 / 0.92, 0.05));
        expect(captured!.padding.top, closeTo(24.0 / 0.92, 0.05));
        expect(captured!.devicePixelRatio, closeTo(3.0 * 0.92, 0.01));
        expect(captured!.textScaler.scale(14.0), closeTo(14.0, 0.001));
      },
    );

    testWidgets(
      'all 5 main screens render without overflow on narrow 320dp + 1.6x OS font',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        tester.view.physicalSize = const Size(960, 1920);
        tester.view.devicePixelRatio = 3.0; // 320 x 640 logical dp
        addTearDown(tester.view.reset);

        final screens = <String, Widget>{
          'HomeScreen': const HomeScreen(),
          'HealthScreen': const HealthScreen(),
          'QuestScreen': const QuestScreen(),
          'AnimeScreen': const AnimeScreen(),
          'ProfileScreen': const ProfileScreen(),
        };

        for (final entry in screens.entries) {
          errors.clear();
          await tester.pumpWidget(
            _wrapWithProviders(
              size: const Size(320, 640),
              textScaler: const TextScaler.linear(1.6),
              screen: entry.value,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          if (entry.key == 'QuestScreen') {
            // Also verify gear & forge sub-tabs inside QuestScreen.
            await tester.tap(find.text('gear'));
            await tester.pump();
            await tester.tap(find.text('forge'));
            await tester.pump();
          }

          final overflowErrors = errors
              .where(
                (e) =>
                    e.exceptionAsString().contains('overflowed') ||
                    e.exceptionAsString().contains('RenderFlex'),
              )
              .toList();
          expect(
            overflowErrors,
            isEmpty,
            reason:
                '${entry.key} overflowed at 320dp + 1.6x font: ${overflowErrors.map((e) => e.exceptionAsString()).join('\n')}',
          );
        }
      },
    );
  });
}
