import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../utils/notification_service.dart';

class PlanEventProvider extends ChangeNotifier {
  PlanEventProvider({
    this.inMemoryOnly = false,
    List<PlanEventModel>? initialEvents,
  }) {
    if (initialEvents != null) {
      _events = List<PlanEventModel>.from(initialEvents);
    }
  }

  final bool inMemoryOnly;
  final _db = DatabaseHelper();
  final _uuid = const Uuid();

  List<PlanEventModel> _events = [];
  bool _isLoading = false;

  List<PlanEventModel> get events => List.unmodifiable(_events);
  bool get isLoading => _isLoading;

  Future<void> loadEvents() async {
    if (inMemoryOnly) return;
    _isLoading = true;
    notifyListeners();
    final db = await _db.database;
    final rows = await db.query(
      'plan_events',
      orderBy: 'start_date ASC, start_time ASC, created_at DESC',
    );
    _events = rows.map(PlanEventModel.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  List<PlanEventModel> eventsForDate(DateTime date) {
    final matched = _events.where((e) => e.occursOn(date)).toList();
    matched.sort((a, b) {
      if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
      final am = a.startMinutes ?? 0;
      final bm = b.startMinutes ?? 0;
      if (am != bm) return am.compareTo(bm);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return matched;
  }

  Future<PlanEventModel?> addEvent({
    required String title,
    String? notes,
    String? location,
    required String startDate,
    String? endDate,
    String? startTime,
    String? endTime,
    bool isAllDay = true,
    int? color,
    List<String> tags = const [],
    String? recurrence,
    int? reminderMinutesBefore,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;
    final event = PlanEventModel(
      id: _uuid.v4(),
      title: trimmed,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
      location: location?.trim().isEmpty == true ? null : location?.trim(),
      startDate: startDate,
      endDate: (endDate != null && endDate.compareTo(startDate) > 0)
          ? endDate
          : null,
      startTime: isAllDay ? null : startTime,
      endTime: isAllDay ? null : endTime,
      isAllDay: isAllDay,
      color: color ?? AppColors.dustyRose.toARGB32(),
      tags: tags,
      recurrence: recurrence,
      reminderMinutesBefore: reminderMinutesBefore,
      createdAt: DateTime.now(),
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('plan_events', event.toMap());
    }
    _events.add(event);
    notifyListeners();
    if (!inMemoryOnly && event.reminderMinutesBefore != null) {
      await NotificationService.schedulePlanEventReminder(
        event,
        requestPermissionIfNeeded: true,
      );
    }
    return event;
  }

  Future<void> updateEvent(PlanEventModel updated) async {
    final idx = _events.indexWhere((e) => e.id == updated.id);
    if (idx < 0) return;
    final sanitized = updated.copyWith(
      clearEndDate: updated.endDate == null ||
          updated.endDate!.compareTo(updated.startDate) <= 0,
      clearStartTime: updated.isAllDay,
      clearEndTime: updated.isAllDay,
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.update(
        'plan_events',
        sanitized.toMap(),
        where: 'id = ?',
        whereArgs: [sanitized.id],
      );
    }
    _events[idx] = sanitized;
    notifyListeners();
    if (!inMemoryOnly) {
      await NotificationService.schedulePlanEventReminder(
        sanitized,
        requestPermissionIfNeeded: sanitized.reminderMinutesBefore != null,
      );
    }
  }

  Future<void> deleteEvent(String id) async {
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete('plan_events', where: 'id = ?', whereArgs: [id]);
    }
    _events.removeWhere((e) => e.id == id);
    notifyListeners();
    if (!inMemoryOnly) {
      await NotificationService.cancelPlanEventReminder(id);
    }
  }
}
