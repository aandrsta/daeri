import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../utils/time_formatter.dart';
import 'journal_provider.dart';

const _rollcallUuid = Uuid();

const List<String> kRollcallPrompts = [
  'highlights from this week',
  'little moments worth keeping',
  'best frames of the week',
  'what made you smile this week?',
  'your week in snapshots',
  'cozy corners & quiet pauses',
  'food, drinks & small treats this week',
  'people, pets & places this week',
  'unfiltered recap of the week',
  'colors & skies from this week',
  'favorite memories from the past 7 days',
  'proof of life · weekly edition',
  'soft moments before the week ends',
  'small wins & everyday scenes',
  'favorite photos from your daets',
  'things you want to remember later',
  'weekend & weekday highlights',
  'tiny details that defined your week',
];

/// Represents a photo previously uploaded inside Daeri (entries or replies).
class UploadedDaeriPhoto {
  const UploadedDaeriPhoto({required this.path, required this.createdAt});

  final String path;
  final DateTime createdAt;
}

/// Filter by the posting date of each daet or reply before deduplicating paths.
List<UploadedDaeriPhoto> collectUploadedDaeriPhotos(
  JournalProvider journal, {
  required DateTime weekStart,
  bool checkFileExists = true,
}) {
  final targetKey = formatWeekKey(weekStart);
  final dates = <String, DateTime>{};
  void collect(List<String> paths, DateTime createdAt) {
    if (paths.isEmpty || formatWeekKey(createdAt.toLocal()) != targetKey) {
      return;
    }
    for (final raw in paths) {
      final path = raw.trim();
      if (path.isEmpty) continue;
      final previous = dates[path];
      if (previous == null || previous.isBefore(createdAt)) {
        dates[path] = createdAt;
      }
    }
  }

  for (final entry in journal.entries) {
    if (entry.isLockedCapsule) continue;
    collect(entry.imagePaths, entry.createdAt);
    for (final reply in journal.repliesFor(entry.id)) {
      collect(reply.imagePaths, reply.createdAt);
    }
  }
  return [
    for (final photo in dates.entries)
      if (!checkFileExists || File(photo.key).existsSync())
        UploadedDaeriPhoto(path: photo.key, createdAt: photo.value),
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

class RollcallProvider extends ChangeNotifier {
  RollcallProvider({
    this.inMemoryOnly = false,
    List<RollcallModel>? initialRollcalls,
    DateTime Function()? nowBuilder,
  }) : _nowBuilder = nowBuilder ?? DateTime.now {
    if (initialRollcalls != null) {
      _rollcalls = List<RollcallModel>.from(initialRollcalls)
        ..sort((a, b) => b.weekKey.compareTo(a.weekKey));
    }
  }

  static const String _kDismissedBannerWeek = 'rollcall_banner_dismissed_week';

  final bool inMemoryOnly;
  final DateTime Function() _nowBuilder;

  List<RollcallModel> _rollcalls = [];
  final _savingWeeks = <String>{};
  bool _isLoading = false;
  String? _dismissedBannerWeekKey;

  List<RollcallModel> get rollcalls => List.unmodifiable(_rollcalls);
  bool get isLoading => _isLoading;

  DateTime get now => _nowBuilder();

  static DateTime weekStartFor(DateTime date) => startOfWeek(date);
  static DateTime weekEndFor(DateTime date) => endOfWeek(date);
  static String weekKeyFor(DateTime date) => formatWeekKey(date);

  DateTime get currentWeekStart => weekStartFor(_nowBuilder());
  String get currentWeekKey => weekKeyFor(_nowBuilder());

  /// Weekly Rollcall is open for creation on Sundays only.
  bool get isRollcallDay => _nowBuilder().weekday == DateTime.sunday;

  /// Days remaining until Sunday (`0` on Sunday, `1` on Saturday, .. `6` on Mon).
  int get daysUntilSunday => (DateTime.sunday - _nowBuilder().weekday + 7) % 7;

  /// The Sunday that closes the current Monday–Sunday week.
  DateTime get upcomingSunday => currentWeekStart.add(const Duration(days: 6));

  bool canCreateWeek(DateTime date) =>
      isRollcallDay &&
      !weekStartFor(date).isAfter(currentWeekStart) &&
      rollcallForDate(date) == null;

  RollcallModel? get currentWeekRollcall => rollcallForDate(_nowBuilder());

  bool get hasCompletedThisWeek => currentWeekRollcall != null;

  bool get isBannerDismissedThisWeek =>
      _dismissedBannerWeekKey == currentWeekKey;

  bool get shouldShowHomeBanner =>
      isRollcallDay && !hasCompletedThisWeek && !isBannerDismissedThisWeek;

  int get totalPhotosCount =>
      _rollcalls.fold<int>(0, (sum, r) => sum + r.photoCount);

  RollcallModel? rollcallForDate(DateTime date) =>
      rollcallForWeekKey(weekKeyFor(date));

  RollcallModel? rollcallForWeekKey(String weekKey) {
    for (final item in _rollcalls) {
      if (item.weekKey == weekKey) return item;
    }
    return null;
  }

  /// Returns all weekly rollcalls whose Monday–Sunday span overlaps `(year, month)`.
  List<RollcallModel> rollcallsForMonth(int year, int month) {
    return _rollcalls
        .where((r) {
          final start = r.weekStart;
          final end = r.weekEnd;
          return (start.year == year && start.month == month) ||
              (end.year == year && end.month == month);
        })
        .toList(growable: false);
  }

  /// Returns the distinct Monday week-start dates overlapping `(year, month)`,
  /// ordered newest-first, optionally omitting future weeks after `currentWeekStart`.
  static List<DateTime> weeksInMonth(
    int year,
    int month, {
    DateTime? maxWeekStart,
  }) {
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);
    var cursor = startOfWeek(firstDay);
    final endLimit = startOfWeek(lastDay);
    final weeks = <DateTime>[];
    while (!cursor.isAfter(endLimit)) {
      if (maxWeekStart == null || !cursor.isAfter(maxWeekStart)) {
        weeks.add(cursor);
      }
      cursor = cursor.add(const Duration(days: 7));
    }
    return weeks.reversed.toList(growable: false);
  }

  /// Deterministic weekly prompt seeded by the week's Monday date, with optional
  /// [offset] for shuffling before saving.
  static String promptForWeek(DateTime dateInWeek, {int offset = 0}) {
    final monday = startOfWeek(dateInWeek);
    final seed = monday.year * 10000 + monday.month * 100 + monday.day;
    final idx = ((seed * 31 + offset) % kRollcallPrompts.length).abs();
    return kRollcallPrompts[idx];
  }

  /// Consecutive weeks with a Rollcall ending this week (or last week if this
  /// week is still open so the streak does not look broken mid-week).
  int get currentStreak {
    if (_rollcalls.isEmpty) return 0;
    final weekKeys = {for (final r in _rollcalls) r.weekKey};
    var cursor = currentWeekStart;
    if (!weekKeys.contains(weekKeyFor(cursor))) {
      cursor = cursor.subtract(const Duration(days: 7));
      if (!weekKeys.contains(weekKeyFor(cursor))) return 0;
    }
    var streak = 0;
    while (weekKeys.contains(weekKeyFor(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 7));
    }
    return streak;
  }

  /// Longest consecutive weekly Rollcall streak across all saved history.
  int get longestStreak {
    if (_rollcalls.isEmpty) return 0;
    final sortedWeeks =
        _rollcalls
            .map((r) => DateTime.tryParse(r.weekKey))
            .whereType<DateTime>()
            .map(startOfWeek)
            .toSet()
            .toList()
          ..sort();
    if (sortedWeeks.isEmpty) return 0;

    var best = 1;
    var current = 1;
    for (var i = 1; i < sortedWeeks.length; i++) {
      final diffDays = sortedWeeks[i].difference(sortedWeeks[i - 1]).inDays;
      if (diffDays == 7) {
        current++;
        if (current > best) best = current;
      } else if (diffDays > 7) {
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
      _dismissedBannerWeekKey = prefs.getString(_kDismissedBannerWeek);

      final db = await DatabaseHelper().database;
      final rows = await db.query('rollcalls', orderBy: 'date_key DESC');
      _rollcalls = rows.map(RollcallModel.fromMap).toList()
        ..sort((a, b) => b.weekKey.compareTo(a.weekKey));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> dismissBannerForThisWeek() async {
    _dismissedBannerWeekKey = currentWeekKey;
    notifyListeners();
    if (inMemoryOnly) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kDismissedBannerWeek, currentWeekKey);
  }

  /// Copies an uploaded photo into persistent
  /// `rollcall_media/` storage so cache sweeps or deleting a Daet cannot break
  /// Rollcall history, and `.zip` backups capture every frame.
  Future<String> _persistMediaFile(String sourcePath, int index) async {
    if (inMemoryOnly) return sourcePath;
    final src = File(sourcePath);

    final docsDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(docsDir.path, 'rollcall_media'));
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }
    if (p.isWithin(targetDir.path, sourcePath)) {
      return sourcePath;
    }
    final ext = p.extension(sourcePath).isEmpty
        ? '.jpg'
        : p.extension(sourcePath);
    final uniq = _rollcallUuid.v4().substring(0, 6);
    final fileName =
        'rollcall_${DateTime.now().millisecondsSinceEpoch}_${index}_$uniq$ext';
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
        (r) => r.photoPaths.contains(path),
      );
      if (stillReferenced) return;
      // Older rollcalls shared their managed files with timeline posts.
      final db = await DatabaseHelper().database;
      final encodedPath = jsonEncode(path);
      final references = await db.rawQuery(
        '''
        SELECT 1 FROM entries WHERE instr(image_path, ?) > 0
        UNION ALL
        SELECT 1 FROM entry_replies WHERE instr(image_path, ?) > 0
        LIMIT 1
      ''',
        [encodedPath, encodedPath],
      );
      if (references.isNotEmpty) return;
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
  }

  /// Creates one rollcall per week. Recheck uploads in case the journal changed
  /// while the photo picker was open.
  Future<RollcallModel> saveRollcall({
    required JournalProvider journal,
    required List<String> photoPaths,
    required String prompt,
    String? caption,
    String? locationName,
    DateTime? capturedAt,
    DateTime? weekDate,
  }) async {
    final cleanedInput = <String>[];
    for (final raw in photoPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty || cleanedInput.contains(trimmed)) continue;
      cleanedInput.add(trimmed);
      if (cleanedInput.length >= kRollcallMaxPhotos) break;
    }
    if (cleanedInput.isEmpty) {
      throw ArgumentError('rollcall requires at least 1 photo');
    }

    final currentNow = _nowBuilder();
    final targetWeekStart = weekStartFor(weekDate ?? currentNow);
    final key = formatDateKey(targetWeekStart);
    if (!canCreateWeek(targetWeekStart) || !_savingWeeks.add(key)) {
      throw StateError('rollcall unavailable for this week');
    }
    try {
      final photoDates = {
        for (final photo in collectUploadedDaeriPhotos(
          journal,
          weekStart: targetWeekStart,
          checkFileExists: !inMemoryOnly,
        ))
          photo.path: photo.createdAt,
      };
      if (!cleanedInput.every(photoDates.containsKey)) {
        throw ArgumentError('select photos uploaded during this week');
      }

      final persistedPhotos = <String>[];
      for (var i = 0; i < cleanedInput.length; i++) {
        persistedPhotos.add(await _persistMediaFile(cleanedInput[i], i));
      }

      final cleanCaption = (caption != null && caption.trim().isNotEmpty)
          ? caption.trim()
          : null;
      final cleanLocation =
          (locationName != null && locationName.trim().isNotEmpty)
          ? locationName.trim()
          : null;

      final model = RollcallModel(
        id: _rollcallUuid.v4(),
        weekKey: key,
        photoPaths: persistedPhotos,
        photoDates: {
          for (var i = 0; i < cleanedInput.length; i++)
            persistedPhotos[i]: photoDates[cleanedInput[i]]!,
        },
        prompt: prompt.trim().isEmpty
            ? promptForWeek(targetWeekStart)
            : prompt.trim(),
        caption: cleanCaption,
        locationName: cleanLocation,
        capturedAt: capturedAt ?? currentNow,
        createdAt: currentNow,
      );

      if (!inMemoryOnly) {
        final db = await DatabaseHelper().database;
        await db.insert('rollcalls', model.toMap());
      }

      _rollcalls.add(model);
      _rollcalls.sort((a, b) => b.weekKey.compareTo(a.weekKey));
      notifyListeners();
      return model;
    } finally {
      _savingWeeks.remove(key);
    }
  }

  /// Record the optional timeline post without replacing the rollcall or photos.
  Future<void> linkDaet(String id, String entryId) async {
    final item = _rollcalls.firstWhere((r) => r.id == id);
    if (item.linkedEntryId != null) return;
    if (!inMemoryOnly) {
      final db = await DatabaseHelper().database;
      await db.update(
        'rollcalls',
        {'linked_entry_id': entryId},
        where: 'id = ? AND linked_entry_id IS NULL',
        whereArgs: [id],
      );
    }
    final index = _rollcalls.indexOf(item);
    if (index < 0) return;
    _rollcalls[index] = item.copyWith(linkedEntryId: entryId);
    notifyListeners();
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
    for (final path in existing.photoPaths) {
      await _deleteManagedFileIfUnused(path);
    }
  }
}
