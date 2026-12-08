import 'dart:math' as math;

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/tweet_card.dart';
import 'package:daeri/features/expenses/add_expense_sheet.dart';
import 'package:daeri/features/profile/daeri_digest_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _SeqRandom implements math.Random {
  _SeqRandom({
    List<int>? ints,
    List<double>? doubles,
  })  : _ints = ints ?? const [0],
        _doubles = doubles ?? const [0.5];

  final List<int> _ints;
  final List<double> _doubles;
  int _i = 0;
  int _d = 0;

  @override
  int nextInt(int max) {
    final v = _ints[_i % _ints.length];
    _i++;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() {
    final v = _doubles[_d % _doubles.length];
    _d++;
    return v;
  }
}

class _FakeV14Db implements Database {
  final List<String> executedSql = [];

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(entries)')) {
      return [
        {'name': 'id'},
        {'name': 'body'},
      ];
    }
    return const [];
  }

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeJournalProvider extends JournalProvider {
  _FakeJournalProvider(this._mockEntries);
  final List<EntryModel> _mockEntries;

  @override
  List<EntryModel> get entries => _mockEntries;
}

class _FakeMoodProvider extends MoodProvider {
  _FakeMoodProvider(this._mockLogs);
  final List<MoodLog> _mockLogs;

  @override
  List<MoodLog> get logs => _mockLogs;
}

class _FakeHabitProvider extends HabitProvider {
  @override
  List<HabitModel> get habits => const [];
}

class _FakeTodoProvider extends TodoProvider {
  @override
  List<TodoModel> get todos => const [];
}

RpgProvider _buildRpg({
  required List<RpgGear> store,
  DateTime Function()? clock,
  math.Random? random,
}) {
  final claims = <String>{};
  return RpgProvider(
    random: random ?? _SeqRandom(ints: [0], doubles: [0.5]),
    clock: clock,
    loadGear: () async => store,
    insertGear: (g) async => store.add(g),
    updateGear: (g) async {
      final i = store.indexWhere((e) => e.id == g.id);
      if (i >= 0) store[i] = g;
    },
    deleteGear: (id) async => store.removeWhere((e) => e.id == id),
    hasClaim: (k) async => claims.contains(k),
    insertClaim: (k) async => claims.add(k),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 13 — Track A: Companion Bond, Starlight Tower, Modifiers & Loadouts', () {
    test(
      'companion bond levels up from flower treats, unlocks quote (lv.3), +8% stats (lv.5), passive (lv.8) & aura (lv.10)',
      () async {
        SharedPreferences.setMockInitialValues({});
        final now = DateTime(2026, 12, 8);
        final store = <RpgGear>[
          RpgGear(
            id: 'pet_kitten',
            templateId: 'sleepy_kitten',
            name: 'sleepy kitten',
            slot: GearSlot.companion,
            rarity: GearRarity.rare,
            atk: 20,
            hp: 50,
            def: 10,
            crit: 5,
            isEquipped: true,
            obtainedAt: now,
          ),
        ];
        final rpg = _buildRpg(store: store);
        await rpg.load();

        expect(rpg.activeCompanionBondLevel, 1);
        expect(rpg.activeCompanionQuote, isNull);
        final atkAtLv1 = rpg.totalAtk;
        final critAtLv1 = rpg.totalCrit;

        // Grant enough flower treats to push bond to lv. 10
        await rpg.grantFlowerTreats(60);
        expect(rpg.flowerTreats, 60);

        // Feed until lv. 3 -> unlocks cozy quote
        while (rpg.activeCompanionBondLevel < 3) {
          await rpg.feedCompanionTreat('sleepy_kitten');
        }
        expect(rpg.activeCompanionQuote, isNotNull);

        // Feed until lv. 5 -> +8% companion stats
        while (rpg.activeCompanionBondLevel < 5) {
          await rpg.feedCompanionTreat('sleepy_kitten');
        }
        expect(rpg.totalAtk, greaterThan(atkAtLv1));

        // Feed until lv. 8 -> sleepy_kitten support passive (+5% crit)
        while (rpg.activeCompanionBondLevel < 8) {
          await rpg.feedCompanionTreat('sleepy_kitten');
        }
        expect(rpg.activeCompanionSupport, CompanionSupportType.crit);
        expect(rpg.totalCrit, critAtLv1 + 5);

        // Feed until lv. 10 -> max bond aura
        while (rpg.activeCompanionBondLevel < 10) {
          await rpg.feedCompanionTreat('sleepy_kitten');
        }
        expect(rpg.hasMaxBondAura, isTrue);
      },
    );

    test(
      'Endless Starlight Tower tracks 3 daily attempts, milestone rewards every 5 floors, and monthly reset',
      () async {
        var now = DateTime(2026, 12, 8, 12, 0);
        SharedPreferences.setMockInitialValues({
          'rpg_level': 25,
          'rpg_tower_floor': 4,
          'rpg_tower_month': '2026-12',
          'rpg_tower_attempts_date': '2026-12-08',
          'rpg_tower_attempts_used': 0,
        });
        final store = <RpgGear>[];
        final rpg = _buildRpg(store: store, clock: () => now);
        await rpg.load();

        expect(rpg.towerFloor, 4);
        expect(rpg.nextTowerFloor, 5);
        expect(rpg.towerAttemptsRemaining, 3);

        // Clearing Floor 5 (milestone) grants +1 star prism & rare+ gear drop
        final f5 = await rpg.fightTowerFloor();
        expect(f5, isNotNull);
        expect(f5!.isTowerBattle, isTrue);
        expect(f5.victory, isTrue);
        expect(f5.towerFloorCleared, 5);
        expect(f5.starPrismsGained, 1);
        expect(f5.droppedGear, isNotNull);
        expect(rpg.towerFloor, 5);
        expect(rpg.towerBestFloor, 5);
        expect(rpg.towerTitle, 'starlight climber');
        expect(rpg.towerAttemptsRemaining, 2);

        // Next day restores daily attempts to 3 while keeping monthly floor 5
        now = DateTime(2026, 12, 9, 9, 0);
        expect(rpg.towerAttemptsRemaining, 3);
        expect(rpg.towerFloor, 5);

        // Next month resets monthly floor to 0 while keeping all-time best 5
        now = DateTime(2027, 1, 1, 9, 0);
        expect(rpg.towerFloor, 0);
        expect(rpg.towerBestFloor, 5);
      },
    );

    test('Weekly Dungeon Modifier rotates deterministically by week', () {
      final mods = <WeeklyModifierType>{};
      for (var w = 0; w < 4; w++) {
        mods.add(
          weeklyModifierForDate(
            DateTime(2026, 12, 7).add(Duration(days: w * 7)),
          ).type,
        );
      }
      expect(mods.length, kWeeklyModifiers.length);
    });

    test('Gear Loadout Presets save and 1-tap switch builds cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime(2026, 12, 8);
      final store = <RpgGear>[
        RpgGear(
          id: 'w_a',
          templateId: 'sakura_katana',
          name: 'sakura katana',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          atk: 25,
          hp: 10,
          def: 2,
          crit: 8,
          isEquipped: true,
          obtainedAt: now,
        ),
        RpgGear(
          id: 'w_b',
          templateId: 'honey_dipper_mace',
          name: 'honey dipper mace',
          slot: GearSlot.weapon,
          rarity: GearRarity.rare,
          atk: 18,
          hp: 30,
          def: 8,
          crit: 2,
          isEquipped: false,
          obtainedAt: now,
        ),
      ];
      final rpg = _buildRpg(store: store);
      await rpg.load();

      await rpg.saveLoadout(0, name: 'burst');
      await rpg.equipGear('w_b');
      await rpg.saveLoadout(1, name: 'tank');
      expect(rpg.equippedBySlot[GearSlot.weapon]?.id, 'w_b');

      // Switch back to loadout 0 ('burst') in 1 tap
      final res = await rpg.applyLoadout(0);
      expect(res.equippedCount, 1);
      expect(res.skippedCount, 0);
      expect(rpg.equippedBySlot[GearSlot.weapon]?.id, 'w_a');
    });
  });

  group('Part 13 — Track B: DB v14, Expense Templates & Bills, Digest & Time Capsule', () {
    test('DB v13 -> v14 migration adds unlock_at, expense_templates & recurring_bills', () async {
      final fakeDb = _FakeV14Db();
      await DatabaseHelper.runV14Migration(fakeDb);
      expect(
        fakeDb.executedSql.any((s) => s.contains('ADD COLUMN unlock_at')),
        isTrue,
      );
      expect(
        fakeDb.executedSql.any((s) => s.contains('expense_templates')),
        isTrue,
      );
      expect(
        fakeDb.executedSql.any((s) => s.contains('recurring_bills')),
        isTrue,
      );
    });

    test('ExpenseProvider handles quick templates & recurring bills 1-tap log paid', () async {
      SharedPreferences.setMockInitialValues({});
      final expenses = <ExpenseModel>[];
      final templates = <ExpenseTemplate>[];
      final bills = <RecurringBill>[];

      final provider = ExpenseProvider(
        loadExpenses: () async => expenses,
        insertExpense: (e) async => expenses.add(e),
        loadTemplates: () async => templates,
        insertTemplate: (t) async => templates.add(t),
        deleteTemplate: (id) async => templates.removeWhere((t) => t.id == id),
        loadBills: () async => bills,
        insertBill: (b) async => bills.add(b),
        updateBill: (b) async {
          final i = bills.indexWhere((x) => x.id == b.id);
          if (i >= 0) bills[i] = b;
        },
        deleteBill: (id) async => bills.removeWhere((b) => b.id == id),
      );
      await provider.load();

      final tpl = await provider.addTemplate(
        title: 'iced matcha',
        amount: 28000,
        categoryId: 'coffee',
      );
      expect(tpl, isNotNull);
      expect(provider.templates.length, 1);

      final bill = await provider.addRecurringBill(
        title: 'wifi',
        amount: 300000,
        categoryId: 'bills',
        dueDay: 5,
      );
      expect(bill, isNotNull);
      expect(bill!.isPaidForMonth(2026, 12), isFalse);

      final logged = await provider.markBillPaid(bill.id, year: 2026, month: 12);
      expect(logged, isNotNull);
      expect(provider.recurringBills.first.isPaidForMonth(2026, 12), isTrue);
      expect(provider.totalForMonth(2026, 12), 300000);

      // Cannot double-log the same month
      expect(
        await provider.markBillPaid(bill.id, year: 2026, month: 12),
        isNull,
      );
    });

    testWidgets(
      'AddExpenseSheet displays quick templates and prefills formatted amount on 1 tap',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final now = DateTime(2026, 12, 8);
        final templates = <ExpenseTemplate>[
          ExpenseTemplate(
            id: 't1',
            title: 'matcha',
            amount: 28000,
            categoryId: 'coffee',
            createdAt: now,
          ),
        ];
        final provider = ExpenseProvider(
          loadExpenses: () async => const [],
          loadTemplates: () async => templates,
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

        expect(find.text('quick templates'), findsOneWidget);
        await tester.tap(find.text('matcha · 28.000'));
        await tester.pump();
        expect(find.text('28.000'), findsOneWidget);
        expect(find.text('matcha'), findsOneWidget);
      },
    );

    testWidgets(
      'TweetCard hides locked Time Capsule body and shows unsealed badge when unlocked',
      (tester) async {
        final now = DateTime.now();
        final locked = EntryModel(
          id: 'cap_1',
          body: 'top secret future note',
          unlockAt: now.add(const Duration(days: 30)),
          createdAt: now,
          updatedAt: now,
        );
        final unlocked = EntryModel(
          id: 'cap_2',
          body: 'hello from last year!',
          unlockAt: now.subtract(const Duration(days: 1)),
          createdAt: now.subtract(const Duration(days: 60)),
          updatedAt: now.subtract(const Duration(days: 60)),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  TweetCard(
                    entry: locked,
                    displayName: 'dini',
                    nickname: '@dini',
                    avatarEmoji: '🌸',
                    onReply: () {},
                    onRetweet: () {},
                    onSave: () {},
                  ),
                  TweetCard(
                    entry: unlocked,
                    displayName: 'dini',
                    nickname: '@dini',
                    avatarEmoji: '🌸',
                    onReply: () {},
                    onRetweet: () {},
                    onSave: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('sealed time capsule'), findsOneWidget);
        expect(find.text('top secret future note'), findsNothing);
        expect(find.text('unsealed time capsule'), findsOneWidget);
        expect(find.text('hello from last year!'), findsOneWidget);
      },
    );

    testWidgets('DaeriDigestSheet renders cross-module recap cleanly', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'rpg_level': 6});
      final now = DateTime.now();
      final journal = _FakeJournalProvider([
        EntryModel(
          id: 'e1',
          body: 'cozy journal day',
          createdAt: now,
          updatedAt: now,
        ),
      ]);
      final mood = _FakeMoodProvider([
        MoodLog(
          id: 'm1',
          date: now,
          emotion: 'cozy',
          energy: 80,
          createdAt: now,
        ),
      ]);
      final expenses = ExpenseProvider(
        loadExpenses: () async => [
          ExpenseModel(
            id: 'x1',
            amount: 35000,
            title: 'matcha',
            categoryId: 'coffee',
            spentAt: now,
            createdAt: now,
          ),
        ],
      );
      await expenses.load();
      final plant = PlantProvider(
        loadHarvests: () async => const [],
        insertHarvest: (_) async {},
      );
      await plant.load();
      final rpg = _buildRpg(store: <RpgGear>[]);
      await rpg.load();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<JournalProvider>.value(value: journal),
            ChangeNotifierProvider<MoodProvider>.value(value: mood),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
            ChangeNotifierProvider<TodoProvider>.value(
              value: _FakeTodoProvider(),
            ),
            ChangeNotifierProvider<ExpenseProvider>.value(value: expenses),
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<RpgProvider>.value(value: rpg),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: DaeriDigestSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('daeri digest'), findsOneWidget);
      expect(find.text('cozy'), findsOneWidget);
      expect(find.text('rp 35.000'), findsOneWidget);
      expect(find.text('lv. 6'), findsOneWidget);
    });
  });
}
