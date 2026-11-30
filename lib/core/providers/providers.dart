import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

// ─────────────────────────────────────────────────────────────────────────────
// Journal Provider
// ─────────────────────────────────────────────────────────────────────────────
class JournalProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<EntryModel> _entries = [];
  Map<String, List<EntryReply>> _replies = {};
  bool _isLoading = false;

  List<EntryModel> get entries => _entries;
  bool get isLoading => _isLoading;

  EntryModel? getEntryById(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<EntryReply> repliesFor(String entryId) => _replies[entryId] ?? const [];
  int replyCountFor(String entryId) => _replies[entryId]?.length ?? 0;

  void _sortEntries() {
    _entries.sort((a, b) {
      final aTime = a.isRetweeted ? (a.echoedAt ?? a.createdAt) : a.createdAt;
      final bTime = b.isRetweeted ? (b.echoedAt ?? b.createdAt) : b.createdAt;
      return bTime.compareTo(aTime);
    });
  }

  Future<void> loadEntries() async {
    _isLoading = true;
    notifyListeners();
    final db = await _db.database;
    final maps = await db.query('entries', orderBy: 'created_at DESC');
    _entries = maps.map(EntryModel.fromMap).toList();
    _sortEntries();

    final replyMaps = await db.query(
      'entry_replies',
      orderBy: 'created_at ASC',
    );
    final grouped = <String, List<EntryReply>>{};
    for (final r in replyMaps) {
      final reply = EntryReply.fromMap(r);
      grouped.putIfAbsent(reply.entryId, () => []).add(reply);
    }
    _replies = grouped;

    _isLoading = false;
    notifyListeners();
  }

  Future<void> addEntry(
    String body, {
    String? moodId,
    List<String> imagePaths = const [],
    List<String> tags = const [],
    String? quotedEntryId,
  }) async {
    final now = DateTime.now();
    final entry = EntryModel(
      id: _uuid.v4(),
      body: body,
      moodId: moodId,
      imagePaths: imagePaths,
      tags: tags,
      quotedEntryId: quotedEntryId,
      createdAt: now,
      updatedAt: now,
    );
    final db = await _db.database;
    await db.insert('entries', entry.toMap());
    _entries.insert(0, entry);
    _sortEntries();
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    final db = await _db.database;
    await db.delete('entries', where: 'id = ?', whereArgs: [id]);
    _entries.removeWhere((e) => e.id == id);
    _replies.remove(id);
    notifyListeners();
  }

  Future<void> addReply(
    String entryId,
    String body, {
    List<String> imagePaths = const [],
  }) async {
    final reply = EntryReply(
      id: _uuid.v4(),
      entryId: entryId,
      body: body.trim(),
      imagePaths: imagePaths,
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert('entry_replies', reply.toMap());
    _replies.putIfAbsent(entryId, () => []).add(reply);
    notifyListeners();
  }

  Future<void> deleteReply(String entryId, String replyId) async {
    final db = await _db.database;
    await db.delete('entry_replies', where: 'id = ?', whereArgs: [replyId]);
    _replies[entryId]?.removeWhere((r) => r.id == replyId);
    notifyListeners();
  }

  Future<void> toggleLike(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final updated = _entries[idx].copyWith(isLiked: !_entries[idx].isLiked);
    _entries[idx] = updated;
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {'is_liked': updated.isLiked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleRetweet(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final current = _entries[idx];
    final nextRetweeted = !current.isRetweeted;
    final nextCount = (current.retweetCount + (nextRetweeted ? 1 : -1)).clamp(
      0,
      999999,
    );
    final now = DateTime.now();
    final updated = current.copyWith(
      isRetweeted: nextRetweeted,
      retweetCount: nextCount,
      echoedAt: nextRetweeted ? now : null,
      clearEchoedAt: !nextRetweeted,
    );
    _entries[idx] = updated;
    _sortEntries();
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {
        'is_retweeted': nextRetweeted ? 1 : 0,
        'retweet_count': nextCount,
        'echoed_at': nextRetweeted ? now.millisecondsSinceEpoch : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleSave(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final updated = _entries[idx].copyWith(isSaved: !_entries[idx].isSaved);
    _entries[idx] = updated;
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {'is_saved': updated.isSaved ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Mood Provider
// ─────────────────────────────────────────────────────────────────────────────
class MoodProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<MoodLog> _logs = [];
  MoodLog? _todayLog;

  List<MoodLog> get logs => _logs;
  MoodLog? get todayLog => _todayLog;
  bool get hasCheckedInToday => _todayLog != null;

  Future<void> loadLogs() async {
    final db = await _db.database;
    final maps = await db.query('mood_logs', orderBy: 'date DESC');
    _logs = maps.map(MoodLog.fromMap).toList();
    final today = _todayKey();
    try {
      _todayLog = _logs.firstWhere((l) => _keyOf(l.date) == today);
    } catch (_) {
      _todayLog = null;
    }
    notifyListeners();
  }

  Future<void> logMood({
    required String emotion,
    int energy = 50,
    int anxiety = 50,
    int motivation = 50,
    String? note,
  }) async {
    final now = DateTime.now();
    final log = MoodLog(
      id: _uuid.v4(),
      date: now,
      emotion: emotion,
      energy: energy,
      anxiety: anxiety,
      motivation: motivation,
      note: note,
      createdAt: now,
    );
    final db = await _db.database;
    await db.insert(
      'mood_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _todayLog = log;
    _logs = [log, ..._logs.where((l) => _keyOf(l.date) != _todayKey())];
    notifyListeners();
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  String _keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Habit Provider
// ─────────────────────────────────────────────────────────────────────────────
class HabitProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<HabitModel> _habits = [];
  Map<String, bool> _todayStatus = {};

  List<HabitModel> get habits => _habits;
  Map<String, bool> get todayStatus => _todayStatus;

  int get completedToday => _todayStatus.values.where((v) => v).length;
  int get totalToday => _habits.where((h) => h.isActive).length;

  Future<void> loadHabits() async {
    final db = await _db.database;
    final maps = await db.query(
      'habits',
      where: 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    _habits = maps.map(HabitModel.fromMap).toList();
    await _loadTodayStatus(db);
    notifyListeners();
  }

  Future<void> _loadTodayStatus(Database db) async {
    final today = _todayKey();
    final logs = await db.query(
      'habit_logs',
      where: 'date = ?',
      whereArgs: [today],
    );
    _todayStatus = {
      for (final l in logs)
        l['habit_id'] as String: (l['completed'] as int) == 1,
    };
  }

  Future<void> addHabit({
    required String name,
    String icon = '✨',
    required int color,
    String category = 'general',
  }) async {
    final now = DateTime.now();
    final habit = HabitModel(
      id: _uuid.v4(),
      name: name,
      icon: icon,
      color: color,
      category: category,
      createdAt: now,
    );
    final db = await _db.database;
    await db.insert('habits', habit.toMap());
    _habits.add(habit);
    notifyListeners();
  }

  Future<void> toggleHabit(String habitId) async {
    final current = _todayStatus[habitId] ?? false;
    final newVal = !current;
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': _todayKey(),
      'completed': newVal ? 1 : 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _todayStatus[habitId] = newVal;
    notifyListeners();
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings & Profile Provider
// ─────────────────────────────────────────────────────────────────────────────
class SettingsProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  String _displayName = 'Dini';
  String _nickname = '@dini.diary';
  String _avatarEmoji = '🌸';
  String _avatarImagePath = '';
  String _birthday = '2002-05-14';
  String _zodiac = 'Taurus ♉';
  String _bio = 'Soft days, warm matcha, and little thoughts kept safe here 🌸';
  List<String> _hobbies = ['Journaling', 'Reading', 'Matcha hunting'];
  List<String> _interests = ['Skincare', 'Stationery', 'Lo-fi playlists'];
  List<String> _musicInterests = ['Laufey', 'NIKI', 'Cozy Lo-fi'];

  String get displayName => _displayName;
  String get nickname => _nickname;
  String get avatarEmoji => _avatarEmoji;
  String get avatarImagePath => _avatarImagePath;
  String get birthday => _birthday;
  String get zodiac => _zodiac;
  String get bio => _bio;
  List<String> get hobbies => _hobbies;
  List<String> get interests => _interests;
  List<String> get musicInterests => _musicInterests;
  ThemeMode get themeMode => ThemeMode.light;

  Future<void> load() async {
    final db = await _db.database;
    final rows = await db.query('settings');
    final map = {
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    _displayName = map['display_name'] ?? 'Dini';
    _nickname = map['nickname'] ?? '@dini.diary';
    _avatarEmoji = map['avatar_emoji'] ?? '🌸';
    _avatarImagePath = map['avatar_image_path'] ?? '';
    _birthday = map['birthday'] ?? '2002-05-14';
    _zodiac = map['zodiac'] ?? getZodiacFromBirthday(_birthday);
    _bio =
        map['bio'] ??
        'Soft days, warm matcha, and little thoughts kept safe here 🌸';
    if (map['hobbies'] != null) {
      _hobbies = List<String>.from(jsonDecode(map['hobbies']!));
    }
    if (map['interests'] != null) {
      _interests = List<String>.from(jsonDecode(map['interests']!));
    }
    if (map['music_interests'] != null) {
      _musicInterests = List<String>.from(jsonDecode(map['music_interests']!));
    }
    notifyListeners();
  }

  Future<void> updateProfile({
    required String displayName,
    required String nickname,
    String? avatarEmoji,
    String? avatarImagePath,
    required String birthday,
    required String zodiac,
    required String bio,
    required List<String> hobbies,
    required List<String> interests,
    required List<String> musicInterests,
  }) async {
    _displayName = displayName;
    _nickname = nickname.startsWith('@') ? nickname : '@$nickname';
    if (avatarEmoji != null && avatarEmoji.isNotEmpty) {
      _avatarEmoji = avatarEmoji;
    }
    if (avatarImagePath != null) {
      _avatarImagePath = avatarImagePath;
    }
    _birthday = birthday;
    _zodiac = zodiac;
    _bio = bio;
    _hobbies = hobbies;
    _interests = interests;
    _musicInterests = musicInterests;
    notifyListeners();

    await _setSetting('display_name', _displayName);
    await _setSetting('nickname', _nickname);
    await _setSetting('avatar_emoji', _avatarEmoji);
    await _setSetting('avatar_image_path', _avatarImagePath);
    await _setSetting('birthday', _birthday);
    await _setSetting('zodiac', _zodiac);
    await _setSetting('bio', _bio);
    await _setSetting('hobbies', jsonEncode(_hobbies));
    await _setSetting('interests', jsonEncode(_interests));
    await _setSetting('music_interests', jsonEncode(_musicInterests));
  }

  Future<void> updateDisplayName(String name) async {
    _displayName = name;
    await _setSetting('display_name', name);
    notifyListeners();
  }

  static String getZodiacFromBirthday(String birthday) {
    final parts = birthday.split('-');
    if (parts.length != 3) return '';
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (month == null || day == null) return '';

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return 'Aries ♈';
    }
    if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return 'Taurus ♉';
    }
    if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return 'Gemini ♊';
    }
    if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return 'Cancer ♋';
    }
    if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) return 'Leo ♌';
    if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return 'Virgo ♍';
    }
    if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return 'Libra ♎';
    }
    if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return 'Scorpio ♏';
    }
    if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return 'Sagittarius ♐';
    }
    if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return 'Capricorn ♑';
    }
    if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return 'Aquarius ♒';
    }
    return 'Pisces ♓';
  }

  Future<void> _setSetting(String key, String value) async {
    final db = await _db.database;
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
