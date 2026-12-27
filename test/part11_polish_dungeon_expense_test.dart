import 'dart:math' as math;

import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/number_formatter.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/expenses/add_expense_sheet.dart';
import 'package:daeri/features/expenses/expense_screen.dart';
import 'package:daeri/features/media/media_screen.dart';
import 'package:daeri/features/quest/quest_shop_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedRandom implements math.Random {
  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0.5;
}

class _FakeMediaProvider extends MediaProvider {
  @override
  List<MediaEntry> get items => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 11 — UI Polish & Quest Typography', () {
    testWidgets('Media filter pills use high-contrast dark/white font', (
      tester,
    ) async {
      final media = _FakeMediaProvider();

      // Light mode: active 'all' pill uses AppColors.textPrimary
      await tester.pumpWidget(
        ChangeNotifierProvider<MediaProvider>.value(
          value: media,
          child: MaterialApp(theme: AppTheme.light, home: const AnimeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final lightAll = tester.widget<Text>(find.text('all'));
      expect(lightAll.style?.color, AppColors.textPrimary);

      // Dark mode: active 'all' pill uses Colors.white
      await tester.pumpWidget(
        ChangeNotifierProvider<MediaProvider>.value(
          value: media,
          child: MaterialApp(theme: AppTheme.dark, home: const AnimeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final darkAll = tester.widget<Text>(find.text('all'));
      expect(darkAll.style?.color, Colors.white);
    });

    testWidgets(
      'QuestShopSheet uses DepartureMono everywhere and uniform price button widths',
      (tester) async {
        SharedPreferences.setMockInitialValues({'rpg_star_shards': 500});
        final rpg = RpgProvider(
          loadGear: () async => const [],
          hasClaim: (_) async => false,
          insertClaim: (_) async {},
        );
        await rpg.load();
        final plant = PlantProvider(
          loadHarvests: () async => const [],
          insertHarvest: (_) async {},
        );
        await plant.load();

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<RpgProvider>.value(value: rpg),
              ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: QuestShopSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check every visible Text widget in QuestShopSheet uses DepartureMono
        final texts = tester.widgetList<Text>(find.byType(Text));
        expect(texts, isNotEmpty);
        for (final t in texts) {
          expect(
            t.style?.fontFamily,
            'DepartureMono',
            reason: 'Text "${t.data}" should use DepartureMono',
          );
        }

        // Check all visible shard price buttons share identical width
        final priceButtons = find.descendant(
          of: find.byType(ListView),
          matching: find.byType(PixelButton),
        );
        final widths = tester
            .widgetList(priceButtons)
            .map((w) => tester.getSize(find.byWidget(w)).width)
            .toSet();
        expect(widths.length, 1);
      },
    );
  });

  group('Part 11 / 15 — Weekly Dungeon Stage Reset', () {
    test(
      'dungeon stages persist within the same week and reset on Monday while preserving highestStage',
      () async {
        SharedPreferences.setMockInitialValues({
          'rpg_dungeon_keys': 5,
          'rpg_level': 10,
        });
        // Monday Dec 7, 2026
        var currentTime = DateTime(2026, 12, 7, 10, 0);
        final store = <RpgGear>[];
        final rpg = RpgProvider(
          random: _FixedRandom(),
          clock: () => currentTime,
          loadGear: () async => store,
          insertGear: (g) async => store.add(g),
          updateGear: (_) async {},
          deleteGear: (_) async {},
          hasClaim: (_) async => false,
          insertClaim: (_) async {},
        );
        await rpg.load();

        expect(rpg.weeklyDungeonStage, 0);
        expect(rpg.highestStage, 0);

        final res = await rpg.fightBoss(kDungeonBosses.first);
        expect(res, isNotNull);
        expect(res!.victory, isTrue);
        expect(rpg.weeklyDungeonStage, 1);
        expect(rpg.highestStage, 1);

        // Next day (Tuesday, same week): weekly stage stays 1
        currentTime = DateTime(2026, 12, 8, 8, 0);
        expect(rpg.weeklyDungeonStage, 1);
        expect(rpg.highestStage, 1);

        // Next Monday (Dec 14): weekly stage resets to 0, all-time record stays 1
        currentTime = DateTime(2026, 12, 14, 8, 0);
        expect(rpg.weeklyDungeonStage, 0);
        expect(rpg.highestStage, 1);

        // Reloading on the new week also keeps weeklyDungeonStage == 0
        await rpg.load();
        expect(rpg.weeklyDungeonStage, 0);
        expect(rpg.highestStage, 1);
      },
    );
  });

  group('Part 11 — Expense Tracker Formatter & Custom DB Categories', () {
    test('ThousandsSeparatorInputFormatter inserts dots & tracks cursor', () {
      const fmt = ThousandsSeparatorInputFormatter();

      TextEditingValue apply(String text, {int? cursor}) {
        final c = cursor ?? text.length;
        return fmt.formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: c),
          ),
        );
      }

      expect(apply('500').text, '500');
      expect(apply('1000').text, '1.000');
      expect(apply('25000').text, '25.000');
      expect(apply('1500000').text, '1.500.000');
      expect(apply('000').text, '');
      expect(apply('25.000').text, '25.000');
      expect(formatThousands(125000), '125.000');
    });

    test('Expense icons match default labels after loading saved data', () {
      final categories = kDefaultExpenseCategories.map(
        (cat) => ExpenseCategory.fromMap(cat.toMap()),
      );
      expect(
        {for (final cat in categories) cat.name: cat.iconData},
        {
          'food': Icons.restaurant_rounded,
          'coffee': Icons.local_cafe_rounded,
          'transport': Icons.directions_car_rounded,
          'shopping': Icons.shopping_bag_rounded,
          'bills': Icons.receipt_long_rounded,
          'health': Icons.medical_services_rounded,
          'entertainment': Icons.movie_rounded,
          'other': Icons.category_rounded,
        },
      );
    });

    test(
      'Custom expense labels resolve generic icons without changing data',
      () {
        final saved = {
          'id': 'custom_1',
          'name': ' Bensin ',
          'icon_name': 'other',
          'color': 123,
        };
        final category = ExpenseCategory.fromMap(saved);
        expect(category.iconData, Icons.local_gas_station_rounded);
        expect(category.toMap(), saved);
        expect(
          ExpenseCategory.fromMap({'id': 'custom_2', 'name': 'xyz'}).iconData,
          Icons.local_offer_rounded,
        );
      },
    );

    test(
      'ExpenseProvider persists, deduplicates, and deletes custom categories',
      () async {
        SharedPreferences.setMockInitialValues({});
        final expenses = <ExpenseModel>[];
        final persistedCats = List<ExpenseCategory>.of(
          kDefaultExpenseCategories,
        );

        final provider = ExpenseProvider(
          loadExpenses: () async => expenses,
          insertExpense: (e) async => expenses.add(e),
          updateExpense: (e) async {
            final idx = expenses.indexWhere((x) => x.id == e.id);
            if (idx >= 0) expenses[idx] = e;
          },
          deleteExpense: (id) async => expenses.removeWhere((e) => e.id == id),
          loadCategories: () async => persistedCats,
          insertCategory: (c) async => persistedCats.add(c),
          deleteCategory: (id) async =>
              persistedCats.removeWhere((c) => c.id == id),
        );
        await provider.load();
        final initialCount = provider.categories.length;

        final added = await provider.addCategory('Skincare');
        expect(added, isNotNull);
        expect(added!.name, 'skincare');
        expect(added.iconData, Icons.spa_rounded);
        expect(provider.categories.length, initialCount + 1);
        expect(persistedCats.any((c) => c.name == 'skincare'), isTrue);

        // Duplicate name returns existing category instead of creating a new one
        final dup = await provider.addCategory('  skincare ');
        expect(dup!.id, added.id);
        expect(provider.categories.length, initialCount + 1);

        // Adding expense with custom category & exporting markdown without payment method
        await provider.addExpense(
          amount: 125000,
          title: 'sunscreen',
          categoryId: added.id,
          spentAt: DateTime(2026, 12, 7),
        );
        final md = provider.exportMonthSummaryMarkdown(2026, 12);
        expect(md, contains('rp 125.000'));
        expect(md, contains('(skincare)'));
        expect(md, isNot(contains('qris')));

        // Deleting custom category reassigns expenses to 'other'
        final removed = await provider.deleteCategory(added.id);
        expect(removed, isTrue);
        expect(provider.expenses.first.categoryId, 'other');

        // Default categories cannot be deleted
        expect(await provider.deleteCategory('food'), isFalse);
      },
    );

    testWidgets('expenses keeps totals and ignores a saved monthly budget', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'expense_monthly_budget': 10000});
      final now = DateTime.now();
      final provider = ExpenseProvider(
        loadExpenses: () async => [
          ExpenseModel(
            id: 'coffee-1',
            amount: 42000,
            title: 'coffee',
            categoryId: 'coffee',
            spentAt: now,
            createdAt: now,
          ),
        ],
      );
      await provider.load();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(theme: AppTheme.light, home: const ExpenseScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('monthly budget'), findsNothing);
      expect(find.textContaining('budget'), findsNothing);
      expect(find.byTooltip('export summary'), findsOneWidget);
      expect(find.byTooltip('add expense'), findsOneWidget);
      expect(find.textContaining('today rp 42.000 · avg'), findsOneWidget);
      expect(find.text('rp 42.000 (100%)'), findsOneWidget);
    });

    testWidgets(
      'AddExpenseSheet removes payment method, formats amount with dots, and adds custom category',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final expenses = <ExpenseModel>[];
        final cats = List<ExpenseCategory>.of(kDefaultExpenseCategories);

        final provider = ExpenseProvider(
          loadExpenses: () async => expenses,
          insertExpense: (e) async => expenses.add(e),
          loadCategories: () async => cats,
          insertCategory: (c) async => cats.add(c),
        );
        await provider.load();

        await tester.pumpWidget(
          ChangeNotifierProvider<ExpenseProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: AddExpenseSheet()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('payment method'), findsNothing);
        expect(find.text('qris'), findsNothing);
        expect(find.text('category'), findsOneWidget);

        // Type amount 125000 -> auto-formatted to 125.000
        await tester.enterText(
          find.widgetWithText(TextField, 'amount'),
          '125000',
        );
        await tester.pump();
        expect(find.text('125.000'), findsOneWidget);

        // Add custom category inline
        await tester.enterText(
          find.byWidgetPredicate(
            (w) =>
                w is TextField &&
                w.decoration?.hintText == 'add custom category...',
          ),
          'boba',
        );
        await tester.tap(find.text('add'));
        await tester.pumpAndSettle();

        expect(find.text('boba'), findsOneWidget);
        expect(find.byIcon(Icons.local_drink_rounded), findsOneWidget);
        expect(cats.any((c) => c.name == 'boba'), isTrue);

        // Drain DaeriToast auto-dismiss timer cleanly.
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
      },
    );
  });
}
