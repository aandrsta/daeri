import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../utils/notification_service.dart';

const _uuid = Uuid();

class HabitProvider extends ChangeNotifier {
  HabitProvider({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _db = DatabaseHelper();
  String? _statusDate;
  Future<void>? _refreshingDay;
  List<HabitModel> _habits = [];
  List<String> _inactiveHabitIds = [];
  Map<String, bool> _todayStatus = {};
  Map<String, int> _todayProgress = {};
  Map<String, bool> _todayFrozen = {};
  // habitId → sorted list of completed date strings 'yyyy-MM-dd'
  Map<String, List<String>> _completedDates = {};
  // habitId → set of frozen/rest date strings 'yyyy-MM-dd'
  Map<String, Set<String>> _frozenDates = {};

  List<HabitModel> get habits => _habits;
  List<String> get inactiveHabitIds => _inactiveHabitIds;
  Map<String, bool> get todayStatus => _todayStatus;
  Map<String, int> get todayProgress => _todayProgress;
  Map<String, bool> get todayFrozen => _todayFrozen;

  int progressToday(String habitId) => _todayProgress[habitId] ?? 0;
  bool isFrozenToday(String habitId) => _todayFrozen[habitId] ?? false;

  int get completedToday => _todayStatus.values.where((v) => v).length;
  int get totalToday => _habits
      .where((h) => h.isActive && h.isScheduledOn(_now()))
      .length;

  HabitModel? _findHabit(String habitId) {
    for (final h in _habits) {
      if (h.id == habitId) return h;
    }
    return null;
  }

  /// Current streak (consecutive scheduled days ending today or yesterday,
  /// bridging over rest/freeze days and unscheduled days).
  int currentStreak(String habitId) {
    final completedSet = (_completedDates[habitId] ?? const []).toSet();
    final frozenSet = _frozenDates[habitId] ?? const <String>{};
    if (completedSet.isEmpty) return 0;

    final habit = _findHabit(habitId);
    final now = _now();
    var cursor = DateTime(now.year, now.month, now.day);
    int streak = 0;

    // Allow starting from yesterday if today isn't completed yet
    final todayKey = _dateKey(cursor);
    if (!completedSet.contains(todayKey) && !frozenSet.contains(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    for (int i = 0; i < 3650; i++) {
      final key = _dateKey(cursor);
      if (completedSet.contains(key)) {
        streak++;
      } else if (frozenSet.contains(key)) {
        // Freeze/rest day preserves streak without adding to count
      } else if (habit != null && !habit.isScheduledOn(cursor)) {
        // Unscheduled day preserves streak
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// All-time longest streak
  int longestStreak(String habitId) {
    final dates = _completedDates[habitId] ?? [];
    if (dates.isEmpty) return 0;
    final frozenSet = _frozenDates[habitId] ?? const <String>{};
    final habit = _findHabit(habitId);
    final sorted = [...dates]..sort();
    int longest = 1, current = 1;
    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime.parse(sorted[i - 1]);
      final curr = DateTime.parse(sorted[i]);
      final gap = curr.difference(prev).inDays;
      if (gap == 1) {
        current++;
      } else if (gap > 1) {
        // Check if all days in between were frozen or unscheduled
        var allBridged = true;
        for (int d = 1; d < gap; d++) {
          final mid = prev.add(Duration(days: d));
          final midKey = _dateKey(mid);
          final isFrozen = frozenSet.contains(midKey);
          final isOff = habit != null && !habit.isScheduledOn(mid);
          if (!isFrozen && !isOff) {
            allBridged = false;
            break;
          }
        }
        current = allBridged ? current + 1 : 1;
      }
      if (current > longest) longest = current;
    }
    return longest;
  }

  /// All completed dates for a habit (for the mini calendar)
  List<String> completedDatesFor(String habitId) =>
      _completedDates[habitId] ?? [];

  Set<String> frozenDatesFor(String habitId) =>
      _frozenDates[habitId] ?? const <String>{};

  Future<void> loadHabits() async {
    final db = await _db.database;
    final maps = await db.query(
      'habits',
      where: 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    _habits = maps.map(HabitModel.fromMap).toList();
    final inactiveRows = await db.query(
      'habits',
      columns: ['id'],
      where: 'is_active = 0',
    );
    _inactiveHabitIds = [
      for (final row in inactiveRows)
        if (row['id'] is String) row['id'] as String,
    ];
    await _loadCompletedDates(db);
    await _loadTodayStatus(db);
    notifyListeners();
  }

  // Resume, midnight and the first tap can all request the same day's logs.
  Future<void> refreshDay() async {
    while (_statusDate != _todayKey()) {
      await (_refreshingDay ??= _refreshDay().whenComplete(
        () => _refreshingDay = null,
      ));
    }
  }

  Future<void> _refreshDay() async {
    await _loadTodayStatus(await _db.database);
    notifyListeners();
  }

  Future<void> _loadTodayStatus(Database db) async {
    final today = _todayKey();
    final logs = await db.query(
      'habit_logs',
      where: 'date = ?',
      whereArgs: [today],
    );
    _statusDate = today;
    _todayStatus = {};
    _todayProgress = {};
    _todayFrozen = {};
    for (final l in logs) {
      final hid = l['habit_id'] as String;
      final completed = (l['completed'] as int? ?? 0) == 1;
      final progress = l['progress'] as int? ?? (completed ? 1 : 0);
      final status = l['status'] as String? ?? (completed ? 'done' : 'none');
      _todayStatus[hid] = completed;
      _todayProgress[hid] = progress;
      _todayFrozen[hid] = status == 'freeze';
    }
  }

  Future<void> _loadCompletedDates(Database db) async {
    final logs = await db.query(
      'habit_logs',
      where: "completed = 1 OR status = 'freeze'",
      orderBy: 'date ASC',
    );
    final grouped = <String, List<String>>{};
    final frozen = <String, Set<String>>{};
    for (final l in logs) {
      final hid = l['habit_id'] as String;
      final dateStr = l['date'] as String;
      if ((l['completed'] as int? ?? 0) == 1) {
        grouped.putIfAbsent(hid, () => []).add(dateStr);
      }
      if ((l['status'] as String?) == 'freeze') {
        frozen.putIfAbsent(hid, () => <String>{}).add(dateStr);
      }
    }
    _completedDates = grouped;
    _frozenDates = frozen;
  }

  Future<void> addHabit({
    required String name,
    String icon = '✨',
    required int color,
    String category = 'general',
    List<String> tags = const [],
    int targetCount = 1,
    String? unit,
    List<int> scheduledDays = const [1, 2, 3, 4, 5, 6, 7],
    String? reminderTime,
  }) async {
    final now = _now();
    final trimmedReminder = reminderTime?.trim();
    final habit = HabitModel(
      id: _uuid.v4(),
      name: name,
      icon: icon,
      color: color,
      category: category,
      tags: tags,
      targetCount: targetCount.clamp(1, 999),
      unit: unit?.trim().isEmpty == true ? null : unit?.trim(),
      scheduledDays: scheduledDays.isEmpty
          ? const [1, 2, 3, 4, 5, 6, 7]
          : scheduledDays,
      reminderTime:
          trimmedReminder == null || trimmedReminder.isEmpty
              ? null
              : trimmedReminder,
      createdAt: now,
    );
    final db = await _db.database;
    await db.insert('habits', habit.toMap());
    _habits.add(habit);
    notifyListeners();
    if (habit.reminderTime != null) {
      await NotificationService.scheduleHabitReminder(
        habit,
        requestPermissionIfNeeded: true,
      );
    }
  }

  Future<void> updateHabit(HabitModel updated) async {
    final idx = _habits.indexWhere((h) => h.id == updated.id);
    if (idx < 0) return;
    final db = await _db.database;
    await db.update(
      'habits',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [updated.id],
    );
    _habits[idx] = updated;
    notifyListeners();
    await NotificationService.scheduleHabitReminder(
      updated,
      requestPermissionIfNeeded: updated.reminderTime != null,
    );
  }

  Future<void> deleteHabit(String habitId) async {
    final db = await _db.database;
    await db.update(
      'habits',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [habitId],
    );
    _habits.removeWhere((h) => h.id == habitId);
    if (!_inactiveHabitIds.contains(habitId)) {
      _inactiveHabitIds.add(habitId);
    }
    _todayStatus.remove(habitId);
    _todayProgress.remove(habitId);
    _todayFrozen.remove(habitId);
    _completedDates.remove(habitId);
    _frozenDates.remove(habitId);
    notifyListeners();
    await NotificationService.cancelHabitReminder(habitId);
  }

  /// Toggles habit (if targetCount == 1) or increments progress by +1.
  /// Returns true if the habit just reached completed status today.
  Future<bool> toggleHabit(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit != null && habit.targetCount > 1) {
      return incrementHabit(habitId, delta: 1);
    }
    await refreshDay();
    final today = _statusDate!;
    final current = _todayStatus[habitId] ?? false;
    final newVal = !current;
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': newVal ? 1 : 0,
      'progress': newVal ? 1 : 0,
      'status': newVal ? 'done' : 'none',
      'created_at': _now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    if (_statusDate == today) {
      _todayStatus[habitId] = newVal;
      _todayProgress[habitId] = newVal ? 1 : 0;
      _todayFrozen[habitId] = false;
    }
    _frozenDates[habitId]?.remove(today);

    final dates = _completedDates.putIfAbsent(habitId, () => []);
    if (newVal) {
      if (!dates.contains(today)) dates.add(today);
    } else {
      dates.remove(today);
    }
    notifyListeners();
    return newVal;
  }

  /// Increments (or decrements) a counter habit for today.
  /// Returns true if this step newly completed the habit today.
  Future<bool> incrementHabit(String habitId, {int delta = 1}) async {
    await refreshDay();
    final today = _statusDate!;
    final habit = _findHabit(habitId);
    final target = habit?.targetCount ?? 1;
    final wasDone = _todayStatus[habitId] ?? false;
    final prev = _todayProgress[habitId] ?? 0;
    final next = (prev + delta).clamp(0, target * 2);
    final isNowDone = next >= target;

    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': isNowDone ? 1 : 0,
      'progress': next,
      'status': isNowDone ? 'done' : 'none',
      'created_at': _now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    if (_statusDate == today) {
      _todayProgress[habitId] = next;
      _todayStatus[habitId] = isNowDone;
      _todayFrozen[habitId] = false;
    }
    _frozenDates[habitId]?.remove(today);

    final dates = _completedDates.putIfAbsent(habitId, () => []);
    if (isNowDone) {
      if (!dates.contains(today)) dates.add(today);
    } else {
      dates.remove(today);
    }
    notifyListeners();
    return !wasDone && isNowDone;
  }

  /// Marks or unmarks today as a rest/freeze day so the streak stays intact.
  Future<void> toggleFreezeToday(String habitId) async {
    await refreshDay();
    final today = _statusDate!;
    final wasFrozen = _todayFrozen[habitId] ?? false;
    final nextFrozen = !wasFrozen;
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': 0,
      'progress': 0,
      'status': nextFrozen ? 'freeze' : 'none',
      'created_at': _now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    if (_statusDate == today) {
      _todayFrozen[habitId] = nextFrozen;
      _todayStatus[habitId] = false;
      _todayProgress[habitId] = 0;
    }
    if (nextFrozen) {
      _completedDates[habitId]?.remove(today);
      _frozenDates.putIfAbsent(habitId, () => <String>{}).add(today);
    } else {
      _frozenDates[habitId]?.remove(today);
    }
    notifyListeners();
  }

  String _todayKey() => _dateKey(_now());

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

