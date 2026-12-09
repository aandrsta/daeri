import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../utils/notification_service.dart';

class TodoProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  final _uuid = const Uuid();

  List<TodoModel> _todos = [];
  bool _isLoading = false;

  List<TodoModel> get todos => _todos;
  bool get isLoading => _isLoading;

  List<TodoModel> get pendingTodos =>
      _todos.where((t) => !t.isDone).toList()
        ..sort((a, b) {
          final pCmp = b.priority.compareTo(a.priority);
          if (pCmp != 0) return pCmp;
          return b.createdAt.compareTo(a.createdAt);
        });

  List<TodoModel> get completedTodos =>
      _todos.where((t) => t.isDone).toList()
        ..sort(
          (a, b) => (b.completedAt ?? b.createdAt)
              .compareTo(a.completedAt ?? a.createdAt),
        );

  List<TodoModel> get unscheduledTodos =>
      pendingTodos.where((t) => t.dueDate == null).toList();

  List<TodoModel> todosForDate(DateTime date) {
    final key =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final matched = _todos.where((t) => t.dueDate == key).toList();
    matched.sort((a, b) {
      if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
      final at = a.dueTimeMinutes;
      final bt = b.dueTimeMinutes;
      if (at != null && bt != null && at != bt) return at.compareTo(bt);
      if (at != null && bt == null) return -1;
      if (at == null && bt != null) return 1;
      final pCmp = b.priority.compareTo(a.priority);
      if (pCmp != 0) return pCmp;
      return b.createdAt.compareTo(a.createdAt);
    });
    return matched;
  }

  Future<void> loadTodos() async {
    _isLoading = true;
    notifyListeners();
    final db = await _db.database;
    final rows = await db.query('todos', orderBy: 'created_at DESC');
    _todos = rows.map(TodoModel.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTodo({
    required String title,
    String? notes,
    int priority = 0,
    String? dueDate,
    String? dueTime,
    int? reminderMinutesBefore,
    List<String> tags = const [],
    List<TodoSubtask> subtasks = const [],
    String? recurrence,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final hasDate = dueDate != null && dueDate.isNotEmpty;
    final todo = TodoModel(
      id: _uuid.v4(),
      title: trimmed,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      priority: priority,
      dueDate: hasDate ? dueDate : null,
      dueTime: hasDate ? dueTime : null,
      reminderMinutesBefore: hasDate ? reminderMinutesBefore : null,
      tags: tags,
      subtasks: subtasks,
      recurrence: recurrence,
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert('todos', todo.toMap());
    _todos.insert(0, todo);
    notifyListeners();
    if (todo.reminderMinutesBefore != null) {
      await NotificationService.scheduleTodoReminder(
        todo,
        requestPermissionIfNeeded: true,
      );
    }
  }

  Future<void> updateTodo(TodoModel updated) async {
    final idx = _todos.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return;
    final hasDate = updated.dueDate != null && updated.dueDate!.isNotEmpty;
    final sanitized = updated.copyWith(
      clearDueTime: !hasDate,
      clearReminderMinutesBefore: !hasDate,
    );
    final db = await _db.database;
    await db.update(
      'todos',
      sanitized.toMap(),
      where: 'id = ?',
      whereArgs: [sanitized.id],
    );
    _todos[idx] = sanitized;
    notifyListeners();
    await NotificationService.scheduleTodoReminder(
      sanitized,
      requestPermissionIfNeeded: sanitized.reminderMinutesBefore != null,
    );
  }

  Future<void> toggleTodo(String id) async {
    final idx = _todos.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final current = _todos[idx];
    final nextDone = !current.isDone;
    final updated = current.copyWith(
      isDone: nextDone,
      completedAt: nextDone ? DateTime.now() : null,
      clearCompletedAt: !nextDone,
    );
    final db = await _db.database;
    await db.update('todos', updated.toMap(), where: 'id = ?', whereArgs: [id]);
    _todos[idx] = updated;

    // Spawn next recurring todo when completing a recurring task
    if (nextDone && current.recurrence != null && current.recurrence!.isNotEmpty) {
      final baseDate = current.dueDate != null
          ? (DateTime.tryParse(current.dueDate!) ?? DateTime.now())
          : DateTime.now();
      final nextDate = switch (current.recurrence) {
        'daily' => baseDate.add(const Duration(days: 1)),
        'weekly' => baseDate.add(const Duration(days: 7)),
        'monthly' => DateTime(baseDate.year, baseDate.month + 1, baseDate.day),
        _ => baseDate.add(const Duration(days: 1)),
      };
      final nextDue =
          '${nextDate.year}-${nextDate.month.toString().padLeft(2, '0')}-${nextDate.day.toString().padLeft(2, '0')}';
      final resetSubtasks = current.subtasks
          .map((s) => TodoSubtask(id: _uuid.v4(), title: s.title, isDone: false))
          .toList();
      final nextTodo = TodoModel(
        id: _uuid.v4(),
        title: current.title,
        notes: current.notes,
        priority: current.priority,
        dueDate: nextDue,
        dueTime: current.dueTime,
        reminderMinutesBefore: current.reminderMinutesBefore,
        tags: current.tags,
        subtasks: resetSubtasks,
        recurrence: current.recurrence,
        createdAt: DateTime.now(),
      );
      await db.insert('todos', nextTodo.toMap());
      _todos.insert(0, nextTodo);
      if (nextTodo.reminderMinutesBefore != null) {
        await NotificationService.scheduleTodoReminder(nextTodo);
      }
    }

    await NotificationService.scheduleTodoReminder(updated);
    notifyListeners();
  }

  Future<void> toggleSubtask(String todoId, String subtaskId) async {
    final idx = _todos.indexWhere((t) => t.id == todoId);
    if (idx < 0) return;
    final current = _todos[idx];
    final nextSubtasks = current.subtasks
        .map((s) => s.id == subtaskId ? s.copyWith(isDone: !s.isDone) : s)
        .toList();
    final updated = current.copyWith(subtasks: nextSubtasks);
    final db = await _db.database;
    await db.update(
      'todos',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [todoId],
    );
    _todos[idx] = updated;
    notifyListeners();
  }

  Future<void> addSubtask(String todoId, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final idx = _todos.indexWhere((t) => t.id == todoId);
    if (idx < 0) return;
    final current = _todos[idx];
    final nextSubtasks = [
      ...current.subtasks,
      TodoSubtask(id: _uuid.v4(), title: trimmed),
    ];
    await updateTodo(current.copyWith(subtasks: nextSubtasks));
  }

  Future<void> removeSubtask(String todoId, String subtaskId) async {
    final idx = _todos.indexWhere((t) => t.id == todoId);
    if (idx < 0) return;
    final current = _todos[idx];
    final nextSubtasks =
        current.subtasks.where((s) => s.id != subtaskId).toList();
    await updateTodo(current.copyWith(subtasks: nextSubtasks));
  }

  Future<void> togglePriority(String id) async {
    final idx = _todos.indexWhere((t) => t.id == id);
    if (idx < 0) return;
    final current = _todos[idx];
    final updated = current.copyWith(priority: current.priority == 1 ? 0 : 1);
    final db = await _db.database;
    await db.update('todos', updated.toMap(), where: 'id = ?', whereArgs: [id]);
    _todos[idx] = updated;
    notifyListeners();
  }

  Future<void> deleteTodo(String id) async {
    final db = await _db.database;
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
    _todos.removeWhere((t) => t.id == id);
    notifyListeners();
    await NotificationService.cancelTodoReminder(id);
  }
}
