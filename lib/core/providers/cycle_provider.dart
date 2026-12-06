import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';

enum CyclePhase { menstruation, follicular, ovulation, luteal, unknown }

class CycleHistoryRecord {
  const CycleHistoryRecord({
    required this.startDate,
    this.endDate,
    required this.periodDurationDays,
    this.cycleLengthDays,
  });

  final String startDate;
  final String? endDate;
  final int periodDurationDays;
  final int? cycleLengthDays;
}

class CyclePhaseTip {
  const CyclePhaseTip({
    required this.title,
    required this.body,
    required this.selfCare,
  });

  final String title;
  final String body;
  final List<String> selfCare;
}

class CycleProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  final _uuid = const Uuid();

  List<CycleLog> _logs = [];
  bool _isLoading = false;

  List<CycleLog> get logs => _logs;
  bool get isLoading => _isLoading;

  Future<void> loadLogs() async {
    _isLoading = true;
    notifyListeners();
    final db = await _db.database;
    final rows = await db.query('cycle_logs', orderBy: 'start_date DESC');
    _logs = rows.map(CycleLog.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addLog({
    required String startDate,
    String? endDate,
    String? flow,
    List<String> symptoms = const [],
    String? notes,
  }) async {
    final log = CycleLog(
      id: _uuid.v4(),
      startDate: startDate,
      endDate: endDate,
      flow: flow,
      symptoms: symptoms,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert('cycle_logs', log.toMap());
    _logs.insert(0, log);
    _logs.sort((a, b) => b.startDate.compareTo(a.startDate));
    notifyListeners();
  }

  Future<void> deleteLog(String id) async {
    final db = await _db.database;
    await db.delete('cycle_logs', where: 'id = ?', whereArgs: [id]);
    _logs.removeWhere((l) => l.id == id);
    notifyListeners();
  }

  /// Only logs that represent actual period starts (have flow or date range).
  List<CycleLog> get _periodLogs =>
      _logs.where((l) => l.flow != null || l.endDate != null).toList()
        ..sort((a, b) => b.startDate.compareTo(a.startDate));

  /// Valid cycle intervals (in days) ordered from most recent to oldest.
  List<int> get _cycleIntervals {
    final pLogs = _periodLogs;
    if (pLogs.length < 2) return const [];
    final intervals = <int>[];
    for (int i = 0; i < pLogs.length - 1; i++) {
      final newer = DateTime.tryParse(pLogs[i].startDate);
      final older = DateTime.tryParse(pLogs[i + 1].startDate);
      if (newer != null && older != null) {
        final diff = newer.difference(older).inDays;
        if (diff >= 15 && diff <= 60) {
          intervals.add(diff);
        }
      }
    }
    return intervals;
  }

  /// Recency-weighted cycle length with Bayesian shrinkage toward 28 days.
  /// Adapts as more cycles are logged while preventing single outliers from
  /// skewing predictions when history is short.
  int get averageCycleLength {
    final intervals = _cycleIntervals;
    if (intervals.isEmpty) return 28;

    const double priorMean = 28.0;
    const double priorWeight = 1.0;
    const double decay = 0.75;

    double weightedSum = priorMean * priorWeight;
    double totalWeight = priorWeight;
    double weight = 1.0;

    for (final days in intervals) {
      weightedSum += days * weight;
      totalWeight += weight;
      weight *= decay;
    }

    return (weightedSum / totalWeight).round().clamp(15, 60);
  }

  /// Estimated ± variability (standard deviation in days) once >= 2 cycles exist.
  int? get cycleVariabilityDays {
    final intervals = _cycleIntervals;
    if (intervals.length < 2) return null;
    final mean = intervals.reduce((a, b) => a + b) / intervals.length;
    final variance =
        intervals
            .map((d) => math.pow(d - mean, 2))
            .reduce((a, b) => a + b) /
        intervals.length;
    return math.sqrt(variance).round();
  }

  int get averagePeriodDuration {
    final pLogs = _periodLogs;
    if (pLogs.isEmpty) return 5;
    int sum = 0;
    int count = 0;
    for (final l in pLogs) {
      if (l.endDate != null) {
        final s = DateTime.tryParse(l.startDate);
        final e = DateTime.tryParse(l.endDate!);
        if (s != null && e != null) {
          final dur = e.difference(s).inDays + 1;
          if (dur >= 1 && dur <= 14) {
            sum += dur;
            count++;
          }
        }
      }
    }
    return count == 0 ? 5 : (sum / count).round();
  }

  DateTime? get lastPeriodStart {
    final pLogs = _periodLogs;
    if (pLogs.isEmpty) return null;
    return DateTime.tryParse(pLogs.first.startDate);
  }

  int? get currentCycleDay {
    final start = lastPeriodStart;
    if (start == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(start).inDays + 1;
    return diff > 0 ? diff : null;
  }

  DateTime? get predictedNextPeriod {
    final start = lastPeriodStart;
    if (start == null) return null;
    return start.add(Duration(days: averageCycleLength));
  }

  CyclePhase phaseForDate(DateTime date) {
    final target = DateTime(date.year, date.month, date.day);
    final pLogs = _periodLogs;
    if (pLogs.isEmpty) return CyclePhase.unknown;

    // Check explicit logged period ranges first
    for (final l in pLogs) {
      final s = DateTime.tryParse(l.startDate);
      if (s == null) continue;
      final e = l.endDate != null
          ? DateTime.tryParse(l.endDate!)
          : s.add(Duration(days: averagePeriodDuration - 1));
      if (e != null && !target.isBefore(s) && !target.isAfter(e)) {
        return CyclePhase.menstruation;
      }
    }

    final start = lastPeriodStart;
    if (start == null) return CyclePhase.unknown;
    final diff = target.difference(start).inDays;
    if (diff < 0) return CyclePhase.unknown;

    final cycleLen = averageCycleLength;
    final dayInCycle = (diff % cycleLen) + 1;
    final periodDur = averagePeriodDuration;
    final ovulationDay = (cycleLen - 14).clamp(periodDur + 2, cycleLen - 4);

    if (dayInCycle <= periodDur) return CyclePhase.menstruation;
    if ((dayInCycle - ovulationDay).abs() <= 2) return CyclePhase.ovulation;
    if (dayInCycle < ovulationDay) return CyclePhase.follicular;
    return CyclePhase.luteal;
  }

  /// Logs that are daily symptom check-ins (no period flow / end date).
  List<CycleLog> get dailySymptomLogs =>
      _logs.where((l) => l.flow == null && l.endDate == null).toList()
        ..sort((a, b) => b.startDate.compareTo(a.startDate));

  /// Quick-log daily symptoms outside of period days.
  Future<void> logDailySymptoms({
    required String date,
    required List<String> symptoms,
    String? notes,
  }) async {
    await addLog(
      startDate: date,
      endDate: null,
      flow: null,
      symptoms: symptoms,
      notes: notes,
    );
  }

  /// True if the date falls in the predicted fertile window (ovulation -4 to +1).
  bool isFertileDate(DateTime date) {
    final start = lastPeriodStart;
    if (start == null) return false;
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(start).inDays;
    if (diff < 0) return false;
    final cycleLen = averageCycleLength;
    final dayInCycle = (diff % cycleLen) + 1;
    final periodDur = averagePeriodDuration;
    final ovulationDay = (cycleLen - 14).clamp(periodDur + 2, cycleLen - 4);
    return dayInCycle >= (ovulationDay - 4) && dayInCycle <= (ovulationDay + 1);
  }

  /// Historical period entries paired with their cycle length for comparison.
  List<CycleHistoryRecord> get cycleHistory {
    final pLogs = _periodLogs;
    final records = <CycleHistoryRecord>[];
    for (int i = 0; i < pLogs.length; i++) {
      final log = pLogs[i];
      final s = DateTime.tryParse(log.startDate);
      final e = log.endDate != null ? DateTime.tryParse(log.endDate!) : null;
      final dur = (s != null && e != null)
          ? (e.difference(s).inDays + 1).clamp(1, 14)
          : averagePeriodDuration;
      int? cycleLen;
      if (i > 0 && s != null) {
        final newer = DateTime.tryParse(pLogs[i - 1].startDate);
        if (newer != null) {
          final diff = newer.difference(s).inDays;
          if (diff >= 15 && diff <= 60) {
            cycleLen = diff;
          }
        }
      }
      records.add(
        CycleHistoryRecord(
          startDate: log.startDate,
          endDate: log.endDate,
          periodDurationDays: dur,
          cycleLengthDays: cycleLen,
        ),
      );
    }
    return records;
  }

  static CyclePhaseTip tipForPhase(CyclePhase phase) => switch (phase) {
    CyclePhase.menstruation => const CyclePhaseTip(
      title: 'gentle rest phase',
      body: 'energy dips naturally right now. keep things slow, warm, and cozy.',
      selfCare: ['warm tea', 'light stretch', 'extra sleep', 'iron-rich foods'],
    ),
    CyclePhase.follicular => const CyclePhaseTip(
      title: 'rising energy phase',
      body: 'estrogen is climbing — great window for planning, learning, and fresh starts.',
      selfCare: ['brainstorm ideas', 'try new habits', 'brisk walk', 'fresh greens'],
    ),
    CyclePhase.ovulation => const CyclePhaseTip(
      title: 'peak glow & fertile window',
      body: 'social battery and focus tend to peak here. stay hydrated and enjoy the momentum.',
      selfCare: ['connect with friends', 'big tasks', 'hydrate well', 'light cardio'],
    ),
    CyclePhase.luteal => const CyclePhaseTip(
      title: 'wind-down phase',
      body: 'progesterone rises and pms may appear. prioritize comfort and clear boundaries.',
      selfCare: ['cozy meals', 'journal feelings', 'magnesium snacks', 'early bedtime'],
    ),
    CyclePhase.unknown => const CyclePhaseTip(
      title: 'track to unlock insights',
      body: 'log your period dates to see phase tips, fertile window, and cycle trends.',
      selfCare: ['log start date', 'track symptoms', 'stay hydrated'],
    ),
  };
}
