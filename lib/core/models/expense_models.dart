import 'package:cupertino_ui/cupertino_ui.dart';

class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.color,
  });

  final String id;
  final String name;
  final String iconName;
  final int color;

  IconData get iconData => expenseIconForName(iconName);

  factory ExpenseCategory.fromMap(Map<String, dynamic> map) => ExpenseCategory(
        id: map['id'] as String,
        name: map['name'] as String,
        iconName: map['icon_name'] as String? ?? 'tag',
        color: map['color'] as int? ?? 0xFFF3B5C8,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'icon_name': iconName,
        'color': color,
      };
}

IconData expenseIconForName(String name) => switch (name) {
      'food' => CupertinoIcons.cart_fill,
      'coffee' => CupertinoIcons.flame_fill,
      'transport' => CupertinoIcons.car_detailed,
      'shopping' => CupertinoIcons.bag_fill,
      'bills' => CupertinoIcons.doc_text_fill,
      'health' => CupertinoIcons.heart_fill,
      'entertainment' => CupertinoIcons.film_fill,
      'other' => CupertinoIcons.tag_fill,
      _ => CupertinoIcons.tag_fill,
    };

const List<ExpenseCategory> kDefaultExpenseCategories = [
  ExpenseCategory(
    id: 'food',
    name: 'food',
    iconName: 'food',
    color: 0xFFE6A4B4,
  ),
  ExpenseCategory(
    id: 'coffee',
    name: 'coffee',
    iconName: 'coffee',
    color: 0xFFD9B38C,
  ),
  ExpenseCategory(
    id: 'transport',
    name: 'transport',
    iconName: 'transport',
    color: 0xFFA7D3F5,
  ),
  ExpenseCategory(
    id: 'shopping',
    name: 'shopping',
    iconName: 'shopping',
    color: 0xFFCBB2E8,
  ),
  ExpenseCategory(
    id: 'bills',
    name: 'bills',
    iconName: 'bills',
    color: 0xFFF6D365,
  ),
  ExpenseCategory(
    id: 'health',
    name: 'health',
    iconName: 'health',
    color: 0xFFA8D5BA,
  ),
  ExpenseCategory(
    id: 'entertainment',
    name: 'entertainment',
    iconName: 'entertainment',
    color: 0xFFF2B5D4,
  ),
  ExpenseCategory(
    id: 'other',
    name: 'other',
    iconName: 'other',
    color: 0xFFB8B8C7,
  ),
];

const Set<String> kDefaultExpenseCategoryIds = {
  'food',
  'coffee',
  'transport',
  'shopping',
  'bills',
  'health',
  'entertainment',
  'other',
};

class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.amount,
    required this.title,
    required this.categoryId,
    this.paymentMethod = '',
    this.note,
    required this.spentAt,
    required this.createdAt,
  });

  final String id;
  final int amount;
  final String title;
  final String categoryId;
  final String paymentMethod;
  final String? note;
  final DateTime spentAt;
  final DateTime createdAt;

  factory ExpenseModel.fromMap(Map<String, dynamic> map) => ExpenseModel(
        id: map['id'] as String,
        amount: map['amount'] as int,
        title: map['title'] as String,
        categoryId: map['category_id'] as String,
        paymentMethod: map['payment_method'] as String? ?? '',
        note: map['note'] as String?,
        spentAt: DateTime.fromMillisecondsSinceEpoch(map['spent_at'] as int),
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'amount': amount,
        'title': title,
        'category_id': categoryId,
        'payment_method': paymentMethod,
        'note': note,
        'spent_at': spentAt.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  ExpenseModel copyWith({
    int? amount,
    String? title,
    String? categoryId,
    String? paymentMethod,
    String? note,
    bool clearNote = false,
    DateTime? spentAt,
  }) =>
      ExpenseModel(
        id: id,
        amount: amount ?? this.amount,
        title: title ?? this.title,
        categoryId: categoryId ?? this.categoryId,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        note: clearNote ? null : (note ?? this.note),
        spentAt: spentAt ?? this.spentAt,
        createdAt: createdAt,
      );
}

/// Reusable 1-tap quick expense pill persisted in SQLite (`expense_templates`).
class ExpenseTemplate {
  const ExpenseTemplate({
    required this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int amount;
  final String categoryId;
  final DateTime createdAt;

  factory ExpenseTemplate.fromMap(Map<String, dynamic> map) => ExpenseTemplate(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: map['amount'] as int,
        categoryId: map['category_id'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['created_at'] as int? ?? 0,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category_id': categoryId,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

/// Monthly recurring bill persisted in SQLite (`recurring_bills`).
class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    this.dueDay = 1,
    this.lastPaidMonth,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int amount;
  final String categoryId;
  final int dueDay;
  final String? lastPaidMonth; // 'yyyy-MM'
  final DateTime createdAt;

  static String monthKey(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  bool isPaidForMonth(int year, int month) =>
      lastPaidMonth == monthKey(year, month);

  RecurringBill copyWith({
    String? title,
    int? amount,
    String? categoryId,
    int? dueDay,
    String? lastPaidMonth,
  }) =>
      RecurringBill(
        id: id,
        title: title ?? this.title,
        amount: amount ?? this.amount,
        categoryId: categoryId ?? this.categoryId,
        dueDay: dueDay ?? this.dueDay,
        lastPaidMonth: lastPaidMonth ?? this.lastPaidMonth,
        createdAt: createdAt,
      );

  factory RecurringBill.fromMap(Map<String, dynamic> map) => RecurringBill(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: map['amount'] as int,
        categoryId: map['category_id'] as String,
        dueDay: (map['due_day'] as int? ?? 1).clamp(1, 28),
        lastPaidMonth: map['last_paid_month'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['created_at'] as int? ?? 0,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category_id': categoryId,
        'due_day': dueDay,
        'last_paid_month': lastPaidMonth,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

/// Visual Savings Goal / Wishlist Jar persisted in SQLite (`savings_jars`).
class SavingsJar {
  const SavingsJar({
    required this.id,
    required this.title,
    required this.targetAmount,
    this.savedAmount = 0,
    required this.color,
    required this.createdAt,
  });

  final String id;
  final String title;
  final int targetAmount;
  final int savedAmount;
  final int color;
  final DateTime createdAt;

  double get progress =>
      targetAmount <= 0 ? 1.0 : (savedAmount / targetAmount).clamp(0.0, 1.0);

  int get progressPercent => (progress * 100).round();

  bool get isCompleted => targetAmount > 0 && savedAmount >= targetAmount;

  int get remainingAmount =>
      savedAmount >= targetAmount ? 0 : targetAmount - savedAmount;

  SavingsJar copyWith({
    String? title,
    int? targetAmount,
    int? savedAmount,
    int? color,
  }) =>
      SavingsJar(
        id: id,
        title: title ?? this.title,
        targetAmount: targetAmount ?? this.targetAmount,
        savedAmount: savedAmount ?? this.savedAmount,
        color: color ?? this.color,
        createdAt: createdAt,
      );

  factory SavingsJar.fromMap(Map<String, dynamic> map) => SavingsJar(
        id: map['id'] as String,
        title: map['title'] as String,
        targetAmount: map['target_amount'] as int,
        savedAmount: map['saved_amount'] as int? ?? 0,
        color: map['color'] as int? ?? 0xFFF3B5C8,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['created_at'] as int? ?? 0,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'target_amount': targetAmount,
        'saved_amount': savedAmount,
        'color': color,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}

/// Deposit history entry for a [SavingsJar] (`savings_deposits`).
class SavingsDeposit {
  const SavingsDeposit({
    required this.id,
    required this.jarId,
    required this.amount,
    this.note,
    required this.createdAt,
  });

  final String id;
  final String jarId;
  final int amount;
  final String? note;
  final DateTime createdAt;

  factory SavingsDeposit.fromMap(Map<String, dynamic> map) => SavingsDeposit(
        id: map['id'] as String,
        jarId: map['jar_id'] as String,
        amount: map['amount'] as int,
        note: map['note'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['created_at'] as int? ?? 0,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'jar_id': jarId,
        'amount': amount,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
