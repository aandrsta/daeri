import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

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
    List<String> tags = const [],
    List<TodoSubtask> subtasks = const [],
    String? recurrence,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    final todo = TodoModel(
      id: _uuid.v4(),
      title: trimmed,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      priority: priority,
      dueDate: dueDate,
      tags: tags,
      subtasks: subtasks,
      recurrence: recurrence,
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert('todos', todo.toMap());
    _todos.insert(0, todo);
    notifyListeners();
  }

  Future<void> updateTodo(TodoModel updated) async {
    final idx = _todos.indexWhere((t) => t.id == updated.id);
    if (idx < 0) return;
    final db = await _db.database;
    await db.update(
      'todos',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [updated.id],
    );
    _todos[idx] = updated;
    notifyListeners();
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
        tags: current.tags,
        subtasks: resetSubtasks,
        recurrence: current.recurrence,
        createdAt: DateTime.now(),
      );
      await db.insert('todos', nextTodo.toMap());
      _todos.insert(0, nextTodo);
    }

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
  }
}
