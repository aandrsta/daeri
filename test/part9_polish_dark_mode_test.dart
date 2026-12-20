import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/media/media_review_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Part 9 — Dark Mode Accessibility & UI Polish', () {
    testWidgets('DaeriColorScheme adapts cleanly between light and dark themes', (
      tester,
    ) async {
      late DaeriColorScheme lightColors;
      late DaeriColorScheme darkColors;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (ctx) {
              lightColors = ctx.daeriColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (ctx) {
              darkColors = ctx.daeriColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(lightColors.isDark, isFalse);
      expect(darkColors.isDark, isTrue);
      expect(lightColors.cardBg, AppColors.cardBg);
      expect(darkColors.cardBg, AppColors.darkCard);
      expect(darkColors.textPrimary, AppColors.darkText);
      expect(AppTextStyles.titleMedium.color, isNull);
      expect(PixelText.style().color, isNull);
      expect(AppTheme.light.textTheme.bodyLarge?.fontFamily, 'Nunito');
      expect(AppTextStyles.bodyLarge.fontFamilyFallback, contains('DaeriEmoji'));
      expect(PixelText.style().fontFamily, 'DepartureMono');
      expect(PixelText.style().fontFamilyFallback, contains('DaeriEmoji'));
    });

    testWidgets('AppBar icon theme is uniform Daeri pink in both light and dark modes', (
      tester,
    ) async {
      expect(AppTheme.light.appBarTheme.iconTheme?.color, AppColors.roseDark);
      expect(
        AppTheme.light.appBarTheme.actionsIconTheme?.color,
        AppColors.roseDark,
      );
      expect(
        AppTheme.dark.appBarTheme.iconTheme?.color,
        AppColors.darkRoseText,
      );
      expect(
        AppTheme.dark.appBarTheme.actionsIconTheme?.color,
        AppColors.darkRoseText,
      );
    });

    testWidgets('MediaReviewDaetCard uses Icons.edit_rounded matching edit profile', (
      tester,
    ) async {
      final now = DateTime(2026, 12, 7);
      final entry = MediaEntry(
        id: 'm1',
        title: 'frieren',
        type: 'anime',
        status: 'completed',
        rating: 5.0,
        review: 'cozy masterpiece',
        progress: 28,
        total: 28,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: MediaReviewDaetCard(
              entry: entry,
              settings: SettingsProvider(),
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
    });

    testWidgets('DaeriSegmentBar & PixelBox render dark surfaces in dark mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Column(
              children: [
                DaeriSegmentBar<int>(
                  options: const [
                    DaeriSegmentOption(value: 0, label: 'light'),
                    DaeriSegmentOption(value: 1, label: 'dark'),
                  ],
                  selected: 1,
                  onChanged: (_) {},
                ),
                const PixelBox(child: Text('quest')),
              ],
            ),
          ),
        ),
      );

      expect(find.text('dark'), findsOneWidget);
      expect(find.text('quest'), findsOneWidget);
    });
  });
}
