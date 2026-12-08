import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/expense_models.dart';
import '../theme/app_colors.dart';
import '../utils/number_formatter.dart';

export '../models/expense_models.dart';

String formatRupiah(int amount) {
  return '${amount < 0 ? '-' : ''}rp ${formatThousands(amount.abs())}';
}

typedef LoadExpensesFn = Future<List<ExpenseModel>> Function();
typedef InsertExpenseFn = Future<void> Function(ExpenseModel item);
typedef UpdateExpenseFn = Future<void> Function(ExpenseModel item);
typedef DeleteExpenseFn = Future<void> Function(String id);
typedef LoadCategoriesFn = Future<List<ExpenseCategory>> Function();
typedef InsertCategoryFn = Future<void> Function(ExpenseCategory cat);
typedef DeleteCategoryFn = Future<void> Function(String id);
typedef LoadTemplatesFn = Future<List<ExpenseTemplate>> Function();
typedef InsertTemplateFn = Future<void> Function(ExpenseTemplate tpl);
typedef DeleteTemplateFn = Future<void> Function(String id);
typedef LoadBillsFn = Future<List<RecurringBill>> Function();
typedef InsertBillFn = Future<void> Function(RecurringBill bill);
typedef UpdateBillFn = Future<void> Function(RecurringBill bill);
typedef DeleteBillFn = Future<void> Function(String id);
typedef LoadSavingsJarsFn = Future<List<SavingsJar>> Function();
typedef InsertSavingsJarFn = Future<void> Function(SavingsJar jar);
typedef UpdateSavingsJarFn = Future<void> Function(SavingsJar jar);
typedef DeleteSavingsJarFn = Future<void> Function(String id);
typedef LoadSavingsDepositsFn = Future<List<SavingsDeposit>> Function();
typedef InsertSavingsDepositFn = Future<void> Function(SavingsDeposit dep);

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({
    DatabaseHelper? dbHelper,
    LoadExpensesFn? loadExpenses,
    InsertExpenseFn? insertExpense,
    UpdateExpenseFn? updateExpense,
    DeleteExpenseFn? deleteExpense,
    LoadCategoriesFn? loadCategories,
    InsertCategoryFn? insertCategory,
    DeleteCategoryFn? deleteCategory,
    LoadTemplatesFn? loadTemplates,
    InsertTemplateFn? insertTemplate,
    DeleteTemplateFn? deleteTemplate,
    LoadBillsFn? loadBills,
    InsertBillFn? insertBill,
    UpdateBillFn? updateBill,
    DeleteBillFn? deleteBill,
    LoadSavingsJarsFn? loadSavingsJars,
    InsertSavingsJarFn? insertSavingsJar,
    UpdateSavingsJarFn? updateSavingsJar,
    DeleteSavingsJarFn? deleteSavingsJar,
    LoadSavingsDepositsFn? loadSavingsDeposits,
    InsertSavingsDepositFn? insertSavingsDeposit,
  })  : _db = dbHelper ?? DatabaseHelper(),
        _loadOverride = loadExpenses,
        _insertOverride = insertExpense,
        _updateOverride = updateExpense,
        _deleteOverride = deleteExpense,
        _loadCategoriesOverride = loadCategories,
        _insertCategoryOverride = insertCategory,
        _deleteCategoryOverride = deleteCategory,
        _loadTemplatesOverride = loadTemplates,
        _insertTemplateOverride = insertTemplate,
        _deleteTemplateOverride = deleteTemplate,
        _loadBillsOverride = loadBills,
        _insertBillOverride = insertBill,
        _updateBillOverride = updateBill,
        _deleteBillOverride = deleteBill,
        _loadJarsOverride = loadSavingsJars,
        _insertJarOverride = insertSavingsJar,
        _updateJarOverride = updateSavingsJar,
        _deleteJarOverride = deleteSavingsJar,
        _loadDepositsOverride = loadSavingsDeposits,
        _insertDepositOverride = insertSavingsDeposit;

  static const _kMonthlyBudget = 'expense_monthly_budget';

  final DatabaseHelper _db;
  final LoadExpensesFn? _loadOverride;
  final InsertExpenseFn? _insertOverride;
  final UpdateExpenseFn? _updateOverride;
  final DeleteExpenseFn? _deleteOverride;
  final LoadCategoriesFn? _loadCategoriesOverride;
  final InsertCategoryFn? _insertCategoryOverride;
  final DeleteCategoryFn? _deleteCategoryOverride;
  final LoadTemplatesFn? _loadTemplatesOverride;
  final InsertTemplateFn? _insertTemplateOverride;
  final DeleteTemplateFn? _deleteTemplateOverride;
  final LoadBillsFn? _loadBillsOverride;
  final InsertBillFn? _insertBillOverride;
  final UpdateBillFn? _updateBillOverride;
  final DeleteBillFn? _deleteBillOverride;
  final LoadSavingsJarsFn? _loadJarsOverride;
  final InsertSavingsJarFn? _insertJarOverride;
  final UpdateSavingsJarFn? _updateJarOverride;
  final DeleteSavingsJarFn? _deleteJarOverride;
  final LoadSavingsDepositsFn? _loadDepositsOverride;
  final InsertSavingsDepositFn? _insertDepositOverride;
  final _uuid = const Uuid();

  List<ExpenseModel> _expenses = [];
  List<ExpenseCategory> _categories = List.of(kDefaultExpenseCategories);
  List<ExpenseTemplate> _templates = [];
  List<RecurringBill> _recurringBills = [];
  List<SavingsJar> _savingsJars = [];
  List<SavingsDeposit> _savingsDeposits = [];
  int _monthlyBudget = 0;

  List<ExpenseModel> get expenses => List.unmodifiable(_expenses);
  List<ExpenseCategory> get categories => List.unmodifiable(_categories);
  List<ExpenseTemplate> get templates => List.unmodifiable(_templates);
  List<RecurringBill> get recurringBills => List.unmodifiable(_recurringBills);
  List<SavingsJar> get savingsJars => List.unmodifiable(_savingsJars);
  int get totalSavedInJars =>
      _savingsJars.fold(0, (sum, j) => sum + j.savedAmount);
  List<SavingsDeposit> depositsForJar(String jarId) => _savingsDeposits
      .where((d) => d.jarId == jarId)
      .toList(growable: false);
  int get monthlyBudget => _monthlyBudget;

  bool isDefaultCategory(String id) => kDefaultExpenseCategoryIds.contains(id);

  ExpenseCategory categoryById(String id) {
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => kDefaultExpenseCategories.last,
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _monthlyBudget = prefs.getInt(_kMonthlyBudget) ?? 0;

    if (_loadCategoriesOverride != null) {
      final loaded = await _loadCategoriesOverride();
      _categories = loaded.isEmpty
          ? List.of(kDefaultExpenseCategories)
          : List.of(loaded);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      final catRows = await db.query('expense_categories');
      if (catRows.isEmpty) {
        for (final cat in kDefaultExpenseCategories) {
          await db.insert(
            'expense_categories',
            cat.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        _categories = List.of(kDefaultExpenseCategories);
      } else {
        _categories = catRows.map(ExpenseCategory.fromMap).toList();
      }
    }

    if (_loadOverride != null) {
      _expenses = List<ExpenseModel>.from(await _loadOverride());
    } else {
      final db = await _db.database;
      final rows = await db.query('expenses', orderBy: 'spent_at DESC');
      _expenses = rows.map(ExpenseModel.fromMap).toList();
    }

    if (_loadTemplatesOverride != null) {
      _templates = List<ExpenseTemplate>.from(await _loadTemplatesOverride());
    } else if (_loadOverride == null) {
      final db = await _db.database;
      final tplRows = await db.query(
        'expense_templates',
        orderBy: 'created_at DESC',
      );
      _templates = tplRows.map(ExpenseTemplate.fromMap).toList();
    }

    if (_loadBillsOverride != null) {
      _recurringBills = List<RecurringBill>.from(await _loadBillsOverride());
    } else if (_loadOverride == null) {
      final db = await _db.database;
      final billRows = await db.query(
        'recurring_bills',
        orderBy: 'due_day ASC, created_at ASC',
      );
      _recurringBills = billRows.map(RecurringBill.fromMap).toList();
    }

    if (_loadJarsOverride != null) {
      _savingsJars = List<SavingsJar>.from(await _loadJarsOverride());
    } else if (_loadOverride == null) {
      final db = await _db.database;
      final jarRows = await db.query('savings_jars', orderBy: 'created_at DESC');
      _savingsJars = jarRows.map(SavingsJar.fromMap).toList();
    }

    if (_loadDepositsOverride != null) {
      _savingsDeposits = List<SavingsDeposit>.from(
        await _loadDepositsOverride(),
      );
    } else if (_loadOverride == null) {
      final db = await _db.database;
      final depRows = await db.query(
        'savings_deposits',
        orderBy: 'created_at DESC',
      );
      _savingsDeposits = depRows.map(SavingsDeposit.fromMap).toList();
    }
    notifyListeners();
  }

  // ── Savings Goals & Wishlist Jars ─────────────────────────────────────────
  Future<SavingsJar?> createSavingsJar({
    required String title,
    required int targetAmount,
    int? color,
  }) async {
    final clean = title.trim().toLowerCase();
    if (clean.isEmpty || targetAmount <= 0) return null;

    final jarColor = color ??
        AppColors
            .pastelSwatches[_savingsJars.length % AppColors.pastelSwatches.length]
            .toARGB32();
    final jar = SavingsJar(
      id: _uuid.v4(),
      title: clean,
      targetAmount: targetAmount,
      savedAmount: 0,
      color: jarColor,
      createdAt: DateTime.now(),
    );

    if (_insertJarOverride != null) {
      await _insertJarOverride(jar);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.insert('savings_jars', jar.toMap());
    }
    _savingsJars.insert(0, jar);
    notifyListeners();
    return jar;
  }

  Future<SavingsDeposit?> addDepositToJar({
    required String jarId,
    required int amount,
    String? note,
  }) async {
    if (amount <= 0) return null;
    final idx = _savingsJars.indexWhere((j) => j.id == jarId);
    if (idx < 0) return null;

    final deposit = SavingsDeposit(
      id: _uuid.v4(),
      jarId: jarId,
      amount: amount,
      note: note?.trim().isEmpty == true ? null : note?.trim().toLowerCase(),
      createdAt: DateTime.now(),
    );
    final updatedJar = _savingsJars[idx].copyWith(
      savedAmount: _savingsJars[idx].savedAmount + amount,
    );

    if (_insertDepositOverride != null) {
      await _insertDepositOverride(deposit);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.insert('savings_deposits', deposit.toMap());
    }

    if (_updateJarOverride != null) {
      await _updateJarOverride(updatedJar);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.update(
        'savings_jars',
        updatedJar.toMap(),
        where: 'id = ?',
        whereArgs: [updatedJar.id],
      );
    }

    _savingsJars[idx] = updatedJar;
    _savingsDeposits.insert(0, deposit);
    notifyListeners();
    return deposit;
  }

  Future<void> deleteSavingsJar(String jarId) async {
    if (_deleteJarOverride != null) {
      await _deleteJarOverride(jarId);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.delete('savings_jars', where: 'id = ?', whereArgs: [jarId]);
    }
    _savingsJars.removeWhere((j) => j.id == jarId);
    _savingsDeposits.removeWhere((d) => d.jarId == jarId);
    notifyListeners();
  }

  // ── Quick Expense Templates ───────────────────────────────────────────────
  Future<ExpenseTemplate?> addTemplate({
    required String title,
    required int amount,
    required String categoryId,
  }) async {
    final clean = title.trim().toLowerCase();
    if (clean.isEmpty || amount <= 0) return null;
    final dup = _templates
        .where(
          (t) =>
              t.title == clean &&
              t.amount == amount &&
              t.categoryId == categoryId,
        )
        .firstOrNull;
    if (dup != null) return dup;

    final tpl = ExpenseTemplate(
      id: _uuid.v4(),
      title: clean,
      amount: amount,
      categoryId: categoryId,
      createdAt: DateTime.now(),
    );
    if (_insertTemplateOverride != null) {
      await _insertTemplateOverride(tpl);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.insert('expense_templates', tpl.toMap());
    }
    _templates.insert(0, tpl);
    notifyListeners();
    return tpl;
  }

  Future<void> deleteTemplate(String id) async {
    if (_deleteTemplateOverride != null) {
      await _deleteTemplateOverride(id);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.delete('expense_templates', where: 'id = ?', whereArgs: [id]);
    }
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // ── Recurring Bills ───────────────────────────────────────────────────────
  Future<RecurringBill?> addRecurringBill({
    required String title,
    required int amount,
    required String categoryId,
    int dueDay = 1,
  }) async {
    final clean = title.trim().toLowerCase();
    if (clean.isEmpty || amount <= 0) return null;

    final bill = RecurringBill(
      id: _uuid.v4(),
      title: clean,
      amount: amount,
      categoryId: categoryId,
      dueDay: dueDay.clamp(1, 28),
      createdAt: DateTime.now(),
    );
    if (_insertBillOverride != null) {
      await _insertBillOverride(bill);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.insert('recurring_bills', bill.toMap());
    }
    _recurringBills.add(bill);
    _recurringBills.sort((a, b) => a.dueDay.compareTo(b.dueDay));
    notifyListeners();
    return bill;
  }

  Future<void> deleteRecurringBill(String id) async {
    if (_deleteBillOverride != null) {
      await _deleteBillOverride(id);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.delete('recurring_bills', where: 'id = ?', whereArgs: [id]);
    }
    _recurringBills.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  /// Logs the bill as an expense for `[year, month]` and marks it paid.
  Future<ExpenseModel?> markBillPaid(
    String billId, {
    int? year,
    int? month,
  }) async {
    final idx = _recurringBills.indexWhere((b) => b.id == billId);
    if (idx < 0) return null;
    final bill = _recurringBills[idx];
    final now = DateTime.now();
    final targetYear = year ?? now.year;
    final targetMonth = month ?? now.month;
    if (bill.isPaidForMonth(targetYear, targetMonth)) return null;

    final spentAt = (targetYear == now.year && targetMonth == now.month)
        ? now
        : DateTime(targetYear, targetMonth, bill.dueDay.clamp(1, 28), 12, 0);
    final logged = await addExpense(
      amount: bill.amount,
      title: bill.title,
      categoryId: bill.categoryId,
      note: 'recurring bill',
      spentAt: spentAt,
    );

    final updated = bill.copyWith(
      lastPaidMonth: RecurringBill.monthKey(targetYear, targetMonth),
    );
    if (_updateBillOverride != null) {
      await _updateBillOverride(updated);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.update(
        'recurring_bills',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
    }
    _recurringBills[idx] = updated;
    notifyListeners();
    return logged;
  }

  /// Creates and persists a custom category in SQLite (`expense_categories`)
  /// so it can be reused across sessions. Returns the existing category if a
  /// matching name already exists.
  Future<ExpenseCategory?> addCategory(String rawName) async {
    final clean = rawName.trim().toLowerCase();
    if (clean.isEmpty) return null;

    final existing = _categories
        .where((c) => c.name.toLowerCase() == clean)
        .firstOrNull;
    if (existing != null) return existing;

    final color = AppColors
        .pastelSwatches[_categories.length % AppColors.pastelSwatches.length]
        .toARGB32();
    final created = ExpenseCategory(
      id: 'custom_${_uuid.v4().substring(0, 8)}',
      name: clean,
      iconName: 'other',
      color: color,
    );

    if (_insertCategoryOverride != null) {
      await _insertCategoryOverride(created);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.insert(
        'expense_categories',
        created.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    _categories.add(created);
    notifyListeners();
    return created;
  }

  /// Removes a user-created custom category from DB and reassigns any
  /// expenses using it to `'other'`.
  Future<bool> deleteCategory(String id) async {
    if (isDefaultCategory(id)) return false;
    final exists = _categories.any((c) => c.id == id);
    if (!exists) return false;

    if (_deleteCategoryOverride != null) {
      await _deleteCategoryOverride(id);
    } else if (_loadOverride == null) {
      final db = await _db.database;
      await db.update(
        'expenses',
        {'category_id': 'other'},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await db.delete(
        'expense_categories',
        where: 'id = ?',
        whereArgs: [id],
      );
    }

    _categories.removeWhere((c) => c.id == id);
    _expenses = _expenses
        .map((e) => e.categoryId == id ? e.copyWith(categoryId: 'other') : e)
        .toList();
    notifyListeners();
    return true;
  }

  Future<void> setMonthlyBudget(int amount) async {
    _monthlyBudget = amount < 0 ? 0 : amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kMonthlyBudget, _monthlyBudget);
    notifyListeners();
  }

  Future<ExpenseModel> addExpense({
    required int amount,
    required String title,
    required String categoryId,
    String paymentMethod = '',
    String? note,
    DateTime? spentAt,
  }) async {
    final now = DateTime.now();
    final item = ExpenseModel(
      id: _uuid.v4(),
      amount: amount,
      title: title.trim().toLowerCase(),
      categoryId: categoryId,
      paymentMethod: paymentMethod,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      spentAt: spentAt ?? now,
      createdAt: now,
    );
    if (_insertOverride != null) {
      await _insertOverride(item);
    } else {
      final db = await _db.database;
      await db.insert('expenses', item.toMap());
    }
    _expenses.insert(0, item);
    _expenses.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    notifyListeners();
    return item;
  }

  Future<void> updateExpense(ExpenseModel updated) async {
    if (_updateOverride != null) {
      await _updateOverride(updated);
    } else {
      final db = await _db.database;
      await db.update(
        'expenses',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
    }
    final idx = _expenses.indexWhere((e) => e.id == updated.id);
    if (idx >= 0) {
      _expenses[idx] = updated;
      _expenses.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    }
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    if (_deleteOverride != null) {
      await _deleteOverride(id);
    } else {
      final db = await _db.database;
      await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    }
    _expenses.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  List<ExpenseModel> expensesForMonth(int year, int month) {
    return _expenses
        .where((e) => e.spentAt.year == year && e.spentAt.month == month)
        .toList();
  }

  int totalForMonth(int year, int month) {
    return expensesForMonth(year, month).fold(0, (s, e) => s + e.amount);
  }

  int get todayTotal {
    final now = DateTime.now();
    return _expenses
        .where(
          (e) =>
              e.spentAt.year == now.year &&
              e.spentAt.month == now.month &&
              e.spentAt.day == now.day,
        )
        .fold(0, (s, e) => s + e.amount);
  }

  Map<String, int> categoryTotalsForMonth(int year, int month) {
    final map = <String, int>{};
    for (final e in expensesForMonth(year, month)) {
      map[e.categoryId] = (map[e.categoryId] ?? 0) + e.amount;
    }
    final sortedEntries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sortedEntries);
  }

  String exportMonthSummaryMarkdown(int year, int month) {
    final list = expensesForMonth(year, month);
    final total = totalForMonth(year, month);
    final monthLabel =
        DateFormat('MMMM yyyy').format(DateTime(year, month)).toLowerCase();
    final buf = StringBuffer()
      ..writeln('# daeri expense summary ($monthLabel)')
      ..writeln('')
      ..writeln('- total spent: ${formatRupiah(total)}')
      ..writeln('- transactions: ${list.length}');
    if (_monthlyBudget > 0) {
      buf.writeln('- monthly budget: ${formatRupiah(_monthlyBudget)}');
    }
    buf
      ..writeln('')
      ..writeln('## breakdown by category');
    final catTotals = categoryTotalsForMonth(year, month);
    for (final entry in catTotals.entries) {
      final cat = categoryById(entry.key);
      final pct = total > 0 ? ((entry.value / total) * 100).round() : 0;
      buf.writeln('- ${cat.name}: ${formatRupiah(entry.value)} ($pct%)');
    }
    buf
      ..writeln('')
      ..writeln('## transactions');
    for (final item in list) {
      final dateStr =
          DateFormat('MMM d, HH:mm').format(item.spentAt).toLowerCase();
      final cat = categoryById(item.categoryId);
      buf.writeln(
        '- [$dateStr] ${item.title} · ${formatRupiah(item.amount)} (${cat.name})',
      );
    }
    return buf.toString();
  }
}
