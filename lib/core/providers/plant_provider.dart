import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlantStage { seedling, sprout, growing, blooming, thriving }

class PlantProvider extends ChangeNotifier {
  static const _kWaterPoints = 'plant_water_points';
  static const _kLastWatered = 'plant_last_watered_date';
  static const _kStreak = 'plant_streak';
  static const _kBestStreak = 'plant_best_streak';

  int _waterPoints = 0;
  String? _lastWateredDate; // YYYY-MM-DD
  int _streak = 0;
  int _bestStreak = 0;

  int get waterPoints => _waterPoints;
  String? get lastWateredDate => _lastWateredDate;
  int get streak => _streak;
  int get bestStreak => _bestStreak;

  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  bool get wateredToday => _lastWateredDate == _todayKey;

  bool get isWilted {
    if (_lastWateredDate == null) return false;
    final last = DateTime.tryParse(_lastWateredDate!);
    if (last == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(last).inDays >= 2;
  }

  PlantStage get stage {
    if (_waterPoints >= 30) return PlantStage.thriving;
    if (_waterPoints >= 18) return PlantStage.blooming;
    if (_waterPoints >= 9) return PlantStage.growing;
    if (_waterPoints >= 3) return PlantStage.sprout;
    return PlantStage.seedling;
  }

  String get stageLabel => switch (stage) {
    PlantStage.seedling => 'seedling',
    PlantStage.sprout => 'sprout',
    PlantStage.growing => 'growing',
    PlantStage.blooming => 'blooming',
    PlantStage.thriving => 'thriving',
  };

  String get stageEmoji => switch (stage) {
    PlantStage.seedling => '🌱',
    PlantStage.sprout => '🌿',
    PlantStage.growing => '🪴',
    PlantStage.blooming => '🌷',
    PlantStage.thriving => '🌸',
  };

  int get nextMilestonePoints => switch (stage) {
    PlantStage.seedling => 3,
    PlantStage.sprout => 9,
    PlantStage.growing => 18,
    PlantStage.blooming => 30,
    PlantStage.thriving => 30,
  };

  double get stageProgress {
    final prev = switch (stage) {
      PlantStage.seedling => 0,
      PlantStage.sprout => 3,
      PlantStage.growing => 9,
      PlantStage.blooming => 18,
      PlantStage.thriving => 30,
    };
    if (stage == PlantStage.thriving) return 1.0;
    final span = nextMilestonePoints - prev;
    return ((_waterPoints - prev) / span).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _waterPoints = prefs.getInt(_kWaterPoints) ?? 0;
    _lastWateredDate = prefs.getString(_kLastWatered);
    _streak = prefs.getInt(_kStreak) ?? 0;
    _bestStreak = prefs.getInt(_kBestStreak) ?? 0;

    // Reset streak if missed > 1 day
    if (_lastWateredDate != null) {
      final last = DateTime.tryParse(_lastWateredDate!);
      if (last != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        if (today.difference(last).inDays > 1) {
          _streak = 0;
          await prefs.setInt(_kStreak, 0);
        }
      }
    }
    notifyListeners();
  }

  Future<bool> waterPlant() async {
    if (wateredToday) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterdayKey = DateFormat(
      'yyyy-MM-dd',
    ).format(today.subtract(const Duration(days: 1)));

    if (_lastWateredDate == yesterdayKey) {
      _streak += 1;
    } else {
      _streak = 1;
    }
    if (_streak > _bestStreak) {
      _bestStreak = _streak;
    }

    _waterPoints += 1;
    _lastWateredDate = _todayKey;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kWaterPoints, _waterPoints);
    await prefs.setString(_kLastWatered, _lastWateredDate!);
    await prefs.setInt(_kStreak, _streak);
    await prefs.setInt(_kBestStreak, _bestStreak);

    notifyListeners();
    return true;
  }
}
