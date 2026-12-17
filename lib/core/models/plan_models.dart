import 'dart:convert';

import 'model_parsers.dart';

class TodoSubtask {
  final String id;
  final String title;
  final bool isDone;

  const TodoSubtask({
    required this.id,
    required this.title,
    this.isDone = false,
  });

  factory TodoSubtask.fromMap(Map<String, dynamic> map) => TodoSubtask(
    id: map['id'] as String? ?? '',
    title: map['title'] as String? ?? '',
    isDone: (map['is_done'] == true) || (map['is_done'] == 1),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'is_done': isDone,
  };

  TodoSubtask copyWith({String? title, bool? isDone}) => TodoSubtask(
    id: id,
    title: title ?? this.title,
    isDone: isDone ?? this.isDone,
  );
}

List<TodoSubtask> _parseSubtasks(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TodoSubtask.fromMap)
        .toList();
  } catch (_) {
    return const [];
  }
}

class TodoModel {
  final String id;
  final String title;
  final String? notes;
  final bool isDone;
  final int priority; // 0 = normal, 1 = important
  final String? dueDate; // YYYY-MM-DD
  final String? dueTime; // HH:mm
  final int? reminderMinutesBefore; // null = off, 0, 10, 30, 60, 1440
  final List<String> tags;
  final List<TodoSubtask> subtasks;
  final String? recurrence; // null | 'daily' | 'weekly' | 'monthly'
  final DateTime createdAt;
  final DateTime? completedAt;

  const TodoModel({
    required this.id,
    required this.title,
    this.notes,
    this.isDone = false,
    this.priority = 0,
    this.dueDate,
    this.dueTime,
    this.reminderMinutesBefore,
    this.tags = const [],
    this.subtasks = const [],
    this.recurrence,
    required this.createdAt,
    this.completedAt,
  });

  int? get dueTimeMinutes => parseHmToMinutes(dueTime);

  factory TodoModel.fromMap(Map<String, dynamic> map) => TodoModel(
    id: map['id'] as String,
    title: map['title'] as String,
    notes: map['notes'] as String?,
    isDone: (map['is_done'] as int? ?? 0) == 1,
    priority: map['priority'] as int? ?? 0,
    dueDate: map['due_date'] as String?,
    dueTime: map['due_time'] as String?,
    reminderMinutesBefore: map['reminder_minutes_before'] as int?,
    tags: parseJsonStringList(map['tags'] as String?),
    subtasks: _parseSubtasks(map['subtasks'] as String?),
    recurrence: map['recurrence'] as String?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    completedAt: map['completed_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int)
        : null,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'is_done': isDone ? 1 : 0,
    'priority': priority,
    'due_date': dueDate,
    'due_time': dueTime,
    'reminder_minutes_before': reminderMinutesBefore,
    'tags': jsonEncode(tags),
    'subtasks': jsonEncode(subtasks.map((s) => s.toMap()).toList()),
    'recurrence': recurrence,
    'created_at': createdAt.millisecondsSinceEpoch,
    'completed_at': completedAt?.millisecondsSinceEpoch,
  };

  TodoModel copyWith({
    String? title,
    String? notes,
    bool clearNotes = false,
    bool? isDone,
    int? priority,
    String? dueDate,
    bool clearDueDate = false,
    String? dueTime,
    bool clearDueTime = false,
    int? reminderMinutesBefore,
    bool clearReminderMinutesBefore = false,
    List<String>? tags,
    List<TodoSubtask>? subtasks,
    String? recurrence,
    bool clearRecurrence = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) => TodoModel(
    id: id,
    title: title ?? this.title,
    notes: clearNotes ? null : (notes ?? this.notes),
    isDone: isDone ?? this.isDone,
    priority: priority ?? this.priority,
    dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
    dueTime: clearDueTime ? null : (dueTime ?? this.dueTime),
    reminderMinutesBefore: clearReminderMinutesBefore
        ? null
        : (reminderMinutesBefore ?? this.reminderMinutesBefore),
    tags: tags ?? this.tags,
    subtasks: subtasks ?? this.subtasks,
    recurrence: clearRecurrence ? null : (recurrence ?? this.recurrence),
    createdAt: createdAt,
    completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
  );
}


class PlanEventModel {
  final String id;
  final String title;
  final String? notes;
  final String? location;
  final String startDate; // YYYY-MM-DD
  final String? endDate; // YYYY-MM-DD (optional multi-day)
  final String? startTime; // HH:mm
  final String? endTime; // HH:mm
  final bool isAllDay;
  final int color;
  final List<String> tags;
  final String? recurrence; // null | 'daily' | 'weekly' | 'monthly' | 'yearly'
  final int? reminderMinutesBefore; // null | 0 | 10 | 30 | 60 | 1440
  final DateTime createdAt;

  const PlanEventModel({
    required this.id,
    required this.title,
    this.notes,
    this.location,
    required this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.isAllDay = true,
    required this.color,
    this.tags = const [],
    this.recurrence,
    this.reminderMinutesBefore,
    required this.createdAt,
  });

  int? get startMinutes => isAllDay ? null : parseHmToMinutes(startTime);

  int? get endMinutes {
    if (isAllDay) return null;
    final s = startMinutes;
    if (s == null) return null;
    final e = parseHmToMinutes(endTime);
    if (e == null || e <= s) {
      return (s + 60).clamp(s + 15, 24 * 60);
    }
    return e;
  }

  static int _daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  bool occursOn(DateTime day) {
    final start = DateTime.tryParse(startDate);
    if (start == null) return false;
    final d = DateTime(day.year, day.month, day.day);
    final s = DateTime(start.year, start.month, start.day);
    if (d.isBefore(s)) return false;

    final endParsed = endDate != null ? DateTime.tryParse(endDate!) : null;
    final e = endParsed != null
        ? DateTime(endParsed.year, endParsed.month, endParsed.day)
        : s;
    final spanDays = e.isBefore(s) ? 0 : e.difference(s).inDays.clamp(0, 60);

    if (recurrence == null || recurrence!.isEmpty) {
      return !d.isAfter(s.add(Duration(days: spanDays)));
    }

    switch (recurrence) {
      case 'daily':
        return true;
      case 'weekly':
        final diff = d.difference(s).inDays;
        return (diff % 7) <= spanDays;
      case 'monthly':
        for (final monthOffset in [0, -1]) {
          final targetMonthDate = DateTime(d.year, d.month + monthOffset, 1);
          final clampedDay = s.day.clamp(
            1,
            _daysInMonth(targetMonthDate.year, targetMonthDate.month),
          );
          final occStart = DateTime(
            targetMonthDate.year,
            targetMonthDate.month,
            clampedDay,
          );
          if (occStart.isBefore(s)) continue;
          final occEnd = occStart.add(Duration(days: spanDays));
          if (!d.isBefore(occStart) && !d.isAfter(occEnd)) return true;
        }
        return false;
      case 'yearly':
        for (final yearOffset in [0, -1]) {
          final yr = d.year + yearOffset;
          final clampedDay = s.day.clamp(1, _daysInMonth(yr, s.month));
          final occStart = DateTime(yr, s.month, clampedDay);
          if (occStart.isBefore(s)) continue;
          final occEnd = occStart.add(Duration(days: spanDays));
          if (!d.isBefore(occStart) && !d.isAfter(occEnd)) return true;
        }
        return false;
      default:
        return !d.isAfter(s.add(Duration(days: spanDays)));
    }
  }

  /// Returns the next occurrence start [DateTime] whose reminder time
  /// (`occurrence - reminderMinutesBefore`) is strictly after [now], or null.
  DateTime? nextOccurrenceAfter(DateTime now) {
    final start = DateTime.tryParse(startDate);
    if (start == null) return null;
    final sMinutes = isAllDay ? (9 * 60) : (startMinutes ?? (9 * 60));
    final hour = sMinutes ~/ 60;
    final minute = sMinutes % 60;
    final offset = Duration(minutes: reminderMinutesBefore ?? 0);

    DateTime atDay(DateTime day) =>
        DateTime(day.year, day.month, day.day, hour, minute);

    final first = atDay(start);
    if (first.subtract(offset).isAfter(now)) return first;
    if (recurrence == null || recurrence!.isEmpty) return null;

    var cursor = DateTime(start.year, start.month, start.day);
    final today = DateTime(now.year, now.month, now.day);

    switch (recurrence) {
      case 'daily':
        if (today.isAfter(cursor)) cursor = today;
        for (var i = 0; i < 4; i++) {
          final cand = atDay(cursor.add(Duration(days: i)));
          if (cand.subtract(offset).isAfter(now)) return cand;
        }
        return null;
      case 'weekly':
        if (today.isAfter(cursor)) {
          final weeksAhead = today.difference(cursor).inDays ~/ 7;
          cursor = cursor.add(Duration(days: weeksAhead * 7));
        }
        for (var i = 0; i < 4; i++) {
          final cand = atDay(cursor.add(Duration(days: i * 7)));
          if (cand.subtract(offset).isAfter(now)) return cand;
        }
        return null;
      case 'monthly':
        var y = now.year;
        var m = now.month;
        if (DateTime(y, m, 1).isBefore(DateTime(start.year, start.month, 1))) {
          y = start.year;
          m = start.month;
        }
        for (var i = 0; i < 14; i++) {
          final target = DateTime(y, m + i, 1);
          final d = start.day.clamp(1, _daysInMonth(target.year, target.month));
          final cand = DateTime(target.year, target.month, d, hour, minute);
          if (!cand.isBefore(first) && cand.subtract(offset).isAfter(now)) {
            return cand;
          }
        }
        return null;
      case 'yearly':
        var y = now.year < start.year ? start.year : now.year;
        for (var i = 0; i < 4; i++) {
          final yr = y + i;
          final d = start.day.clamp(1, _daysInMonth(yr, start.month));
          final cand = DateTime(yr, start.month, d, hour, minute);
          if (!cand.isBefore(first) && cand.subtract(offset).isAfter(now)) {
            return cand;
          }
        }
        return null;
      default:
        return null;
    }
  }

  factory PlanEventModel.fromMap(Map<String, dynamic> map) => PlanEventModel(
    id: map['id'] as String,
    title: map['title'] as String,
    notes: map['notes'] as String?,
    location: map['location'] as String?,
    startDate: map['start_date'] as String,
    endDate: map['end_date'] as String?,
    startTime: map['start_time'] as String?,
    endTime: map['end_time'] as String?,
    isAllDay: (map['is_all_day'] as int? ?? 1) == 1,
    color: map['color'] as int? ?? 0xFFF2C4CE,
    tags: parseJsonStringList(map['tags'] as String?),
    recurrence: map['recurrence'] as String?,
    reminderMinutesBefore: map['reminder_minutes_before'] as int?,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      map['created_at'] as int? ?? 0,
    ),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'location': location,
    'start_date': startDate,
    'end_date': endDate,
    'start_time': startTime,
    'end_time': endTime,
    'is_all_day': isAllDay ? 1 : 0,
    'color': color,
    'tags': jsonEncode(tags),
    'recurrence': recurrence,
    'reminder_minutes_before': reminderMinutesBefore,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  PlanEventModel copyWith({
    String? title,
    String? notes,
    bool clearNotes = false,
    String? location,
    bool clearLocation = false,
    String? startDate,
    String? endDate,
    bool clearEndDate = false,
    String? startTime,
    bool clearStartTime = false,
    String? endTime,
    bool clearEndTime = false,
    bool? isAllDay,
    int? color,
    List<String>? tags,
    String? recurrence,
    bool clearRecurrence = false,
    int? reminderMinutesBefore,
    bool clearReminderMinutesBefore = false,
  }) => PlanEventModel(
    id: id,
    title: title ?? this.title,
    notes: clearNotes ? null : (notes ?? this.notes),
    location: clearLocation ? null : (location ?? this.location),
    startDate: startDate ?? this.startDate,
    endDate: clearEndDate ? null : (endDate ?? this.endDate),
    startTime: clearStartTime ? null : (startTime ?? this.startTime),
    endTime: clearEndTime ? null : (endTime ?? this.endTime),
    isAllDay: isAllDay ?? this.isAllDay,
    color: color ?? this.color,
    tags: tags ?? this.tags,
    recurrence: clearRecurrence ? null : (recurrence ?? this.recurrence),
    reminderMinutesBefore: clearReminderMinutesBefore
        ? null
        : (reminderMinutesBefore ?? this.reminderMinutesBefore),
    createdAt: createdAt,
  );
}


