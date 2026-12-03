import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/badge_models.dart';

export '../models/badge_models.dart';

typedef LoadUnlockedBadgesFn = Future<List<UnlockedBadge>> Function();
typedef InsertUnlockedBadgeFn = Future<void> Function(UnlockedBadge badge);
typedef UpdateBadgePinFn = Future<void> Function(String badgeId, bool isPinned);

class BadgeProvider extends ChangeNotifier {
  BadgeProvider({
    DatabaseHelper? dbHelper,
    LoadUnlockedBadgesFn? loadBadges,
    InsertUnlockedBadgeFn? insertBadge,
    UpdateBadgePinFn? updatePin,
  })  : _db = dbHelper ?? DatabaseHelper(),
        _loadBadgesOverride = loadBadges,
        _insertBadgeOverride = insertBadge,
        _updatePinOverride = updatePin;

  static const int maxPinnedBadges = 4;

  final DatabaseHelper _db;
  final LoadUnlockedBadgesFn? _loadBadgesOverride;
  final InsertUnlockedBadgeFn? _insertBadgeOverride;
  final UpdateBadgePinFn? _updatePinOverride;

  final Map<String, UnlockedBadge> _unlocked = {};
  BadgeProgressInput _lastInput = const BadgeProgressInput();

  Map<String, UnlockedBadge> get unlockedMap => Map.unmodifiable(_unlocked);
  BadgeProgressInput get lastInput => _lastInput;
  int get unlockedCount => _unlocked.length;
  int get totalCount => kBadgeCatalog.length;

  int get earnedPoints {
    var sum = 0;
    for (final badge in kBadgeCatalog) {
      if (_unlocked.containsKey(badge.id)) {
        sum += badge.points;
      }
    }
    return sum;
  }

  int get totalPoints {
    var sum = 0;
    for (final badge in kBadgeCatalog) {
      sum += badge.points;
    }
    return sum;
  }

  bool isUnlocked(String badgeId) => _unlocked.containsKey(badgeId);

  UnlockedBadge? unlockedInfo(String badgeId) => _unlocked[badgeId];

  bool isPinned(String badgeId) => _unlocked[badgeId]?.isPinned ?? false;

  int get pinnedCount =>
      _unlocked.values.where((b) => b.isPinned).length;

  List<BadgeDefinition> get previewBadges {
    final unlockedEntries = _unlocked.values.toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) {
          return a.isPinned ? -1 : 1;
        }
        return b.unlockedAt.compareTo(a.unlockedAt);
      });

    final result = <BadgeDefinition>[];
    for (final entry in unlockedEntries) {
      final def = findBadgeById(entry.badgeId);
      if (def != null) {
        result.add(def);
        if (result.length >= maxPinnedBadges) break;
      }
    }
    return result;
  }

  Future<void> load() async {
    final rows = _loadBadgesOverride != null
        ? await _loadBadgesOverride()
        : (await (await _db.database).query(
            'unlocked_badges',
            orderBy: 'unlocked_at DESC',
          ))
            .map(UnlockedBadge.fromMap)
            .toList();

    _unlocked
      ..clear()
      ..addEntries(rows.map((b) => MapEntry(b.badgeId, b)));
    notifyListeners();
  }

  int currentProgressFor(String badgeId, BadgeProgressInput input) {
    return switch (badgeId) {
      // Garden
      'first_sprout' => input.plantTotalWaters,
      'green_thumb' => input.plantBestStreak,
      'first_harvest' => input.plantTotalHarvests,
      'rare_bloom' => input.hasRareOrHigherHarvest ? 1 : 0,
      'flower_collector' => input.unlockedFlowerSpeciesCount,
      // Journal
      'dear_diary' => input.journalCount,
      'storyteller' => input.journalCount,
      'music_soul' => input.journalWithSongCount,
      'voice_keeper' => input.journalWithVoiceCount,
      'memory_keeper' => input.journalWithPhotoCount,
      // Health
      'task_starter' => input.completedTodosCount,
      'productivity_queen' => input.completedTodosCount,
      'habit_builder' => input.bestHabitStreak,
      'unstoppable' => input.bestHabitStreak,
      'well_rounded' => input.activeHabitsCount,
      // Quest
      'lucky_drop' => input.rpgTotalGearCount,
      'geared_up' => input.rpgEquippedSlotsCount,
      'boss_slayer' => input.rpgHighestStage,
      'dragon_tamer' => input.rpgHighestStage,
      'legendary_hero' =>
        (input.rpgWeeklyBossDefeats > 0 || input.rpgHasLegendaryGear) ? 1 : 0,
      _ => 0,
    };
  }

  Future<List<BadgeDefinition>> checkAndUnlock(BadgeProgressInput input) async {
    _lastInput = input;
    final newlyUnlocked = <BadgeDefinition>[];
    final now = DateTime.now();

    for (final badge in kBadgeCatalog) {
      if (_unlocked.containsKey(badge.id)) continue;
      final progress = currentProgressFor(badge.id, input);
      if (progress >= badge.target) {
        final record = UnlockedBadge(
          badgeId: badge.id,
          unlockedAt: now,
        );
        if (_insertBadgeOverride != null) {
          await _insertBadgeOverride(record);
        } else {
          final db = await _db.database;
          await db.insert(
            'unlocked_badges',
            record.toMap(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
        _unlocked[badge.id] = record;
        newlyUnlocked.add(badge);
      }
    }

    notifyListeners();
    return newlyUnlocked;
  }

  Future<bool> togglePin(String badgeId) async {
    final existing = _unlocked[badgeId];
    if (existing == null) return false;

    final nextPin = !existing.isPinned;
    if (nextPin && pinnedCount >= maxPinnedBadges) {
      return false;
    }

    if (_updatePinOverride != null) {
      await _updatePinOverride(badgeId, nextPin);
    } else {
      final db = await _db.database;
      await db.update(
        'unlocked_badges',
        {'is_pinned': nextPin ? 1 : 0},
        where: 'badge_id = ?',
        whereArgs: [badgeId],
      );
    }

    _unlocked[badgeId] = existing.copyWith(isPinned: nextPin);
    notifyListeners();
    return true;
  }
}
