import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';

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
    this.randomWindow = true,
    this.windowStartHour = 9,
    this.windowEndHour = 21,
    this.fixedHour = 19,
    this.fixedMinute = 0,
  });

  final bool enabled;
  final bool randomWindow;
  final int windowStartHour;
  final int windowEndHour;
  final int fixedHour;
  final int fixedMinute;

  String get formattedFixedTime =>
      '${fixedHour.toString().padLeft(2, '0')}:${fixedMinute.toString().padLeft(2, '0')}';

  String get summaryLabel {
    if (randomWindow) {
      final start = '${windowStartHour.toString().padLeft(2, '0')}:00';
      final end = '${windowEndHour.toString().padLeft(2, '0')}:00';
      return '$start–$end';
    }
    return formattedFixedTime;
  }

  RollcallReminderConfig copyWith({
    bool? enabled,
    bool? randomWindow,
    int? windowStartHour,
    int? windowEndHour,
    int? fixedHour,
    int? fixedMinute,
  }) => RollcallReminderConfig(
    enabled: enabled ?? this.enabled,
    randomWindow: randomWindow ?? this.randomWindow,
    windowStartHour: windowStartHour ?? this.windowStartHour,
    windowEndHour: windowEndHour ?? this.windowEndHour,
    fixedHour: fixedHour ?? this.fixedHour,
    fixedMinute: fixedMinute ?? this.fixedMinute,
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
  static const _kRollcallRandom = 'rem_rollcall_random';
  static const _kRollcallStartHour = 'rem_rollcall_start_hour';
  static const _kRollcallEndHour = 'rem_rollcall_end_hour';
  static const _kRollcallFixedHour = 'rem_rollcall_fixed_hour';
  static const _kRollcallFixedMin = 'rem_rollcall_fixed_min';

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

  static Future<AndroidScheduleMode> _bestAndroidScheduleMode() async {
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await androidImpl?.canScheduleExactNotifications();
      if (canExact == true) {
        return AndroidScheduleMode.exactAllowWhileIdle;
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
      randomWindow: prefs.getBool(_kRollcallRandom) ?? true,
      windowStartHour: (prefs.getInt(_kRollcallStartHour) ?? 9).clamp(0, 22),
      windowEndHour: (prefs.getInt(_kRollcallEndHour) ?? 21).clamp(1, 23),
      fixedHour: (prefs.getInt(_kRollcallFixedHour) ?? 19).clamp(0, 23),
      fixedMinute: (prefs.getInt(_kRollcallFixedMin) ?? 0).clamp(0, 59),
    );
  }

  /// Computes a deterministic daily Rollcall trigger time for [day].
  /// In random-window mode, the exact minute is seeded by `YYYYMMDD` so it
  /// stays consistent across app restarts on the same day.
  static DateTime computeRollcallTimeForDate(
    DateTime day,
    RollcallReminderConfig cfg,
  ) {
    final d = DateTime(day.year, day.month, day.day);
    if (!cfg.randomWindow) {
      return DateTime(d.year, d.month, d.day, cfg.fixedHour, cfg.fixedMinute);
    }
    final startHour = cfg.windowStartHour.clamp(0, 22);
    final endHour = cfg.windowEndHour.clamp(startHour + 1, 23);
    final totalMinutes = (endHour - startHour) * 60;
    final dateSeed = d.year * 10000 + d.month * 100 + d.day;
    final mixed = ((dateSeed * 1103515245 + 12345) & 0x7fffffff);
    final offsetMin = mixed % totalMinutes;
    final totalFromMidnight = startHour * 60 + offsetMin;
    return DateTime(
      d.year,
      d.month,
      d.day,
      totalFromMidnight ~/ 60,
      totalFromMidnight % 60,
    );
  }

  static Future<DateTime?> scheduledRollcallTimeForDate(DateTime day) async {
    final cfg = await loadRollcallConfig();
    if (!cfg.enabled) return null;
    return computeRollcallTimeForDate(day, cfg);
  }

  static Future<void> setRollcallReminder(RollcallReminderConfig cfg) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRollcallEnabled, cfg.enabled);
    await prefs.setBool(_kRollcallRandom, cfg.randomWindow);
    await prefs.setInt(_kRollcallStartHour, cfg.windowStartHour);
    await prefs.setInt(_kRollcallEndHour, cfg.windowEndHour);
    await prefs.setInt(_kRollcallFixedHour, cfg.fixedHour);
    await prefs.setInt(_kRollcallFixedMin, cfg.fixedMinute);
    await _applyRollcall(cfg);
  }

  static Future<void> _applyRollcall(RollcallReminderConfig cfg) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(_rollcallId);
      if (!cfg.enabled) return;
      if (!cfg.randomWindow) {
        await _applyDaily(
          id: _rollcallId,
          enabled: true,
          hour: cfg.fixedHour,
          minute: cfg.fixedMinute,
          title: 'rollcall time',
          body: 'snap a quick photo of your moment right now',
        );
        return;
      }
      final now = tz.TZDateTime.now(tz.local);
      final todayLocal = computeRollcallTimeForDate(
        DateTime(now.year, now.month, now.day),
        cfg,
      );
      var target = tz.TZDateTime(
        tz.local,
        todayLocal.year,
        todayLocal.month,
        todayLocal.day,
        todayLocal.hour,
        todayLocal.minute,
      );
      if (!target.isAfter(now)) {
        final tomorrowLocal = computeRollcallTimeForDate(
          DateTime(now.year, now.month, now.day).add(const Duration(days: 1)),
          cfg,
        );
        target = tz.TZDateTime(
          tz.local,
          tomorrowLocal.year,
          tomorrowLocal.month,
          tomorrowLocal.day,
          tomorrowLocal.hour,
          tomorrowLocal.minute,
        );
      }
      final mode = await _bestAndroidScheduleMode();
      await _plugin.zonedSchedule(
        _rollcallId,
        'rollcall time',
        'snap a quick photo of your moment right now',
        target,
        _details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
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

  static Future<void> scheduleTodoReminder(
    TodoModel todo, {
    bool requestPermissionIfNeeded = false,
  }) async {
    await init();
    if (!_initialized) return;
    final id = _stablePlanId('todo', todo.id);
    try {
      await _plugin.cancel(id);
      if (todo.isDone ||
          todo.dueDate == null ||
          todo.reminderMinutesBefore == null) {
        return;
      }
      final parsedDate = DateTime.tryParse(todo.dueDate!);
      if (parsedDate == null) return;
      final dueMins = todo.dueTimeMinutes ?? (9 * 60);
      final targetLocal = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        dueMins ~/ 60,
        dueMins % 60,
      ).subtract(Duration(minutes: todo.reminderMinutesBefore!));
      final scheduled = tz.TZDateTime.from(targetLocal, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

      if (requestPermissionIfNeeded) {
        final granted = await requestPermissions();
        if (!granted) return;
      }
      final mode = await _bestAndroidScheduleMode();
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
      if (event.reminderMinutesBefore == null) return;
      final now = DateTime.now();
      final nextOcc = event.nextOccurrenceAfter(now);
      if (nextOcc == null) return;
      final trigger = nextOcc.subtract(
        Duration(minutes: event.reminderMinutesBefore!),
      );
      final scheduled = tz.TZDateTime.from(trigger, tz.local);
      if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

      if (requestPermissionIfNeeded) {
        final granted = await requestPermissions();
        if (!granted) return;
      }
      final mode = await _bestAndroidScheduleMode();
      final locSuffix =
          event.location != null && event.location!.trim().isNotEmpty
              ? ' · ${event.location!.trim().toLowerCase()}'
              : '';
      await _plugin.zonedSchedule(
        id,
        'daeri event',
        '${event.title.toLowerCase()}$locSuffix',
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
      }
    }
    for (final event in events) {
      if (event.reminderMinutesBefore != null) {
        await schedulePlanEventReminder(event);
      }
    }
  }
}
