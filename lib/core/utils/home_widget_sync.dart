import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import 'daet_link_parser.dart';
import 'platform_helper.dart';
import 'time_formatter.dart';

/// Queued quick action triggered directly from an Android Home Screen Widget
/// (e.g. tapping `+1` on the Today Media widget while Daeri is closed).
class PendingWidgetAction {
  const PendingWidgetAction({
    required this.type,
    required this.id,
    this.delta = 1,
  });

  final String type;
  final String id;
  final int delta;
}

/// Serializes Daeri's active app theme and widget snapshots (`schedule`,
/// `media`, `habits`, `memories`, `companion`) to native Android Home Screen
/// Widgets, and consumes queued quick actions & deep-link routes.
class HomeWidgetSync {
  HomeWidgetSync._();

  static const _channel = MethodChannel('com.dimsseung.daeri/home_widget');
  static final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  static Timer? _debounceTimer;
  static bool _handlerRegistered = false;
  static void Function(String route)? _onWidgetRoute;

  /// Registers a listener for deep-link routes sent when the user taps any
  /// Android Home Screen Widget while Daeri is already running.
  static void attachRouteListener(void Function(String route) onRoute) {
    _onWidgetRoute = onRoute;
    if (!PlatformHelper.isAndroid || _handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetRoute') {
        final route = call.arguments as String?;
        if (route != null && route.isNotEmpty) {
          _onWidgetRoute?.call(route);
        }
      }
    });
  }

  /// Reads and clears any pending deep-link route delivered via launch Intent.
  static Future<String?> consumeInitialWidgetRoute() async {
    if (!PlatformHelper.isAndroid) return null;
    try {
      final route = await _channel.invokeMethod<String>(
        'consumeInitialWidgetRoute',
      );
      if (route == null || route.trim().isEmpty) return null;
      return route.trim();
    } catch (e) {
      debugPrint('HomeWidgetSync.consumeInitialWidgetRoute skipped: $e');
      return null;
    }
  }

  /// Reads and clears queued widget actions (e.g. `media_increment`).
  static Future<List<PendingWidgetAction>> consumePendingActions() async {
    if (!PlatformHelper.isAndroid) return const [];
    try {
      final raw = await _channel.invokeMethod<String>('consumePendingActions');
      if (raw == null || raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final actions = <PendingWidgetAction>[];
      for (final item in decoded) {
        if (item is Map) {
          final type = (item['type'] ?? '').toString();
          final id = (item['id'] ?? '').toString();
          final delta = (item['delta'] as num?)?.toInt() ?? 1;
          if (type.isNotEmpty && id.isNotEmpty && delta != 0) {
            actions.add(PendingWidgetAction(type: type, id: id, delta: delta));
          }
        }
      }
      return actions;
    } catch (e) {
      debugPrint('HomeWidgetSync.consumePendingActions skipped: $e');
      return const [];
    }
  }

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
    String themeMode = 'light',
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

      final entries =
          <
            ({
              int bucket,
              int minute,
              bool done,
              int priority,
              String title,
              Map<String, dynamic> json,
            })
          >[];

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
      'themeMode': themeMode,
      'updatedAtMs': now.millisecondsSinceEpoch,
      'days': daysMap,
    };
  }

  /// Builds the `today media` widget payload: currently watching/reading items
  /// sorted by most recently updated, with fallback to the latest media items.
  @visibleForTesting
  static Map<String, dynamic> buildMediaPayload({
    required List<MediaEntry> items,
    Map<String, String> localCoverPaths = const {},
    DateTime? anchorDate,
  }) {
    final now = anchorDate ?? DateTime.now();
    final active =
        items
            .where((m) => m.status == 'watching' || m.status == 'reading')
            .toList()
          ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final bool isFallback = active.isEmpty;
    final selected = isFallback
        ? (List<MediaEntry>.from(items)
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)))
              .take(6)
              .toList()
        : active.take(8).toList();

    final list = selected.map((m) {
      final isRead = m.type == 'manga' || m.type == 'book' || m.type == 'read';
      final kindLabel = isRead ? 'read' : 'watch';
      final unit = isRead ? 'ch' : 'ep';
      final statusLabel = switch (m.status) {
        'watching' => isRead ? 'reading' : 'watching',
        'completed' => 'completed',
        'on_hold' => 'on hold',
        'dropped' => 'dropped',
        _ => isRead ? 'plan to read' : 'plan to watch',
      };
      return {
        'id': m.id,
        'title': m.title.trim().toLowerCase(),
        'kind': kindLabel,
        'unit': unit,
        'status': statusLabel,
        'progress': m.progress,
        'total': m.total ?? 0,
        'rating': m.rating ?? 0.0,
        'coverPath': localCoverPaths[m.id] ?? '',
      };
    }).toList();

    return {
      'updatedAtMs': now.millisecondsSinceEpoch,
      'isFallback': isFallback,
      'items': list,
    };
  }

  /// Builds the `daeri habits` widget payload for habits scheduled on [anchorDate].
  @visibleForTesting
  static Map<String, dynamic> buildHabitsPayload({
    required List<HabitModel> habits,
    required Map<String, bool> todayStatus,
    required Map<String, int> todayProgress,
    required int Function(String habitId) streakFor,
    DateTime? anchorDate,
  }) {
    final now = anchorDate ?? DateTime.now();
    final scheduled = habits
        .where((h) => h.isActive && h.isScheduledOn(now))
        .toList();

    final mapped = scheduled.map((h) {
      final done = todayStatus[h.id] == true;
      final progress = todayProgress[h.id] ?? (done ? h.targetCount : 0);
      final streak = streakFor(h.id);
      return (
        done: done,
        name: h.name.trim().toLowerCase(),
        json: {
          'id': h.id,
          'name': h.name.trim().toLowerCase(),
          'icon': h.icon,
          'color': h.color,
          'done': done,
          'progress': progress,
          'target': h.targetCount,
          'unit': (h.unit ?? '').trim().toLowerCase(),
          'streak': streak,
        },
      );
    }).toList()
      ..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        return a.name.compareTo(b.name);
      });

    final doneCount = mapped.where((m) => m.done).length;
    return {
      'dateKey': formatDateKey(now),
      'doneCount': doneCount,
      'totalCount': mapped.length,
      'items': mapped.map((m) => m.json).toList(),
    };
  }

  static String _cleanMemorySnippet(String raw) {
    final stripped = DaetLinkParser.stripLinks(raw)
        .replaceAll(RegExp(r'[*_~`]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .toLowerCase();
    if (stripped.length <= 140) return stripped;
    return '${stripped.substring(0, 137)}...';
  }

  /// Builds the `memory frame` polaroid widget payload from unlocked photo
  /// Daets and Weekly Rollcall entries.
  @visibleForTesting
  static Map<String, dynamic> buildMemoriesPayload({
    required List<EntryModel> entries,
    required List<RollcallModel> rollcalls,
    DateTime? anchorDate,
    bool verifyFilesExist = true,
  }) {
    final now = anchorDate ?? DateTime.now();
    final dateFmt = DateFormat('d MMM yyyy');
    final items = <({bool pinned, DateTime at, Map<String, dynamic> json})>[];

    bool isUsablePath(String path) {
      if (path.trim().isEmpty) return false;
      if (!verifyFilesExist) return true;
      try {
        return File(path).existsSync();
      } catch (_) {
        return false;
      }
    }

    for (final e in entries) {
      if (e.isLockedCapsule || e.imagePaths.isEmpty) continue;
      String? photo;
      for (final candidate in e.imagePaths) {
        if (isUsablePath(candidate)) {
          photo = candidate;
          break;
        }
      }
      if (photo == null) continue;
      items.add((
        pinned: e.isPinned,
        at: e.createdAt,
        json: {
          'id': e.id,
          'kind': 'daet',
          'photoPath': photo,
          'caption': _cleanMemorySnippet(e.body),
          'dateLabel': dateFmt.format(e.createdAt).toLowerCase(),
          'location': (e.locationName ?? '').trim().toLowerCase(),
          'weather': (e.weatherId ?? '').trim().toLowerCase(),
        },
      ));
    }

    for (final r in rollcalls) {
      if (r.photoPaths.isEmpty) continue;
      String? photo;
      for (final candidate in r.photoPaths) {
        if (isUsablePath(candidate)) {
          photo = candidate;
          break;
        }
      }
      if (photo == null) continue;
      final caption = (r.caption ?? '').trim().isNotEmpty
          ? _cleanMemorySnippet(r.caption!)
          : r.prompt.trim().toLowerCase();
      items.add((
        pinned: false,
        at: r.capturedAt,
        json: {
          'id': r.id,
          'kind': 'rollcall',
          'photoPath': photo,
          'caption': caption,
          'dateLabel': dateFmt.format(r.capturedAt).toLowerCase(),
          'location': (r.locationName ?? '').trim().toLowerCase(),
          'weather': '',
        },
      ));
    }

    items.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.at.compareTo(a.at);
    });

    return {
      'dateKey': formatDateKey(now),
      'items': items.take(10).map((e) => e.json).toList(),
    };
  }

  /// Builds the `garden & quest` widget payload combining daily plant status
  /// and Daeri Quest hero / daily bounties progress.
  @visibleForTesting
  static Map<String, dynamic> buildCompanionPayload({
    required String speciesName,
    required String stageLabel,
    required String stageEmoji,
    required bool wateredToday,
    required bool isWilted,
    required int waterPoints,
    required int harvestThreshold,
    required int plantStreak,
    required int heroLevel,
    required int dungeonKeys,
    required int raidKeys,
    required List<DailyBounty> bounties,
    DateTime? anchorDate,
  }) {
    final now = anchorDate ?? DateTime.now();
    final completedCount = bounties
        .where((b) => b.isCompleted || b.claimed)
        .length;
    return {
      'dateKey': formatDateKey(now),
      'plant': {
        'speciesName': speciesName.trim().toLowerCase(),
        'stageLabel': stageLabel.trim().toLowerCase(),
        'stageEmoji': stageEmoji,
        'wateredToday': wateredToday,
        'isWilted': isWilted,
        'waterPoints': waterPoints,
        'harvestThreshold': harvestThreshold,
        'streak': plantStreak,
      },
      'quest': {
        'heroLevel': heroLevel,
        'dungeonKeys': dungeonKeys,
        'raidKeys': raidKeys,
        'completedBounties': completedCount,
        'totalBounties': bounties.length,
        'bounties': bounties
            .map(
              (b) => {
                'id': b.id,
                'title': b.title.toLowerCase(),
                'progress': b.progress,
                'target': b.target,
                'done': b.isCompleted,
                'claimed': b.claimed,
              },
            )
            .toList(),
      },
    };
  }

  /// Builds the unified multi-widget payload pushed to Android SharedPreferences.
  @visibleForTesting
  static Map<String, dynamic> buildAllWidgetsPayload({
    required String themeMode,
    required List<PlanEventModel> events,
    required List<TodoModel> todos,
    required List<MediaEntry> mediaItems,
    required List<HabitModel> habits,
    required Map<String, bool> habitTodayStatus,
    required Map<String, int> habitTodayProgress,
    required int Function(String habitId) habitStreakFor,
    required List<EntryModel> entries,
    required List<RollcallModel> rollcalls,
    required String plantSpeciesName,
    required String plantStageLabel,
    required String plantStageEmoji,
    required bool plantWateredToday,
    required bool plantIsWilted,
    required int plantWaterPoints,
    required int plantHarvestThreshold,
    required int plantStreak,
    required int heroLevel,
    required int dungeonKeys,
    required int raidKeys,
    required List<DailyBounty> dailyBounties,
    Map<String, String> mediaCoverPaths = const {},
    DateTime? anchorDate,
    bool verifyMemoryFilesExist = true,
  }) {
    final now = anchorDate ?? DateTime.now();
    return {
      'themeMode': themeMode,
      'updatedAtMs': now.millisecondsSinceEpoch,
      'schedule': buildSchedulePayload(
        events: events,
        todos: todos,
        themeMode: themeMode,
        anchorDate: now,
      ),
      'media': buildMediaPayload(
        items: mediaItems,
        localCoverPaths: mediaCoverPaths,
        anchorDate: now,
      ),
      'habits': buildHabitsPayload(
        habits: habits,
        todayStatus: habitTodayStatus,
        todayProgress: habitTodayProgress,
        streakFor: habitStreakFor,
        anchorDate: now,
      ),
      'memories': buildMemoriesPayload(
        entries: entries,
        rollcalls: rollcalls,
        anchorDate: now,
        verifyFilesExist: verifyMemoryFilesExist,
      ),
      'companion': buildCompanionPayload(
        speciesName: plantSpeciesName,
        stageLabel: plantStageLabel,
        stageEmoji: plantStageEmoji,
        wateredToday: plantWateredToday,
        isWilted: plantIsWilted,
        waterPoints: plantWaterPoints,
        harvestThreshold: plantHarvestThreshold,
        plantStreak: plantStreak,
        heroLevel: heroLevel,
        dungeonKeys: dungeonKeys,
        raidKeys: raidKeys,
        bounties: dailyBounties,
        anchorDate: now,
      ),
    };
  }

  static Future<Map<String, String>> _resolveMediaCoverPaths(
    List<MediaEntry> items,
  ) async {
    final result = <String, String>{};
    if (!PlatformHelper.isAndroid || items.isEmpty) return result;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final cacheDir = Directory(p.join(dir.path, 'widget_media_cache'));
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }

      final active =
          items
              .where((m) => m.status == 'watching' || m.status == 'reading')
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      final candidates = (active.isNotEmpty
              ? active
              : (List<MediaEntry>.from(items)
                  ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt))))
          .take(6);

      for (final m in candidates) {
        final rawUrl = m.coverUrl?.trim() ?? '';
        if (rawUrl.isEmpty) continue;
        if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
          if (await File(rawUrl).exists()) {
            result[m.id] = rawUrl;
          }
          continue;
        }
        final hash = rawUrl.codeUnits
            .fold<int>(0x811c9dc5, (h, c) => ((h ^ c) * 0x01000193) & 0x7fffffff)
            .toRadixString(16);
        final filePath = p.join(cacheDir.path, 'cover_$hash.jpg');
        final file = File(filePath);
        if (await file.exists() && await file.length() > 0) {
          result[m.id] = filePath;
          continue;
        }
        try {
          await _dio.download(rawUrl, filePath);
          if (await file.exists() && await file.length() > 0) {
            result[m.id] = filePath;
          }
        } catch (_) {
          // Offline or failed cover download — widget gracefully falls back.
        }
      }
    } catch (e) {
      debugPrint('HomeWidgetSync._resolveMediaCoverPaths skipped: $e');
    }
    return result;
  }

  /// Pushes the latest schedule snapshot to Android's Home Screen Widget.
  /// Kept for compatibility with schedule-only callers.
  static Future<void> updateScheduleWidget({
    required List<PlanEventModel> events,
    required List<TodoModel> todos,
    String themeMode = 'light',
  }) async {
    if (!PlatformHelper.isAndroid) return;
    try {
      final payload = buildSchedulePayload(
        events: events,
        todos: todos,
        themeMode: themeMode,
      );
      await _channel.invokeMethod<void>('updateScheduleWidget', {
        'payload': jsonEncode(payload),
        'themeMode': themeMode,
      });
    } catch (e) {
      debugPrint('HomeWidgetSync.updateScheduleWidget skipped: $e');
    }
  }

  /// Debounced unified push for all Daeri Android Home Screen Widgets.
  static void scheduleUpdateAllWidgets({
    required Future<void> Function() push,
    bool immediate = false,
  }) {
    if (!PlatformHelper.isAndroid) return;
    _debounceTimer?.cancel();
    if (immediate) {
      unawaited(push());
      return;
    }
    _debounceTimer = Timer(const Duration(milliseconds: 280), () {
      unawaited(push());
    });
  }

  /// Pushes all widget snapshots and the active app theme mode to Android.
  static Future<void> updateAllWidgets({
    required String themeMode,
    required List<PlanEventModel> events,
    required List<TodoModel> todos,
    required List<MediaEntry> mediaItems,
    required List<HabitModel> habits,
    required Map<String, bool> habitTodayStatus,
    required Map<String, int> habitTodayProgress,
    required int Function(String habitId) habitStreakFor,
    required List<EntryModel> entries,
    required List<RollcallModel> rollcalls,
    required String plantSpeciesName,
    required String plantStageLabel,
    required String plantStageEmoji,
    required bool plantWateredToday,
    required bool plantIsWilted,
    required int plantWaterPoints,
    required int plantHarvestThreshold,
    required int plantStreak,
    required int heroLevel,
    required int dungeonKeys,
    required int raidKeys,
    required List<DailyBounty> dailyBounties,
  }) async {
    if (!PlatformHelper.isAndroid) return;
    try {
      final coverPaths = await _resolveMediaCoverPaths(mediaItems);
      final payload = buildAllWidgetsPayload(
        themeMode: themeMode,
        events: events,
        todos: todos,
        mediaItems: mediaItems,
        habits: habits,
        habitTodayStatus: habitTodayStatus,
        habitTodayProgress: habitTodayProgress,
        habitStreakFor: habitStreakFor,
        entries: entries,
        rollcalls: rollcalls,
        plantSpeciesName: plantSpeciesName,
        plantStageLabel: plantStageLabel,
        plantStageEmoji: plantStageEmoji,
        plantWateredToday: plantWateredToday,
        plantIsWilted: plantIsWilted,
        plantWaterPoints: plantWaterPoints,
        plantHarvestThreshold: plantHarvestThreshold,
        plantStreak: plantStreak,
        heroLevel: heroLevel,
        dungeonKeys: dungeonKeys,
        raidKeys: raidKeys,
        dailyBounties: dailyBounties,
        mediaCoverPaths: coverPaths,
      );
      await _channel.invokeMethod<void>('updateAllWidgets', {
        'payload': jsonEncode(payload),
      });
    } catch (e) {
      debugPrint('HomeWidgetSync.updateAllWidgets skipped: $e');
    }
  }
}
