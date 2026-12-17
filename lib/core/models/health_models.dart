import 'dart:convert';

import 'model_parsers.dart';

class HealthTag {
  final String id;
  final String name;
  final int color;
  final DateTime createdAt;

  const HealthTag({
    required this.id,
    required this.name,
    required this.color,
    required this.createdAt,
  });

  factory HealthTag.fromMap(Map<String, dynamic> map) => HealthTag(
    id: map['id'] as String,
    name: map['name'] as String,
    color: map['color'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'color': color,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

List<int> _parseScheduledDays(String? raw) {
  if (raw == null || raw.isEmpty) return const [1, 2, 3, 4, 5, 6, 7];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final days = decoded
        .map((e) => e is int ? e : int.tryParse('$e') ?? 0)
        .where((d) => d >= 1 && d <= 7)
        .toList();
    return days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days;
  } catch (_) {
    return const [1, 2, 3, 4, 5, 6, 7];
  }
}

class HabitModel {
  final String id;
  final String name;
  final String icon;
  final int color;
  final String frequency;
  final String category;
  final List<String> tags;
  final int targetCount;
  final String? unit;
  final List<int> scheduledDays; // 1=Mon .. 7=Sun
  final String? reminderTime; // 'HH:mm' local time or null when off
  final bool isActive;
  final DateTime createdAt;

  const HabitModel({
    required this.id,
    required this.name,
    this.icon = '✨',
    required this.color,
    this.frequency = 'daily',
    this.category = 'general',
    this.tags = const [],
    this.targetCount = 1,
    this.unit,
    this.scheduledDays = const [1, 2, 3, 4, 5, 6, 7],
    this.reminderTime,
    this.isActive = true,
    required this.createdAt,
  });

  bool isScheduledOn(DateTime date) => scheduledDays.contains(date.weekday);

  int? get reminderMinutes => parseHmToMinutes(reminderTime);

  factory HabitModel.fromMap(Map<String, dynamic> map) => HabitModel(
    id: map['id'] as String,
    name: map['name'] as String,
    icon: map['icon'] as String,
    color: map['color'] as int,
    frequency: map['frequency'] as String,
    category: map['category'] as String,
    tags: parseJsonStringList(map['tags'] as String?),
    targetCount: (map['target_count'] as int? ?? 1).clamp(1, 999),
    unit: map['unit'] as String?,
    scheduledDays: _parseScheduledDays(map['scheduled_days'] as String?),
    reminderTime: map['reminder_time'] as String?,
    isActive: (map['is_active'] as int) == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'frequency': frequency,
    'category': category,
    'tags': jsonEncode(tags),
    'target_count': targetCount,
    'unit': unit,
    'scheduled_days': jsonEncode(scheduledDays),
    'reminder_time': reminderTime,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  HabitModel copyWith({
    String? name,
    String? icon,
    int? color,
    String? frequency,
    String? category,
    List<String>? tags,
    int? targetCount,
    String? unit,
    bool clearUnit = false,
    List<int>? scheduledDays,
    String? reminderTime,
    bool clearReminderTime = false,
    bool? isActive,
  }) => HabitModel(
    id: id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    color: color ?? this.color,
    frequency: frequency ?? this.frequency,
    category: category ?? this.category,
    tags: tags ?? this.tags,
    targetCount: targetCount ?? this.targetCount,
    unit: clearUnit ? null : (unit ?? this.unit),
    scheduledDays: scheduledDays ?? this.scheduledDays,
    reminderTime: clearReminderTime
        ? null
        : (reminderTime ?? this.reminderTime),
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );
}


class CycleLog {
  final String id;
  final String startDate; // YYYY-MM-DD
  final String? endDate; // YYYY-MM-DD
  final String? flow; // light | medium | heavy | spotting
  final List<String> symptoms;
  final String? notes;
  final DateTime createdAt;

  const CycleLog({
    required this.id,
    required this.startDate,
    this.endDate,
    this.flow,
    this.symptoms = const [],
    this.notes,
    required this.createdAt,
  });

  factory CycleLog.fromMap(Map<String, dynamic> map) => CycleLog(
    id: map['id'] as String,
    startDate: map['start_date'] as String,
    endDate: map['end_date'] as String?,
    flow: map['flow'] as String?,
    symptoms: map['symptoms'] != null
        ? List<String>.from(jsonDecode(map['symptoms'] as String))
        : [],
    notes: map['notes'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'start_date': startDate,
    'end_date': endDate,
    'flow': flow,
    'symptoms': jsonEncode(symptoms),
    'notes': notes,
    'created_at': createdAt.millisecondsSinceEpoch,
  };
}

/// Themed Daet Scrapbook Album persisted in SQLite (`daet_albums`).

