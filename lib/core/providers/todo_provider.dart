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
    notifyListeners();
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
