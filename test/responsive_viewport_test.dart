import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:daeri/core/theme/theme.dart';

void main() {
  group('ResponsiveViewport', () {
    testWidgets('scales narrow screen zoom (320dp) proportionally to 390dp design width', (tester) async {
      MediaQueryData? captured;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 680),
            devicePixelRatio: 3.0,
            padding: EdgeInsets.only(top: 24, bottom: 16),
            viewInsets: EdgeInsets.only(bottom: 200),
            textScaler: TextScaler.linear(1.0),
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
      const expectedScale = 320.0 / ResponsiveViewport.kDesignWidth;
      expect(captured!.size.width, closeTo(ResponsiveViewport.kDesignWidth, 0.01));
      expect(captured!.size.height, closeTo(680.0 / expectedScale, 0.01));
      expect(captured!.padding.top, closeTo(24.0 / expectedScale, 0.01));
      expect(captured!.padding.bottom, closeTo(16.0 / expectedScale, 0.01));
      expect(captured!.viewInsets.bottom, closeTo(200.0 / expectedScale, 0.01));
      expect(captured!.devicePixelRatio, closeTo(3.0 * expectedScale, 0.01));
    });

    testWidgets('clamps extreme OS text scale factors to 0.85..1.15', (tester) async {
      double? highScale;
      double? lowScale;
      double? adaptedRatio;
      double? adaptedHeight;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(1.8),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveViewport(
              child: Builder(
                builder: (context) {
                  highScale = context.textScale;
                  adaptedRatio = context.adaptiveAspectRatio(2.3);
                  adaptedHeight = context.textScaledHeight(72);
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );

      expect(highScale, closeTo(ResponsiveViewport.kMaxTextScale, 0.001));
      expect(adaptedRatio, closeTo(2.3 / ResponsiveViewport.kMaxTextScale, 0.001));
      expect(adaptedHeight, closeTo(72 * ResponsiveViewport.kMaxTextScale, 0.001));

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(0.5),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveViewport(
              child: Builder(
                builder: (context) {
                  lowScale = context.textScale;
                  return const SizedBox.expand();
                },
              ),
            ),
          ),
        ),
      );

      expect(lowScale, closeTo(ResponsiveViewport.kMinTextScale, 0.001));
    });

    testWidgets('caps scale at maxScale on wide screens/tablets', (tester) async {
      MediaQueryData? captured;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(600, 960),
            textScaler: TextScaler.linear(1.0),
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
      expect(
        captured!.size.width,
        closeTo(600.0 / ResponsiveViewport.kMaxViewportScale, 0.01),
      );
    });
  });
}
