import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

const _rollcallUuid = Uuid();

const List<String> kRollcallPrompts = [
  'pov right now',
  "what's right in front of you?",
  'your current view',
  'something cozy nearby',
  'what are you sipping or eating?',
  'a tiny detail from today',
  'your desk or workspace check',
  'the sky or window right now',
  'ootd or comfy outfit check',
  'what made you pause for a second?',
  'current vibe in one frame',
  'something soft around you',
  'lights & shadows right now',
  'where are your feet right now?',
  'who or what is keeping you company?',
  'one small thing bringing calm',
  'your favorite corner today',
  'current soundtrack mood in a photo',
  'snapshot before the hour ends',
  'a color you spotted today',
  'proof of life check-in',
  'something you want to remember later',
  'take a breath & snap the moment',
  'your mug, bottle, or snack right now',
  'little pocket of peace today',
  'look up and capture what you see',
  'unfiltered moment of the day',
  'what keeps you busy right now?',
  'cozy evening or sunny afternoon?',
  'freeze this exact minute',
];

class RollcallProvider extends ChangeNotifier {
  RollcallProvider({
    this.inMemoryOnly = false,
    List<RollcallModel>? initialRollcalls,
    DateTime Function()? nowBuilder,
  }) : _nowBuilder = nowBuilder ?? DateTime.now {
    if (initialRollcalls != null) {
      _rollcalls = List<RollcallModel>.from(initialRollcalls)
        ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    }
  }

  static const String _kDismissedBannerDate = 'rollcall_banner_dismissed_date';

  final bool inMemoryOnly;
  final DateTime Function() _nowBuilder;

  List<RollcallModel> _rollcalls = [];
  bool _isLoading = false;
  String? _dismissedBannerDateKey;

  List<RollcallModel> get rollcalls => List.unmodifiable(_rollcalls);
  bool get isLoading => _isLoading;

  static String dateKeyFor(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(DateTime(date.year, date.month, date.day));

  String get todayDateKey => dateKeyFor(_nowBuilder());

  RollcallModel? get todayRollcall => rollcallForDate(_nowBuilder());

  bool get hasCompletedToday => todayRollcall != null;

  bool get isBannerDismissedToday => _dismissedBannerDateKey == todayDateKey;

  bool get shouldShowHomeBanner =>
      !hasCompletedToday && !isBannerDismissedToday;

  RollcallModel? rollcallForDate(DateTime date) {
    final key = dateKeyFor(date);
    for (final item in _rollcalls) {
      if (item.dateKey == key) return item;
    }
    return null;
  }

  List<RollcallModel> rollcallsForMonth(int year, int month) {
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-';
    return _rollcalls
        .where((r) => r.dateKey.startsWith(prefix))
        .toList(growable: false);
  }

  /// Deterministic daily prompt seeded by [date], with optional [offset] for
  /// shuffling to another prompt before taking the photo.
  static String promptForDate(DateTime date, {int offset = 0}) {
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final idx = ((seed * 31 + offset) % kRollcallPrompts.length).abs();
    return kRollcallPrompts[idx];
  }

  /// Consecutive days with a Rollcall ending today (or yesterday if today is
  /// still open so the streak does not look broken mid-day).
  int get currentStreak {
    if (_rollcalls.isEmpty) return 0;
    final dateKeys = {for (final r in _rollcalls) r.dateKey};
    final now = _nowBuilder();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!dateKeys.contains(dateKeyFor(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!dateKeys.contains(dateKeyFor(cursor))) return 0;
    }
    var streak = 0;
    while (dateKeys.contains(dateKeyFor(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Longest consecutive Rollcall streak across all saved history.
  int get longestStreak {
    if (_rollcalls.isEmpty) return 0;
    final sortedDays = _rollcalls
        .map((r) => DateTime.tryParse(r.dateKey))
        .whereType<DateTime>()
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort();
    if (sortedDays.isEmpty) return 0;

    var best = 1;
    var current = 1;
    for (var i = 1; i < sortedDays.length; i++) {
      final diff = sortedDays[i].difference(sortedDays[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

  Future<void> load() async {
    if (inMemoryOnly) return;
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      _dismissedBannerDateKey = prefs.getString(_kDismissedBannerDate);

      final db = await DatabaseHelper().database;
      final rows = await db.query('rollcalls', orderBy: 'date_key DESC');
      _rollcalls = rows.map(RollcallModel.fromMap).toList();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> dismissBannerForToday() async {
    _dismissedBannerDateKey = todayDateKey;
    notifyListeners();
    if (inMemoryOnly) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDismissedBannerDate, todayDateKey);
  }

  /// Copies a temporary camera/picker image into persistent app storage so OS
  /// cache sweeps cannot erase Rollcall history and `.zip` backups capture it.
  Future<String> _persistMediaFile(String sourcePath, String tag) async {
    if (inMemoryOnly) return sourcePath;
    final src = File(sourcePath);
    if (!src.existsSync()) return sourcePath;

    final docsDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(docsDir.path, 'rollcall_media'));
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }
    if (p.isWithin(targetDir.path, sourcePath)) {
      return sourcePath;
    }
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
    final fileName =
        'rollcall_${tag}_${DateTime.now().millisecondsSinceEpoch}$ext';
    final dest = File(p.join(targetDir.path, fileName));
    await src.copy(dest.path);
    return dest.path;
  }

  Future<void> _deleteManagedFileIfUnused(String? path) async {
    if (inMemoryOnly || path == null || path.isEmpty) return;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final managedDir = p.join(docsDir.path, 'rollcall_media');
      if (!p.isWithin(managedDir, path)) return;
      final stillReferenced = _rollcalls.any(
        (r) => r.photoPath == path || r.selfiePath == path,
      );
      if (!stillReferenced) {
        final f = File(path);
        if (f.existsSync()) await f.delete();
      }
    } catch (_) {}
  }

  /// Creates or replaces a Rollcall for [date] (defaults to today).
  /// Returns `(savedModel, wasFirstForDate)` so callers know whether to grant
  /// first-time daily EXP.
  Future<(RollcallModel, bool)> saveRollcall({
    required String photoPath,
    String? selfiePath,
    required String prompt,
    String? caption,
    String? moodId,
    String? locationName,
    DateTime? scheduledAt,
    DateTime? capturedAt,
    String? linkedEntryId,
    DateTime? date,
  }) async {
    final now = _nowBuilder();
    final targetDate = date ?? now;
    final key = dateKeyFor(targetDate);
    final existing = rollcallForDate(targetDate);
    final wasFirstForDate = existing == null;

    final persistedPhoto = await _persistMediaFile(photoPath, 'main');
    final persistedSelfie =
        (selfiePath != null && selfiePath.trim().isNotEmpty)
            ? await _persistMediaFile(selfiePath, 'selfie')
            : null;

    final cleanCaption =
        (caption != null && caption.trim().isNotEmpty) ? caption.trim() : null;
    final cleanLocation =
        (locationName != null && locationName.trim().isNotEmpty)
            ? locationName.trim()
            : null;

    final model = RollcallModel(
      id: existing?.id ?? _rollcallUuid.v4(),
      dateKey: key,
      photoPath: persistedPhoto,
      selfiePath: persistedSelfie,
      prompt: prompt.trim().isEmpty ? promptForDate(targetDate) : prompt.trim(),
      caption: cleanCaption,
      moodId: moodId,
      locationName: cleanLocation,
      scheduledAt: scheduledAt ?? existing?.scheduledAt,
      capturedAt: capturedAt ?? now,
      linkedEntryId: linkedEntryId ?? existing?.linkedEntryId,
      createdAt: existing?.createdAt ?? now,
    );

    if (!inMemoryOnly) {
      final db = await DatabaseHelper().database;
      await db.insert(
        'rollcalls',
        model.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    final oldPhoto = existing?.photoPath;
    final oldSelfie = existing?.selfiePath;

    _rollcalls.removeWhere((r) => r.dateKey == key);
    _rollcalls.add(model);
    _rollcalls.sort((a, b) => b.dateKey.compareTo(a.dateKey));
    notifyListeners();

    if (oldPhoto != null && oldPhoto != persistedPhoto) {
      await _deleteManagedFileIfUnused(oldPhoto);
    }
    if (oldSelfie != null && oldSelfie != persistedSelfie) {
      await _deleteManagedFileIfUnused(oldSelfie);
    }

    return (model, wasFirstForDate);
  }

  Future<void> deleteRollcall(String id) async {
    final existing = _rollcalls.where((r) => r.id == id).firstOrNull;
    if (existing == null) return;
    if (!inMemoryOnly) {
      final db = await DatabaseHelper().database;
      await db.delete('rollcalls', where: 'id = ?', whereArgs: [id]);
    }
    _rollcalls.removeWhere((r) => r.id == id);
    notifyListeners();
    await _deleteManagedFileIfUnused(existing.photoPath);
    await _deleteManagedFileIfUnused(existing.selfiePath);
  }
}
