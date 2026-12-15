import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import 'platform_helper.dart';
import 'time_formatter.dart';

/// Serializes Daeri's daily schedule (Plan events + dated tasks) and pushes it
/// to the native Android Home Screen Widget (`DaeriScheduleWidgetProvider`).
class HomeWidgetSync {
  HomeWidgetSync._();

  static const _channel = MethodChannel('com.dimsseung.daeri/home_widget');

  /// Builds a compact JSON-ready schedule map for a 15-day window
  /// (`anchor - 1 day` through `anchor + 13 days`) sorted in Google Calendar
  /// daily timetable order:
  /// 1. All-day events
  /// 2. Timed events & timed tasks (chronologically by minute of day)
  /// 3. Untimed tasks due that day (pending before done, high-priority first)
  @visibleForTesting
  static Map<String, dynamic> buildSchedulePayload({
    required List<PlanEventModel> events,
    required List<TodoModel> todos,
    DateTime? anchorDate,
    int daysBefore = 1,
    int daysAfter = 13,
  }) {
    final now = anchorDate ?? DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day);
    final daysMap = <String, List<Map<String, dynamic>>>{};

    for (var offset = -daysBefore; offset <= daysAfter; offset++) {
      final day = baseDay.add(Duration(days: offset));
      final dateKey = formatDateKey(day);

      final dayEvents = events.where((e) => e.occursOn(day)).toList();
      final dayTodos = todos.where((t) => t.dueDate == dateKey).toList();

      final entries = <({int bucket, int minute, bool done, int priority, String title, Map<String, dynamic> json})>[];

      for (final e in dayEvents) {
        final isAllDay = e.isAllDay || e.startMinutes == null;
        final timeLabel = isAllDay
            ? 'all day'
            : (e.endTime != null && e.endTime!.isNotEmpty)
                ? '${e.startTime}–${e.endTime}'
                : (e.startTime ?? 'all day');
        final subtitleParts = <String>[];
        if (e.location != null && e.location!.trim().isNotEmpty) {
          subtitleParts.add(e.location!.trim().toLowerCase());
        } else if (e.notes != null && e.notes!.trim().isNotEmpty) {
          subtitleParts.add(e.notes!.trim().toLowerCase());
        }

        entries.add((
          bucket: isAllDay ? 0 : 1,
          minute: isAllDay ? 0 : (e.startMinutes ?? 0),
          done: false,
          priority: 0,
          title: e.title.toLowerCase(),
          json: {
            'kind': 'event',
            'title': e.title.toLowerCase(),
            'time': timeLabel,
            'subtitle': subtitleParts.join(' · '),
            'color': e.color,
            'isDone': false,
            'isAllDay': isAllDay,
            'priority': 0,
          },
        ));
      }

      for (final t in dayTodos) {
        final mins = t.dueTimeMinutes;
        final hasTime = mins != null;
        final timeLabel = hasTime ? (t.dueTime ?? 'task') : 'task';
        final subtitleParts = <String>[];
        if (t.subtasks.isNotEmpty) {
          final doneCount = t.subtasks.where((s) => s.isDone).length;
          subtitleParts.add('$doneCount/${t.subtasks.length} steps');
        } else if (t.notes != null && t.notes!.trim().isNotEmpty) {
          subtitleParts.add(t.notes!.trim().toLowerCase());
        }
        if (t.priority >= 1 && !t.isDone) {
          subtitleParts.insert(0, 'important');
        }

        final color = t.priority >= 1
            ? AppColors.roseDark.toARGB32()
            : AppColors.lavenderDark.toARGB32();

        entries.add((
          bucket: hasTime ? 1 : 2,
          minute: hasTime ? mins : (24 * 60),
          done: t.isDone,
          priority: t.priority,
          title: t.title.toLowerCase(),
          json: {
            'kind': 'task',
            'title': t.title.toLowerCase(),
            'time': timeLabel,
            'subtitle': subtitleParts.join(' · '),
            'color': color,
            'isDone': t.isDone,
            'isAllDay': !hasTime,
            'priority': t.priority,
          },
        ));
      }

      entries.sort((a, b) {
        if (a.bucket != b.bucket) return a.bucket.compareTo(b.bucket);
        if (a.bucket == 1 && a.minute != b.minute) {
          return a.minute.compareTo(b.minute);
        }
        if (a.done != b.done) return a.done ? 1 : -1;
        if (a.priority != b.priority) return b.priority.compareTo(a.priority);
        return a.title.compareTo(b.title);
      });

      daysMap[dateKey] = entries.map((e) => e.json).toList();
    }

    return {
      'updatedAtMs': now.millisecondsSinceEpoch,
      'days': daysMap,
    };
  }

  /// Pushes the latest schedule snapshot to Android's Home Screen Widget.
  /// Safe no-op on non-Android platforms and headless tests.
  static Future<void> updateScheduleWidget({
    required List<PlanEventModel> events,
    required List<TodoModel> todos,
  }) async {
    if (!PlatformHelper.isAndroid) return;
    try {
      final payload = buildSchedulePayload(events: events, todos: todos);
      await _channel.invokeMethod<void>('updateScheduleWidget', {
        'payload': jsonEncode(payload),
      });
    } catch (e) {
      debugPrint('HomeWidgetSync.updateScheduleWidget skipped: $e');
    }
  }
}
