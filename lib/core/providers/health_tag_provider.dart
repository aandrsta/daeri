import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

const _uuid = Uuid();
class HealthTagProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<HealthTag> _tags = [];

  List<HealthTag> get tags => List.unmodifiable(_tags);

  HealthTag? tagById(String id) {
    for (final t in _tags) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> load() async {
    final db = await _db.database;
    final rows = await db.query('health_tags', orderBy: 'created_at ASC');
    _tags = rows.map(HealthTag.fromMap).toList();
    notifyListeners();
  }

  Future<HealthTag?> addTag(String name, {int color = 0xFFCBB2E8}) async {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final existing = _tags.where((t) => t.name == normalized).firstOrNull;
    if (existing != null) return existing;

    final tag = HealthTag(
      id: _uuid.v4(),
      name: normalized,
      color: color,
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert(
      'health_tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    _tags.add(tag);
    notifyListeners();
    return tag;
  }

  Future<void> deleteTag(String id) async {
    final db = await _db.database;
    await db.delete('health_tags', where: 'id = ?', whereArgs: [id]);
    _tags.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}

