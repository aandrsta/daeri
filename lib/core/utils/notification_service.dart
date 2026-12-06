import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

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

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const int _plantId = 1001;
  static const int _habitId = 1002;
  static const int _cycleId = 1003;

  static const _kPlantEnabled = 'rem_plant_enabled';
  static const _kPlantHour = 'rem_plant_hour';
  static const _kPlantMin = 'rem_plant_min';

  static const _kHabitEnabled = 'rem_habit_enabled';
  static const _kHabitHour = 'rem_habit_hour';
  static const _kHabitMin = 'rem_habit_min';

  static const _kCycleEnabled = 'rem_cycle_enabled';
  static const _kCycleHour = 'rem_cycle_hour';
  static const _kCycleMin = 'rem_cycle_min';

  static Future<void> init() async {
    if (_initialized) return;
    try {
      tz.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      await _plugin.initialize(
        const InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
        ),
      );
      _initialized = true;
    } catch (_) {
      // Safe fallback in unit tests or unsupported desktop platforms.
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
    try {
      await _plugin.cancel(_cycleId);
      if (!cfg.enabled || predictedStart == null) return;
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
      await _plugin.zonedSchedule(
        _cycleId,
        'daeri cycle',
        'your next cycle is predicted in 2 days',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daeri_reminders',
            'daeri reminders',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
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
      if (target.isBefore(now)) {
        target = target.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        target,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daeri_reminders',
            'daeri reminders',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }
}
