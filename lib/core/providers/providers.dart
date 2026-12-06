import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

export 'badge_provider.dart';
export 'cycle_provider.dart';
export 'expense_provider.dart';
export 'plant_provider.dart';
export 'rpg_provider.dart';
export 'todo_provider.dart';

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
    List<String> videoPaths = const [],
    List<String> tags = const [],
    String? quotedEntryId,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
  }) async {
    final now = DateTime.now();
    final entry = EntryModel(
      id: _uuid.v4(),
      body: body,
      moodId: moodId,
      imagePaths: imagePaths,
      videoPaths: videoPaths,
      tags: tags,
      quotedEntryId: quotedEntryId,
      voiceNotePath: voiceNotePath,
      voiceNoteDurationMs: voiceNoteDurationMs,
      songTitle: songTitle,
      songArtist: songArtist,
      songArtworkUrl: songArtworkUrl,
      songPreviewUrl: songPreviewUrl,
      songStartMs: songStartMs,
      songEndMs: songEndMs,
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
    List<String> videoPaths = const [],
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
  }) async {
    final reply = EntryReply(
      id: _uuid.v4(),
      entryId: entryId,
      body: body.trim(),
      imagePaths: imagePaths,
      videoPaths: videoPaths,
      voiceNotePath: voiceNotePath,
      voiceNoteDurationMs: voiceNoteDurationMs,
      songTitle: songTitle,
      songArtist: songArtist,
      songArtworkUrl: songArtworkUrl,
      songPreviewUrl: songPreviewUrl,
      songStartMs: songStartMs,
      songEndMs: songEndMs,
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
  // habitId → sorted list of completed date strings 'yyyy-MM-dd'
  Map<String, List<String>> _completedDates = {};

  List<HabitModel> get habits => _habits;
  Map<String, bool> get todayStatus => _todayStatus;

  int get completedToday => _todayStatus.values.where((v) => v).length;
  int get totalToday => _habits.where((h) => h.isActive).length;

  /// Current streak (consecutive days ending today or yesterday)
  int currentStreak(String habitId) {
    final dates = _completedDates[habitId] ?? [];
    if (dates.isEmpty) return 0;
    final sorted = [...dates]..sort((a, b) => b.compareTo(a)); // desc
    int streak = 0;
    var cursor = DateTime.now();

    for (final d in sorted) {
      final expected = _dateKey(cursor);
      if (d == expected) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (streak == 0 &&
          d == _dateKey(cursor.subtract(const Duration(days: 1)))) {
        // started yesterday is still a valid ongoing streak
        cursor = cursor.subtract(const Duration(days: 2));
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  /// All-time longest streak
  int longestStreak(String habitId) {
    final dates = _completedDates[habitId] ?? [];
    if (dates.isEmpty) return 0;
    final sorted = [...dates]..sort();
    int longest = 1, current = 1;
    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime.parse(sorted[i - 1]);
      final curr = DateTime.parse(sorted[i]);
      if (curr.difference(prev).inDays == 1) {
        current++;
        if (current > longest) longest = current;
      } else {
        current = 1;
      }
    }
    return longest;
  }

  /// All completed dates for a habit (for the mini calendar)
  List<String> completedDatesFor(String habitId) =>
      _completedDates[habitId] ?? [];

  Future<void> loadHabits() async {
    final db = await _db.database;
    final maps = await db.query(
      'habits',
      where: 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    _habits = maps.map(HabitModel.fromMap).toList();
    await _loadTodayStatus(db);
    await _loadCompletedDates(db);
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

  Future<void> _loadCompletedDates(Database db) async {
    final logs = await db.query(
      'habit_logs',
      where: 'completed = 1',
      orderBy: 'date ASC',
    );
    final grouped = <String, List<String>>{};
    for (final l in logs) {
      final hid = l['habit_id'] as String;
      grouped.putIfAbsent(hid, () => []).add(l['date'] as String);
    }
    _completedDates = grouped;
  }

  Future<void> addHabit({
    required String name,
    String icon = '✨',
    required int color,
    String category = 'general',
    List<String> tags = const [],
  }) async {
    final now = DateTime.now();
    final habit = HabitModel(
      id: _uuid.v4(),
      name: name,
      icon: icon,
      color: color,
      category: category,
      tags: tags,
      createdAt: now,
    );
    final db = await _db.database;
    await db.insert('habits', habit.toMap());
    _habits.add(habit);
    notifyListeners();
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
    _todayStatus.remove(habitId);
    _completedDates.remove(habitId);
    notifyListeners();
  }

  Future<void> toggleHabit(String habitId) async {
    final current = _todayStatus[habitId] ?? false;
    final newVal = !current;
    final today = _todayKey();
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': newVal ? 1 : 0,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _todayStatus[habitId] = newVal;

    // Update in-memory completed dates
    final dates = _completedDates.putIfAbsent(habitId, () => []);
    if (newVal) {
      if (!dates.contains(today)) dates.add(today);
    } else {
      dates.remove(today);
    }
    notifyListeners();
  }

  String _todayKey() {
    final n = DateTime.now();
    return _dateKey(n);
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings & Profile Provider
// ─────────────────────────────────────────────────────────────────────────────
class SettingsProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  String _displayName = 'dini';
  String _nickname = '@dini.diary';
  String _avatarEmoji = '🌸';
  String _avatarImagePath = '';
  String _birthday = '2002-05-14';
  String _zodiac = 'taurus ♉';
  String _bio = 'soft days, warm matcha, and little thoughts kept safe here 🌸';
  List<String> _hobbies = ['journaling', 'reading', 'matcha hunting'];
  List<String> _interests = ['skincare', 'stationery', 'lo-fi playlists'];
  List<String> _musicInterests = ['conan gray', 'niki', 'cozy lo-fi'];
  int _avatarEmojiColorValue = 0xFFF2C4CE; // default dustyRose

  String get displayName => _displayName;
  String get nickname => _nickname;
  String get avatarEmoji => _avatarEmoji;
  String get avatarImagePath => _avatarImagePath;
  int get avatarEmojiColorValue => _avatarEmojiColorValue;
  Color get avatarEmojiColor => Color(_avatarEmojiColorValue);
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
    _displayName = map['display_name'] ?? 'dini';
    _nickname = map['nickname'] ?? '@dini.diary';
    _avatarEmoji = map['avatar_emoji'] ?? '🌸';
    _avatarImagePath = map['avatar_image_path'] ?? '';
    _birthday = map['birthday'] ?? '2002-05-14';
    _zodiac = map['zodiac'] ?? getZodiacFromBirthday(_birthday);
    _bio =
        map['bio'] ??
        'soft days, warm matcha, and little thoughts kept safe here 🌸';
    if (map['hobbies'] != null) {
      _hobbies = List<String>.from(jsonDecode(map['hobbies']!));
    }
    if (map['interests'] != null) {
      _interests = List<String>.from(jsonDecode(map['interests']!));
    }
    if (map['music_interests'] != null) {
      _musicInterests = List<String>.from(jsonDecode(map['music_interests']!));
    }
    if (map['avatar_emoji_color'] != null) {
      _avatarEmojiColorValue =
          int.tryParse(map['avatar_emoji_color']!) ?? 0xFFF2C4CE;
    }
    notifyListeners();
  }

  Future<void> updateProfile({
    required String displayName,
    required String nickname,
    String? avatarEmoji,
    int? avatarEmojiColorValue,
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
    if (avatarEmojiColorValue != null) {
      _avatarEmojiColorValue = avatarEmojiColorValue;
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
    await _setSetting('avatar_emoji_color', _avatarEmojiColorValue.toString());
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

// ─────────────────────────────────────────────────────────────────────────────
// Media Provider (Anime / Manga / Film / Book)
// ─────────────────────────────────────────────────────────────────────────────
class MediaProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/json'},
    ),
  );

  List<MediaEntry> _items = [];
  bool _isLoading = false;
  String? _lastSearchError;
  final Map<String, Map<String, dynamic>> _detailsCache = {};

  List<MediaEntry> get items => _items;
  bool get isLoading => _isLoading;
  String? get lastSearchError => _lastSearchError;

  List<MediaEntry> byType(String type) =>
      _items.where((m) => m.type == type).toList();

  Future<void> loadMedia() async {
    _isLoading = true;
    notifyListeners();
    final rows = await _db.getMediaEntries();
    _items = rows.map(MediaEntry.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<MediaEntry> addMedia({
    required String title,
    required String type,
    String status = 'plan_to_watch',
    double? rating,
    String? review,
    int progress = 0,
    int? total,
    String? coverUrl,
    int? anilistId,
    List<String> tags = const [],
    bool isRewatch = false,
    int rewatchCount = 0,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) async {
    final now = DateTime.now();
    final entry = MediaEntry(
      id: _uuid.v4(),
      anilistId: anilistId,
      title: title,
      type: type,
      status: status,
      rating: rating,
      review: review,
      progress: progress,
      total: total,
      coverUrl: coverUrl,
      tags: tags,
      isRewatch: isRewatch,
      rewatchCount: rewatchCount,
      startedAt: startedAt ?? (status == 'watching' ? now : null),
      finishedAt: finishedAt ?? (status == 'completed' ? now : null),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertMediaEntry(entry.toMap());
    _items.insert(0, entry);
    notifyListeners();
    return entry;
  }

  Future<void> updateMedia(MediaEntry updated) async {
    final now = DateTime.now();
    final next = MediaEntry(
      id: updated.id,
      anilistId: updated.anilistId,
      title: updated.title,
      type: updated.type,
      status: updated.status,
      rating: updated.rating,
      review: updated.review,
      progress: updated.progress,
      total: updated.total,
      coverUrl: updated.coverUrl,
      tags: updated.tags,
      isRewatch: updated.isRewatch,
      rewatchCount: updated.rewatchCount,
      startedAt: updated.startedAt,
      finishedAt: updated.status == 'completed'
          ? (updated.finishedAt ?? now)
          : updated.finishedAt,
      createdAt: updated.createdAt,
      updatedAt: now,
    );
    await _db.updateMediaEntry(next.id, next.toMap());
    final idx = _items.indexWhere((m) => m.id == next.id);
    if (idx != -1) {
      _items[idx] = next;
      _items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      notifyListeners();
    }
  }

  Future<void> stepProgress(String id, int delta) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final current = _items[idx];
    var nextProg = (current.progress + delta).clamp(0, 99999);
    if (current.total != null && current.total! > 0) {
      nextProg = nextProg.clamp(0, current.total!);
    }
    var nextStatus = current.status;
    if (current.total != null &&
        current.total! > 0 &&
        nextProg >= current.total!) {
      nextStatus = 'completed';
    } else if (nextProg > 0 && current.status == 'plan_to_watch') {
      nextStatus = 'watching';
    }
    await updateMedia(
      MediaEntry(
        id: current.id,
        anilistId: current.anilistId,
        title: current.title,
        type: current.type,
        status: nextStatus,
        rating: current.rating,
        review: current.review,
        progress: nextProg,
        total: current.total,
        coverUrl: current.coverUrl,
        tags: current.tags,
        isRewatch: current.isRewatch,
        rewatchCount: current.rewatchCount,
        startedAt: current.startedAt,
        finishedAt: current.finishedAt,
        createdAt: current.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> incrementRewatch(String id) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final c = _items[idx];
    await updateMedia(
      MediaEntry(
        id: c.id,
        anilistId: c.anilistId,
        title: c.title,
        type: c.type,
        status: c.status,
        rating: c.rating,
        review: c.review,
        progress: c.progress,
        total: c.total,
        coverUrl: c.coverUrl,
        tags: c.tags,
        isRewatch: true,
        rewatchCount: c.rewatchCount + 1,
        startedAt: c.startedAt,
        finishedAt: c.finishedAt,
        createdAt: c.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteMedia(String id) async {
    await _db.deleteMediaEntry(id);
    _items.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  /// Fetch popular/trending Anime or Manga from AniList (with Jikan fallback)
  Future<List<Map<String, dynamic>>> fetchPopularAniList(
    String mediaType,
  ) async {
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    const gql = '''
      query (\$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(type: \$type, sort: TRENDING_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) return parsed;
    } catch (_) {
      // Fallback to Jikan below
    }
    return _fetchJikan(mediaType: gqlType);
  }

  /// Search AniList public GraphQL API for Anime or Manga metadata
  /// Falls back to Jikan (MyAnimeList) API if AniList fails or returns empty.
  Future<List<Map<String, dynamic>>> searchAniList(
    String query,
    String mediaType,
  ) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    const gql = '''
      query (\$search: String, \$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(search: \$search, type: \$type, sort: POPULARITY_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'search': q, 'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) return parsed;
    } catch (_) {
      // Fallback to Jikan below
    }
    return _fetchJikan(query: q, mediaType: gqlType);
  }

  List<Map<String, dynamic>> _parseAniListResponse(
    dynamic rawData,
    String gqlType,
  ) {
    final data = rawData is String ? jsonDecode(rawData) : rawData;
    final list = data?['data']?['Page']?['media'] as List<dynamic>? ?? [];
    return list
        .map<Map<String, dynamic>>((item) {
          final titleMap = item['title'] as Map<String, dynamic>? ?? {};
          final coverMap = item['coverImage'] as Map<String, dynamic>? ?? {};
          final total = gqlType == 'MANGA'
              ? item['chapters'] as int?
              : item['episodes'] as int?;
          final english = (titleMap['english'] ?? '').toString().trim();
          final romaji = (titleMap['romaji'] ?? '').toString().trim();
          final native = (titleMap['native'] ?? '').toString().trim();
          final title = english.isNotEmpty
              ? english
              : (romaji.isNotEmpty ? romaji : native);
          final genres = (item['genres'] as List<dynamic>? ?? [])
              .map((g) => g.toString())
              .take(5)
              .toList();
          final rawDesc = (item['description'] ?? '').toString();
          final cleanDesc = rawDesc
              .replaceAll(RegExp(r'<[^>]*>'), '')
              .replaceAll(RegExp(r'\n{3,}'), '\n\n')
              .trim();
          final avgScore = item['averageScore'];
          final score = avgScore is num ? (avgScore / 10.0) : null;
          return {
            'id': item['id'] as int?,
            'title': title,
            'total': total,
            'coverUrl': (coverMap['large'] ?? coverMap['medium'] ?? '')
                .toString(),
            'description': cleanDesc,
            'genres': genres,
            'year': item['seasonYear'] as int?,
            'score': score,
          };
        })
        .where((m) => (m['title'] as String).isNotEmpty)
        .toList();
  }

  Future<List<Map<String, dynamic>>> _fetchJikan({
    String? query,
    required String mediaType,
  }) async {
    final isManga = mediaType == 'MANGA';
    final path = query == null
        ? (isManga ? 'top/manga' : 'top/anime')
        : (isManga ? 'manga' : 'anime');
    try {
      final resp = await _dio.get(
        'https://api.jikan.moe/v4/$path',
        queryParameters: {'q': ?query, 'limit': 10},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['data'] as List<dynamic>? ?? [];
      return list
          .map<Map<String, dynamic>>((item) {
            final images = item['images'] as Map<String, dynamic>? ?? {};
            final jpg = images['jpg'] as Map<String, dynamic>? ?? {};
            final coverUrl = (jpg['large_image_url'] ?? jpg['image_url'] ?? '')
                .toString();
            final title = (item['title_english'] ?? item['title'] ?? '')
                .toString()
                .trim();
            final total = isManga
                ? item['chapters'] as int?
                : item['episodes'] as int?;
            final genres = (item['genres'] as List<dynamic>? ?? [])
                .map((g) => (g['name'] ?? '').toString())
                .where((s) => s.isNotEmpty)
                .take(5)
                .toList();
            final score = item['score'] is num
                ? (item['score'] as num).toDouble()
                : null;
            return {
              'id': item['mal_id'] as int?,
              'title': title,
              'total': total,
              'coverUrl': coverUrl,
              'description': (item['synopsis'] ?? '').toString().trim(),
              'genres': genres,
              'year': item['year'] as int?,
              'score': score,
            };
          })
          .where((m) => (m['title'] as String).isNotEmpty)
          .toList();
    } catch (_) {
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search iTunes public API for Film metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchMovies(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    try {
      final resp = await _dio.get(
        'https://itunes.apple.com/search',
        queryParameters: {
          'term': q,
          'media': 'movie',
          'entity': 'movie',
          'limit': 8,
        },
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['results'] as List<dynamic>? ?? [];
      return list.map<Map<String, dynamic>>((item) {
        final rawArt = (item['artworkUrl100'] ?? '').toString();
        final coverUrl = rawArt.replaceAll('100x100bb', '600x600bb');
        final millis = item['trackTimeMillis'] as int?;
        final mins = millis != null ? (millis / 60000).round() : null;
        final releaseRaw = (item['releaseDate'] ?? '').toString();
        final year = releaseRaw.length >= 4
            ? int.tryParse(releaseRaw.substring(0, 4))
            : null;
        final genre = (item['primaryGenreName'] ?? '').toString().trim();
        final desc = (item['longDescription'] ?? item['shortDescription'] ?? '')
            .toString()
            .trim();
        final director = (item['artistName'] ?? '').toString().trim();
        return {
          'id': null,
          'title': (item['trackName'] ?? '').toString(),
          'total': mins,
          'coverUrl': coverUrl,
          'description': desc,
          'genres': genre.isNotEmpty ? [genre] : <String>[],
          'year': year,
          'creator': director,
        };
      }).toList();
    } catch (_) {
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search Open Library public API for Book metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchBooks(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    try {
      final resp = await _dio.get(
        'https://openlibrary.org/search.json',
        queryParameters: {'q': q, 'limit': 8},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['docs'] as List<dynamic>? ?? [];
      return list.map<Map<String, dynamic>>((item) {
        final coverId = item['cover_i'];
        final coverUrl = coverId != null
            ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
            : '';
        final pages = item['number_of_pages_median'] as int?;
        final authors = (item['author_name'] as List<dynamic>? ?? [])
            .map((a) => a.toString())
            .take(2)
            .join(', ');
        final subjects = (item['subject'] as List<dynamic>? ?? [])
            .map((s) => s.toString())
            .take(4)
            .toList();
        return {
          'id': null,
          'title': (item['title'] ?? '').toString(),
          'total': pages,
          'coverUrl': coverUrl,
          'description': '',
          'genres': subjects,
          'year': item['first_publish_year'] as int?,
          'creator': authors,
        };
      }).toList();
    } catch (_) {
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Fetch rich metadata (synopsis, genres, year, score, creator) for detail page
  Future<Map<String, dynamic>?> fetchMediaDetails({
    int? id,
    required String title,
    required String type,
  }) async {
    final cacheKey = '$type:${id ?? title.toLowerCase()}';
    if (_detailsCache.containsKey(cacheKey)) {
      return _detailsCache[cacheKey];
    }

    Map<String, dynamic>? result;
    if (type == 'anime' || type == 'manga') {
      final gqlType = type.toUpperCase();
      if (id != null) {
        const gql = '''
          query (\$id: Int, \$type: MediaType) {
            Media(id: \$id, type: \$type) {
              id
              title { romaji english native }
              episodes
              chapters
              seasonYear
              averageScore
              genres
              description(asHtml: false)
              coverImage { large medium }
            }
          }
        ''';
        try {
          final resp = await _dio.post(
            'https://graphql.anilist.co',
            data: {
              'query': gql,
              'variables': {'id': id, 'type': gqlType},
            },
            options: Options(headers: {'Content-Type': 'application/json'}),
          );
          final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
          final item = data?['data']?['Media'] as Map<String, dynamic>?;
          if (item != null) {
            final parsed = _parseAniListResponse({
              'data': {
                'Page': {
                  'media': [item],
                },
              },
            }, gqlType);
            if (parsed.isNotEmpty) result = parsed.first;
          }
        } catch (_) {}
      }
      if (result == null && title.trim().isNotEmpty) {
        final list = await searchAniList(title, type);
        if (list.isNotEmpty) result = list.first;
      }
    } else if (type == 'film') {
      final list = await searchMovies(title);
      if (list.isNotEmpty) result = list.first;
    } else {
      final list = await searchBooks(title);
      if (list.isNotEmpty) result = list.first;
    }

    if (result != null) {
      _detailsCache[cacheKey] = result;
    }
    return result;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Health Tag Provider (To-Do & Habits)
// ─────────────────────────────────────────────────────────────────────────────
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
