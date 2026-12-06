import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/expense_models.dart';

export '../models/expense_models.dart';

String formatRupiah(int amount) {
  final str = amount.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    final revIdx = str.length - i;
    buf.write(str[i]);
    if (revIdx > 1 && revIdx % 3 == 1) buf.write('.');
  }
  return '${amount < 0 ? '-' : ''}rp ${buf.toString()}';
}

typedef LoadExpensesFn = Future<List<ExpenseModel>> Function();
typedef InsertExpenseFn = Future<void> Function(ExpenseModel item);
typedef UpdateExpenseFn = Future<void> Function(ExpenseModel item);
typedef DeleteExpenseFn = Future<void> Function(String id);

class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({
    DatabaseHelper? dbHelper,
    LoadExpensesFn? loadExpenses,
    InsertExpenseFn? insertExpense,
    UpdateExpenseFn? updateExpense,
    DeleteExpenseFn? deleteExpense,
  })  : _db = dbHelper ?? DatabaseHelper(),
        _loadOverride = loadExpenses,
        _insertOverride = insertExpense,
        _updateOverride = updateExpense,
        _deleteOverride = deleteExpense;

  static const _kMonthlyBudget = 'expense_monthly_budget';

  final DatabaseHelper _db;
  final LoadExpensesFn? _loadOverride;
  final InsertExpenseFn? _insertOverride;
  final UpdateExpenseFn? _updateOverride;
  final DeleteExpenseFn? _deleteOverride;
  final _uuid = const Uuid();

  List<ExpenseModel> _expenses = [];
  List<ExpenseCategory> _categories = List.of(kDefaultExpenseCategories);
  int _monthlyBudget = 0;

  List<ExpenseModel> get expenses => List.unmodifiable(_expenses);
  List<ExpenseCategory> get categories => List.unmodifiable(_categories);
  int get monthlyBudget => _monthlyBudget;

  ExpenseCategory categoryById(String id) {
    return _categories.firstWhere(
      (c) => c.id == id,
      orElse: () => kDefaultExpenseCategories.last,
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _monthlyBudget = prefs.getInt(_kMonthlyBudget) ?? 0;

    if (_loadOverride != null) {
      _expenses = List<ExpenseModel>.from(await _loadOverride());
    } else {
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
      final rows = await db.query('expenses', orderBy: 'spent_at DESC');
      _expenses = rows.map(ExpenseModel.fromMap).toList();
    }
    notifyListeners();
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
    String paymentMethod = 'qris',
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
        '- [$dateStr] ${item.title} · ${formatRupiah(item.amount)} (${cat.name} · ${item.paymentMethod})',
      );
    }
    return buf.toString();
  }
}
