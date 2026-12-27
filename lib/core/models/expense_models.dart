import 'package:material_ui/material_ui.dart';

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

  // Custom categories are stored with a generic icon, including older rows.
  IconData get iconData => expenseIconForName(
        iconName == 'other' || iconName == 'tag' ? name : iconName,
      );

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

IconData expenseIconForName(String name) => switch (name.trim().toLowerCase()) {
      'food' || 'makan' || 'makanan' => Icons.restaurant_rounded,
      'coffee' || 'kopi' => Icons.local_cafe_rounded,
      'transport' || 'transportasi' => Icons.directions_car_rounded,
      'shopping' || 'belanja' => Icons.shopping_bag_rounded,
      'bills' || 'tagihan' => Icons.receipt_long_rounded,
      'health' || 'kesehatan' || 'obat' => Icons.medical_services_rounded,
      'entertainment' || 'hiburan' || 'bioskop' => Icons.movie_rounded,
      'other' || 'lainnya' => Icons.category_rounded,
      'groceries' || 'sembako' => Icons.shopping_cart_rounded,
      'drinks' || 'minuman' || 'boba' => Icons.local_drink_rounded,
      'fuel' || 'bensin' || 'bbm' => Icons.local_gas_station_rounded,
      'parking' || 'parkir' => Icons.local_parking_rounded,
      'rent' || 'sewa' || 'kos' => Icons.house_rounded,
      'internet' || 'wifi' => Icons.wifi_rounded,
      'electricity' || 'listrik' => Icons.bolt_rounded,
      'education' || 'pendidikan' || 'sekolah' => Icons.school_rounded,
      'skincare' || 'beauty' || 'kecantikan' => Icons.spa_rounded,
      'games' || 'gaming' => Icons.sports_esports_rounded,
      'pets' || 'hewan peliharaan' => Icons.pets_rounded,
      'travel' || 'liburan' => Icons.flight_rounded,
      'savings' || 'tabungan' => Icons.savings_rounded,
      _ => Icons.local_offer_rounded,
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
