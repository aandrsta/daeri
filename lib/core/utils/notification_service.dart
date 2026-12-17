import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import 'platform_helper.dart';

class ReminderConfig {
  const ReminderConfig({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  final bool enabled;
  final int hour;
  final int minute;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class RollcallReminderConfig {
  const RollcallReminderConfig({
    required this.enabled,
    this.weekday = DateTime.sunday,
    this.hour = 19,
    this.minute = 0,
  });

  final bool enabled;
  /// Rollcall reminder is fixed to Sunday (`DateTime.sunday`).
  final int weekday;
  final int hour;
  final int minute;

  String get weekdayLabel => 'sun';

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get summaryLabel => 'sun · $formattedTime';

  RollcallReminderConfig copyWith({
    bool? enabled,
    int? weekday,
    int? hour,
    int? minute,
  }) => RollcallReminderConfig(
    enabled: enabled ?? this.enabled,
    weekday: DateTime.sunday,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
  );
}

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _tzInitialized = false;

  static const String _channelId = 'daeri_reminders_v2';
  static const String _channelName = 'daeri reminders';
  static const String _channelDesc =
      'daily plant watering, habit check-in, and cycle reminders';

  static const int _plantId = 1001;
  static const int _habitId = 1002;
  static const int _cycleId = 1003;
  static const int _rollcallId = 1004;
  static const int _testId = 1099;

  static const _kPlantEnabled = 'rem_plant_enabled';
  static const _kPlantHour = 'rem_plant_hour';
  static const _kPlantMin = 'rem_plant_min';

  static const _kHabitEnabled = 'rem_habit_enabled';
  static const _kHabitHour = 'rem_habit_hour';
  static const _kHabitMin = 'rem_habit_min';

  static const _kCycleEnabled = 'rem_cycle_enabled';
  static const _kCycleHour = 'rem_cycle_hour';
  static const _kCycleMin = 'rem_cycle_min';

  static const _kRollcallEnabled = 'rem_rollcall_enabled';
  static const _kRollcallWeekday = 'rem_rollcall_weekday';
  static const _kRollcallHour = 'rem_rollcall_fixed_hour';
  static const _kRollcallMin = 'rem_rollcall_fixed_min';

  static const List<String> _preferredTimezones = [
    'Asia/Jakarta',
    'Asia/Makassar',
    'Asia/Jayapura',
    'Asia/Singapore',
    'Asia/Kuala_Lumpur',
    'Asia/Bangkok',
    'Asia/Tokyo',
    'Asia/Seoul',
    'Asia/Manila',
    'Australia/Sydney',
    'Europe/London',
    'America/New_York',
    'America/Los_Angeles',
    'UTC',
  ];

  /// Initializes timezone database and resolves [tz.local] to match the
  /// device's current UTC offset (works 100% offline).
  static tz.Location resolveLocalLocation({Duration? offset}) {
    if (!_tzInitialized) {
      tz.initializeTimeZones();
      _tzInitialized = true;
    }
    final targetMs = (offset ?? DateTime.now().timeZoneOffset).inMilliseconds;
    final locations = tz.timeZoneDatabase.locations;

    for (final name in _preferredTimezones) {
      final loc = locations[name];
      if (loc != null && loc.currentTimeZone.offset == targetMs) {
        return loc;
      }
    }
    for (final loc in locations.values) {
      if (loc.currentTimeZone.offset == targetMs) {
        return loc;
      }
    }
    return tz.UTC;
  }

  static NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

  static Future<void> init() async {
    if (_initialized) return;
    if (!PlatformHelper.isMobile) return;
    try {
      final localLoc = resolveLocalLocation();
      tz.setLocalLocation(localLoc);
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );

      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService.init skipped: $e');
    }
  }

  /// Requests runtime notification permission (Android 13+ & iOS) and
  /// checks exact-alarm eligibility without blocking when unavailable.
  static Future<bool> requestPermissions() async {
    await init();
    if (!_initialized) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        // Best-effort exact alarm request on Android 12+; falls back cleanly
        // to inexactAllowWhileIdle if user declines or OS restricts it.
        try {
          final canExact = await androidImpl.canScheduleExactNotifications();
          if (canExact == false) {
            await androidImpl.requestExactAlarmsPermission();
          }
        } catch (_) {}
        return granted ?? true;
      }

      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosImpl != null) {
        final granted = await iosImpl.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (e) {
      debugPrint('NotificationService.requestPermissions error: $e');
      return false;
    }
  }

  static Future<AndroidScheduleMode> _bestAndroidScheduleMode({
    bool preferAlarmClock = false,
  }) async {
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await androidImpl?.canScheduleExactNotifications();
      if (canExact == true) {
        return preferAlarmClock
            ? AndroidScheduleMode.alarmClock
            : AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {}
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Immediately displays a test notification so the user can verify
  /// device permissions & channel sound/heads-up directly from Settings.
  static Future<bool> sendTestNotification() async {
    final granted = await requestPermissions();
    if (!granted) return false;
    try {
      await _plugin.show(
        _testId,
        'daeri reminders',
        'notifications are working properly',
        _details,
      );
      return true;
    } catch (e) {
      debugPrint('NotificationService.sendTestNotification error: $e');
      return false;
    }
  }

  /// Re-applies all enabled reminders on app startup so schedules stay synced
  /// after OS updates, timezone changes, or cycle prediction updates.
  static Future<void> syncAllReminders({DateTime? predictedCycleStart}) async {
    await init();
    if (!_initialized) return;
    final plant = await loadPlantConfig();
    final habit = await loadHabitConfig();
    final cycle = await loadCycleConfig();
    if (plant.enabled) {
      await _applyDaily(
        id: _plantId,
        enabled: true,
        hour: plant.hour,
        minute: plant.minute,
        title: 'daeri garden',
        body: 'time to water your little plant today',
      );
    }
    if (habit.enabled) {
      await _applyDaily(
        id: _habitId,
        enabled: true,
        hour: habit.hour,
        minute: habit.minute,
        title: 'daeri habits',
        body: 'don\'t forget your daily habit check-in',
      );
    }
    if (cycle.enabled && predictedCycleStart != null) {
      await _applyCycle(cycle, predictedCycleStart);
    }
    final rollcall = await loadRollcallConfig();
    if (rollcall.enabled) {
      await _applyRollcall(rollcall);
    }
  }

  static Future<ReminderConfig> loadPlantConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderConfig(
      enabled: prefs.getBool(_kPlantEnabled) ?? false,
      hour: prefs.getInt(_kPlantHour) ?? 9,
      minute: prefs.getInt(_kPlantMin) ?? 0,
    );
  }

  static Future<ReminderConfig> loadHabitConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderConfig(
      enabled: prefs.getBool(_kHabitEnabled) ?? false,
      hour: prefs.getInt(_kHabitHour) ?? 20,
      minute: prefs.getInt(_kHabitMin) ?? 0,
    );
  }

  static Future<ReminderConfig> loadCycleConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return ReminderConfig(
      enabled: prefs.getBool(_kCycleEnabled) ?? false,
      hour: prefs.getInt(_kCycleHour) ?? 10,
      minute: prefs.getInt(_kCycleMin) ?? 0,
    );
  }

  static Future<RollcallReminderConfig> loadRollcallConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return RollcallReminderConfig(
      enabled: prefs.getBool(_kRollcallEnabled) ?? false,
      weekday: DateTime.sunday,
      hour: (prefs.getInt(_kRollcallHour) ?? 19).clamp(0, 23),
      minute: (prefs.getInt(_kRollcallMin) ?? 0).clamp(0, 59),
    );
  }

  /// Computes the next Sunday Rollcall trigger time strictly after [from].
  static DateTime computeNextWeeklyRollcallTime(
    DateTime from,
    RollcallReminderConfig cfg,
  ) {
    const targetWeekday = DateTime.sunday;
    final daysUntil = (targetWeekday - from.weekday + 7) % 7;
    var candidate = DateTime(
      from.year,
      from.month,
      from.day + daysUntil,
      cfg.hour.clamp(0, 23),
      cfg.minute.clamp(0, 59),
    );
    if (!candidate.isAfter(from)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }

  static Future<void> setRollcallReminder(RollcallReminderConfig cfg) async {
    final normalized = cfg.copyWith(weekday: DateTime.sunday);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRollcallEnabled, normalized.enabled);
    await prefs.setInt(_kRollcallWeekday, DateTime.sunday);
    await prefs.setInt(_kRollcallHour, normalized.hour.clamp(0, 23));
    await prefs.setInt(_kRollcallMin, normalized.minute.clamp(0, 59));
    await _applyRollcall(normalized);
  }

  static Future<void> _applyRollcall(RollcallReminderConfig cfg) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(_rollcallId);
      if (!cfg.enabled) return;
      final now = tz.TZDateTime.now(tz.local);
      final nextLocal = computeNextWeeklyRollcallTime(
        DateTime(now.year, now.month, now.day, now.hour, now.minute, now.second),
        cfg,
      );
      final target = tz.TZDateTime(
        tz.local,
        nextLocal.year,
        nextLocal.month,
        nextLocal.day,
        nextLocal.hour,
        nextLocal.minute,
      );
      final mode = await _bestAndroidScheduleMode();
      await _plugin.zonedSchedule(
        _rollcallId,
        'sunday rollcall',
        'pick up to 10 photos from this week',
        target,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    } catch (e) {
      debugPrint('NotificationService._applyRollcall error: $e');
    }
  }

  static Future<void> setPlantReminder(ReminderConfig cfg) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPlantEnabled, cfg.enabled);
    await prefs.setInt(_kPlantHour, cfg.hour);
    await prefs.setInt(_kPlantMin, cfg.minute);
    await _applyDaily(
      id: _plantId,
      enabled: cfg.enabled,
      hour: cfg.hour,
      minute: cfg.minute,
      title: 'daeri garden',
      body: 'time to water your little plant today',
    );
  }

  static Future<void> setHabitReminder(ReminderConfig cfg) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kHabitEnabled, cfg.enabled);
    await prefs.setInt(_kHabitHour, cfg.hour);
    await prefs.setInt(_kHabitMin, cfg.minute);
    await _applyDaily(
      id: _habitId,
      enabled: cfg.enabled,
      hour: cfg.hour,
      minute: cfg.minute,
      title: 'daeri habits',
      body: 'don\'t forget your daily habit check-in',
    );
  }

  static Future<void> setCycleReminder(
    ReminderConfig cfg, {
    DateTime? predictedStart,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCycleEnabled, cfg.enabled);
    await prefs.setInt(_kCycleHour, cfg.hour);
    await prefs.setInt(_kCycleMin, cfg.minute);
    await init();
    if (!_initialized) return;
    if (!cfg.enabled || predictedStart == null) {
      try {
        await _plugin.cancel(_cycleId);
      } catch (_) {}
      return;
    }
    await _applyCycle(cfg, predictedStart);
  }

  static Future<void> _applyCycle(
    ReminderConfig cfg,
    DateTime predictedStart,
  ) async {
    try {
      await _plugin.cancel(_cycleId);
      final reminderDay = predictedStart.subtract(const Duration(days: 2));
      final scheduled = tz.TZDateTime(
        tz.local,
        reminderDay.year,
        reminderDay.month,
        reminderDay.day,
        cfg.hour,
        cfg.minute,
      );
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;
      final mode = await _bestAndroidScheduleMode();
      await _plugin.zonedSchedule(
        _cycleId,
        'daeri cycle',
        'your next cycle is predicted in 2 days',
        scheduled,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('NotificationService._applyCycle error: $e');
    }
  }

  static Future<void> _applyDaily({
    required int id,
    required bool enabled,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id);
      if (!enabled) return;
      final now = tz.TZDateTime.now(tz.local);
      var target = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!target.isAfter(now)) {
        target = target.add(const Duration(days: 1));
      }
      final mode = await _bestAndroidScheduleMode();
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        target,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('NotificationService._applyDaily error: $e');
    }
  }

  // ── Per-item Plan (Tasks & Events) Reminders ──────────────────────────────

  static const List<int?> reminderOffsetOptions = [null, 0, 10, 30, 60, 1440];

  static String reminderOffsetLabel(int? minutesBefore) => switch (minutesBefore) {
        null => 'off',
        0 => 'on time',
        10 => '10m before',
        30 => '30m before',
        60 => '1h before',
        1440 => '1d before',
        final m => '${m}m before',
      };

  static int _stablePlanId(String prefix, String itemId) {
    var hash = 0x811c9dc5;
    final input = '$prefix:$itemId';
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 20000 + (hash % 900000);
  }

  static Future<void> cancelTodoReminder(String todoId) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(_stablePlanId('todo', todoId));
    } catch (e) {
      debugPrint('NotificationService.cancelTodoReminder error: $e');
    }
  }

  /// Computes the local [DateTime] when a [TodoModel] reminder should fire,
  /// returning `null` if done, undated, disabled, or already completely past.
  ///
  /// If `due - reminderMinutesBefore` has already passed but `due` itself is
  /// still in the future (e.g. setting "30m before" for a task due in 15 min),
  /// falls back to firing on time (`due`) so the reminder is never silently lost.
  @visibleForTesting
  static DateTime? computeTodoReminderTrigger(TodoModel todo, DateTime now) {
    if (todo.isDone ||
        todo.dueDate == null ||
        todo.reminderMinutesBefore == null) {
      return null;
    }
    final parsedDate = DateTime.tryParse(todo.dueDate!);
    if (parsedDate == null) return null;
    final dueMins = todo.dueTimeMinutes ?? (9 * 60);
    final dueAt = DateTime(
      parsedDate.year,
      parsedDate.month,
      parsedDate.day,
      dueMins ~/ 60,
      dueMins % 60,
    );
    final preferred = dueAt.subtract(
      Duration(minutes: todo.reminderMinutesBefore!),
    );
    if (preferred.isAfter(now)) return preferred;
    if (dueAt.isAfter(now)) return dueAt;
    return null;
  }

  /// Computes the local [DateTime] when a [PlanEventModel] reminder should fire,
  /// returning `null` if disabled or completely in the past.
  ///
  /// Falls back to the event's exact start time when `start - offset` just
  /// passed while the event itself hasn't started yet.
  @visibleForTesting
  static DateTime? computeEventReminderTrigger(
    PlanEventModel event,
    DateTime now,
  ) {
    if (event.reminderMinutesBefore == null) return null;
    final offset = Duration(minutes: event.reminderMinutesBefore!);
    final nextOcc = event.nextOccurrenceAfter(now);
    if (nextOcc != null) {
      final trigger = nextOcc.subtract(offset);
      if (trigger.isAfter(now)) return trigger;
      if (nextOcc.isAfter(now)) return nextOcc;
    }
    // Fallback: if `start - offset <= now` caused `nextOccurrenceAfter` to skip
    // an upcoming occurrence that hasn't started yet, fire on time at start.
    final onTimeEvent = event.copyWith(reminderMinutesBefore: 0);
    final onTimeOcc = onTimeEvent.nextOccurrenceAfter(now);
    if (onTimeOcc != null && onTimeOcc.isAfter(now)) {
      return onTimeOcc;
    }
    return null;
  }

  static Future<void> scheduleTodoReminder(
    TodoModel todo, {
    bool requestPermissionIfNeeded = false,
  }) async {
    await init();
    if (!_initialized) return;
    final id = _stablePlanId('todo', todo.id);
    try {
      await _plugin.cancel(id);
      final trigger = computeTodoReminderTrigger(todo, DateTime.now());
      if (trigger == null) return;
      final scheduled = tz.TZDateTime.from(trigger, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

      if (requestPermissionIfNeeded) {
        final granted = await requestPermissions();
        if (!granted) return;
      }
      final mode = await _bestAndroidScheduleMode(preferAlarmClock: true);
      final timeSuffix = todo.dueTime != null ? ' · ${todo.dueTime}' : '';
      await _plugin.zonedSchedule(
        id,
        'daeri task',
        '${todo.title.toLowerCase()}$timeSuffix',
        scheduled,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('NotificationService.scheduleTodoReminder error: $e');
    }
  }

  static Future<void> cancelPlanEventReminder(String eventId) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(_stablePlanId('event', eventId));
    } catch (e) {
      debugPrint('NotificationService.cancelPlanEventReminder error: $e');
    }
  }

  static Future<void> schedulePlanEventReminder(
    PlanEventModel event, {
    bool requestPermissionIfNeeded = false,
  }) async {
    await init();
    if (!_initialized) return;
    final id = _stablePlanId('event', event.id);
    try {
      await _plugin.cancel(id);
      final trigger = computeEventReminderTrigger(event, DateTime.now());
      if (trigger == null) return;
      final scheduled = tz.TZDateTime.from(trigger, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

      if (requestPermissionIfNeeded) {
        final granted = await requestPermissions();
        if (!granted) return;
      }
      final mode = await _bestAndroidScheduleMode(preferAlarmClock: true);
      final timeSuffix = !event.isAllDay && event.startTime != null
          ? ' · ${event.startTime}'
          : '';
      final locSuffix =
          event.location != null && event.location!.trim().isNotEmpty
              ? ' · ${event.location!.trim().toLowerCase()}'
              : '';
      await _plugin.zonedSchedule(
        id,
        'daeri event',
        '${event.title.toLowerCase()}$timeSuffix$locSuffix',
        scheduled,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('NotificationService.schedulePlanEventReminder error: $e');
    }
  }

  static Future<void> syncPlanReminders({
    required List<TodoModel> todos,
    required List<PlanEventModel> events,
  }) async {
    await init();
    if (!_initialized) return;
    for (final todo in todos) {
      if (!todo.isDone &&
          todo.dueDate != null &&
          todo.reminderMinutesBefore != null) {
        await scheduleTodoReminder(todo);
      } else {
        await cancelTodoReminder(todo.id);
      }
    }
    for (final event in events) {
      if (event.reminderMinutesBefore != null) {
        await schedulePlanEventReminder(event);
      } else {
        await cancelPlanEventReminder(event.id);
      }
    }
  }

  // ── Per-Habit Reminders ────────────────────────────────────────────────────

  static int _stableHabitId(String habitId, int slot) {
    var hash = 0x811c9dc5;
    final input = 'habit:$habitId';
    for (var i = 0; i < input.length; i++) {
      hash ^= input.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return 1000000 + ((hash % 1000000) * 8) + slot.clamp(0, 7);
  }

  /// Computes the next local [DateTime] when a [HabitModel] reminder should
  /// fire strictly after [now], respecting [HabitModel.scheduledDays].
  ///
  /// When [forWeekday] (`1=Mon .. 7=Sun`) is provided, computes the next
  /// trigger specifically for that weekday (used when scheduling weekly alarms
  /// per selected weekday). Returns `null` if inactive, reminder is off, or
  /// the requested weekday is not scheduled.
  @visibleForTesting
  static DateTime? computeNextHabitReminderTime(
    HabitModel habit,
    DateTime now, {
    int? forWeekday,
  }) {
    final mins = habit.reminderMinutes;
    if (!habit.isActive || mins == null) return null;
    final validDays =
        habit.scheduledDays.where((d) => d >= 1 && d <= 7).toSet();
    if (validDays.isEmpty) return null;

    final hour = mins ~/ 60;
    final minute = mins % 60;

    if (forWeekday != null) {
      if (forWeekday < 1 || forWeekday > 7 || !validDays.contains(forWeekday)) {
        return null;
      }
      final daysUntil = (forWeekday - now.weekday + 7) % 7;
      var candidate = DateTime(
        now.year,
        now.month,
        now.day + daysUntil,
        hour,
        minute,
      );
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 7));
      }
      return candidate;
    }

    if (validDays.length == 7) {
      var candidate = DateTime(now.year, now.month, now.day, hour, minute);
      if (!candidate.isAfter(now)) {
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    DateTime? earliest;
    for (final day in validDays) {
      final next = computeNextHabitReminderTime(habit, now, forWeekday: day);
      if (next != null && (earliest == null || next.isBefore(earliest))) {
        earliest = next;
      }
    }
    return earliest;
  }

  static Future<void> cancelHabitReminder(String habitId) async {
    await init();
    if (!_initialized) return;
    try {
      for (var slot = 0; slot <= 7; slot++) {
        await _plugin.cancel(_stableHabitId(habitId, slot));
      }
    } catch (e) {
      debugPrint('NotificationService.cancelHabitReminder error: $e');
    }
  }

  static Future<void> scheduleHabitReminder(
    HabitModel habit, {
    bool requestPermissionIfNeeded = false,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      for (var slot = 0; slot <= 7; slot++) {
        await _plugin.cancel(_stableHabitId(habit.id, slot));
      }
      final mins = habit.reminderMinutes;
      final validDays =
          habit.scheduledDays.where((d) => d >= 1 && d <= 7).toSet();
      if (!habit.isActive || mins == null || validDays.isEmpty) return;

      if (requestPermissionIfNeeded) {
        final granted = await requestPermissions();
        if (!granted) return;
      }

      final mode = await _bestAndroidScheduleMode(preferAlarmClock: true);
      final nowTz = tz.TZDateTime.now(tz.local);
      final nowLocal = DateTime(
        nowTz.year,
        nowTz.month,
        nowTz.day,
        nowTz.hour,
        nowTz.minute,
        nowTz.second,
      );
      final formattedTime =
          '${(mins ~/ 60).toString().padLeft(2, '0')}:${(mins % 60).toString().padLeft(2, '0')}';
      final body = '${habit.name.toLowerCase()} · $formattedTime';

      if (validDays.length == 7) {
        final nextLocal = computeNextHabitReminderTime(habit, nowLocal);
        if (nextLocal == null) return;
        final target = tz.TZDateTime(
          tz.local,
          nextLocal.year,
          nextLocal.month,
          nextLocal.day,
          nextLocal.hour,
          nextLocal.minute,
        );
        await _plugin.zonedSchedule(
          _stableHabitId(habit.id, 0),
          'daeri habit',
          body,
          target,
          _details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } else {
        final sortedDays = validDays.toList()..sort();
        for (final weekday in sortedDays) {
          final nextLocal = computeNextHabitReminderTime(
            habit,
            nowLocal,
            forWeekday: weekday,
          );
          if (nextLocal == null) continue;
          final target = tz.TZDateTime(
            tz.local,
            nextLocal.year,
            nextLocal.month,
            nextLocal.day,
            nextLocal.hour,
            nextLocal.minute,
          );
          await _plugin.zonedSchedule(
            _stableHabitId(habit.id, weekday),
            'daeri habit',
            body,
            target,
            _details,
            androidScheduleMode: mode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    } catch (e) {
      debugPrint('NotificationService.scheduleHabitReminder error: $e');
    }
  }

  static Future<void> syncHabitReminders({
    required List<HabitModel> habits,
    Iterable<String> cancelledHabitIds = const [],
  }) async {
    await init();
    if (!_initialized) return;
    for (final id in cancelledHabitIds) {
      await cancelHabitReminder(id);
    }
    for (final habit in habits) {
      if (habit.isActive && habit.reminderMinutes != null) {
        await scheduleHabitReminder(habit);
      } else {
        await cancelHabitReminder(habit.id);
      }
    }
  }
}
