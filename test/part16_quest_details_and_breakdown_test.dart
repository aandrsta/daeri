import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/quest/boss_detail_sheet.dart';
import 'package:daeri/features/quest/hero_stats_breakdown_sheet.dart';
import 'package:daeri/features/quest/quest_screen.dart';

class _FixedRandom implements math.Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0.5;
  @override
  int nextInt(int max) => 0;
}

Widget _wrapQuest({
  required RpgProvider rpg,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: rpg),
      ChangeNotifierProvider(create: (_) => PlantProvider()),
      ChangeNotifierProvider(create: (_) => BadgeProvider()),
      ChangeNotifierProvider(create: (_) => CodexProvider()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(create: (_) => JournalProvider()),
      ChangeNotifierProvider(create: (_) => MoodProvider()),
      ChangeNotifierProvider(create: (_) => HabitProvider()),
      ChangeNotifierProvider(create: (_) => MediaProvider()),
      ChangeNotifierProvider(create: (_) => TodoProvider()),
      ChangeNotifierProvider(create: (_) => CycleProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => HealthTagProvider()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) =>
          ResponsiveViewport(child: c ?? const SizedBox.shrink()),
      home: child,
    ),
  );
}

void main() {
  group('Part 16 — Quest Long-Press Detail Sheet & Pixel Hero Status Breakdown', () {
    testWidgets(
      'QuestScreen hides inline drops text and opens BossDetailSheet on long-press',
      (tester) async {
        SharedPreferences.setMockInitialValues({'rpg_level': 8});
        final rpg = RpgProvider(
          random: _FixedRandom(),
          clock: () => DateTime(2026, 12, 8, 12, 0),
          loadGear: () async => [],
          insertGear: (_) async {},
          updateGear: (_) async {},
          deleteGear: (_) async {},
          hasClaim: (_) async => false,
          insertClaim: (_) async {},
        );
        await rpg.load();

        await tester.pumpWidget(_wrapQuest(rpg: rpg, child: const QuestScreen()));
        await tester.pumpAndSettle();

        // Inline "drops:" text must no longer clutter QuestScreen boss cards
        expect(find.textContaining('drops:'), findsNothing);

        // Long-press Weekly Raid card -> opens BossDetailSheet
        await tester.scrollUntilVisible(
          find.text('chaos insomnia lord'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.longPress(find.text('chaos insomnia lord'));
        await tester.pumpAndSettle();

        expect(find.byType(BossDetailSheet), findsOneWidget);
        expect(find.text('possible drops & rewards'), findsOneWidget);
        expect(find.text('rare+ gear (all slots)'), findsOneWidget);

        await tester.ensureVisible(find.text('close'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('close'));
        await tester.pumpAndSettle();
        expect(find.byType(BossDetailSheet), findsNothing);

        // Long-press Starlight Tower card -> shows tower floor & milestone drops
        await tester.scrollUntilVisible(
          find.textContaining('f1 '),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.longPress(find.textContaining('f1 ').first);
        await tester.pumpAndSettle();

        expect(find.byType(BossDetailSheet), findsOneWidget);
        expect(find.text('starlight tower · floor 1'), findsOneWidget);

        await tester.ensureVisible(find.text('close'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('close'));
        await tester.pumpAndSettle();
        expect(find.byType(BossDetailSheet), findsNothing);

        // Long-press Dungeon Stage 1 (sleepy slime) -> shows unique armor drop
        await tester.scrollUntilVisible(
          find.text('stage 1: sleepy slime'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.longPress(find.text('stage 1: sleepy slime'));
        await tester.pumpAndSettle();

        expect(find.byType(BossDetailSheet), findsOneWidget);
        expect(find.text('dungeon stage 1'), findsOneWidget);
        expect(find.text('unique armor gear'), findsOneWidget);
        expect(find.text('bonus dungeon key'), findsOneWidget);
      },
    );

    testWidgets(
      'HeroStatsBreakdownSheet renders DynamicHeroPixelSprite and equipped gear PixelSprites',
      (tester) async {
        final now = DateTime(2026, 12, 8);
        final weapon = RpgGear(
          id: 'w1',
          templateId: 'sakura_katana',
          name: 'sakura katana',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          level: 2,
          rating: 1,
          atk: 24,
          hp: 10,
          def: 2,
          crit: 5,
          isEquipped: true,
          obtainedAt: now,
        );
        SharedPreferences.setMockInitialValues({'rpg_level': 10});
        final rpg = RpgProvider(
          random: _FixedRandom(),
          clock: () => now,
          loadGear: () async => [weapon],
          insertGear: (_) async {},
          updateGear: (_) async {},
          deleteGear: (_) async {},
          hasClaim: (_) async => false,
          insertClaim: (_) async {},
        );
        await rpg.load();

        await tester.pumpWidget(
          _wrapQuest(
            rpg: rpg,
            child: const Scaffold(body: HeroStatsBreakdownSheet()),
          ),
        );
        await tester.pump();

        expect(find.byType(DynamicHeroPixelSprite), findsOneWidget);
        expect(find.byType(PixelSprite), findsWidgets);
        expect(find.text('equipped gear (1/4)'), findsOneWidget);
        expect(find.text('sakura katana +2'), findsOneWidget);
        expect(find.text('armor · empty'), findsOneWidget);
      },
    );
  });
}
