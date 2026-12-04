import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/utils/backup_service.dart';
import 'package:daeri/features/media/media_review_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('Part 1 — Media Review & Cycle Export', () {
    test('buildCycleSummaryMarkdown formats lowercase cycle history', () {
      final logs = [
        CycleLog(
          id: 'c1',
          startDate: '2026-11-01',
          endDate: '2026-11-05',
          flow: 'medium',
          symptoms: ['cramps', 'tired'],
          notes: 'Resting well',
          createdAt: DateTime(2026, 11, 1),
        ),
      ];

      final md = BackupService.buildCycleSummaryMarkdown(
        logs,
        avgCycleLength: 28,
        nextPredicted: DateTime(2026, 11, 29),
      );

      expect(md, contains('average cycle length: 28 days'));
      expect(md, contains('next predicted period: nov 29, 2026'));
      expect(md, contains('**nov 1, 2026 → nov 5, 2026** (5d) · flow: medium'));
      expect(md, contains('symptoms: cramps, tired'));
      expect(md, contains('notes: resting well'));
    });

    test('extractMediaTags merges selected tags and inline #hashtags', () {
      final tags = extractMediaTags(
        'Loved this so much! #Comfort #10/10',
        ['cozy'],
      );
      expect(tags, containsAll(['cozy', 'comfort', '10/10']));
    });

    testWidgets('MediaReviewDaetCard renders daet-style review & metadata', (
      tester,
    ) async {
      final settings = SettingsProvider();
      final entry = MediaEntry(
        id: 'm1',
        title: 'frieren',
        type: 'anime',
        status: 'completed',
        rating: 4.5,
        review: 'so peaceful #comfort',
        progress: 28,
        total: 28,
        tags: ['comfort'],
        isRewatch: true,
        rewatchCount: 2,
        finishedAt: DateTime(2026, 12, 4),
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 4),
      );

      var edited = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaReviewDaetCard(
              entry: entry,
              settings: settings,
              onEdit: () => edited = true,
              onDelete: () {},
            ),
          ),
        ),
      );

      expect(find.text('★ 4.5'), findsOneWidget);
      expect(find.text('watched on dec 4, 2026'), findsOneWidget);
      expect(find.text('completed · rewatch #2 · 28/28 eps'), findsOneWidget);
      expect(find.text('#comfort'), findsOneWidget);

      await tester.tap(find.byTooltip('edit review'));
      expect(edited, isTrue);
    });
  });
}
