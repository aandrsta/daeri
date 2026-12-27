import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/theme.dart';
import 'core/router.dart';
import 'core/providers/providers.dart';
import 'core/utils/home_widget_sync.dart';
import 'core/utils/notification_service.dart';
import 'features/settings/app_lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded image memory cache lean for smooth, lightweight scrolling
  PaintingBinding.instance.imageCache.maximumSize = 150;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20; // 50 MB

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const DaeriApp());
}

class DaeriApp extends StatefulWidget {
  const DaeriApp({super.key});

  @override
  State<DaeriApp> createState() => _DaeriAppState();
}

class _DaeriAppState extends State<DaeriApp> with WidgetsBindingObserver {
  final _settings = SettingsProvider();
  final _journal = JournalProvider();
  final _habits = HabitProvider();
  final _media = MediaProvider();
  final _todos = TodoProvider();
  final _planEvents = PlanEventProvider();
  final _cycle = CycleProvider();
  final _plant = PlantProvider();
  final _badges = BadgeProvider();
  final _rpg = RpgProvider();
  final _codex = CodexProvider();
  final _expenses = ExpenseProvider();
  final _healthTags = HealthTagProvider();
  final _rollcall = RollcallProvider();

  bool _isLocked = false;
  bool _listenersAttached = false;
  Timer? _habitMidnightTimer;

  String _lastSyncedThemeMode = '';

  void _syncBountyContext() {
    final pending = _todos.pendingTodos;
    final highPriorityCount = pending.where((t) => t.priority >= 1).length;
    _rpg.updateBountyContext(
      BountyContextSnapshot(
        pendingHighPriorityTodosCount: highPriorityCount,
        pendingTodosCount: pending.length,
        scheduledHabitsTodayCount: _habits.totalToday,
        fertilizerTicketsCount: _plant.fertilizerTickets,
      ),
    );
  }

  Future<void> _pushAllHomeWidgets() {
    return HomeWidgetSync.updateAllWidgets(
      themeMode: _settings.themeModeKey,
      events: _planEvents.events,
      todos: _todos.todos,
      mediaItems: _media.items,
      habits: _habits.habits,
      habitTodayStatus: _habits.todayStatus,
      habitTodayProgress: _habits.todayProgress,
      habitStreakFor: _habits.currentStreak,
      entries: _journal.entries,
      rollcalls: _rollcall.rollcalls,
      plantSpeciesName: _plant.currentSpecies.name,
      plantStageLabel: _plant.stageLabel,
      plantStageEmoji: _plant.stageEmoji,
      plantWateredToday: _plant.wateredToday,
      plantIsWilted: _plant.isWilted,
      plantWaterPoints: _plant.waterPoints,
      plantHarvestThreshold: PlantProvider.harvestThreshold,
      plantStreak: _plant.streak,
      heroLevel: _rpg.level,
      dungeonKeys: _rpg.dungeonKeys,
      raidKeys: _rpg.raidKeys,
      dailyBounties: _rpg.dailyBounties,
    );
  }

  void _onHomeWidgetDataChanged() {
    HomeWidgetSync.scheduleUpdateAllWidgets(push: _pushAllHomeWidgets);
  }

  void _onSettingsChangedForWidgets() {
    if (_settings.themeModeKey != _lastSyncedThemeMode) {
      _lastSyncedThemeMode = _settings.themeModeKey;
      HomeWidgetSync.scheduleUpdateAllWidgets(
        push: _pushAllHomeWidgets,
        immediate: true,
      );
    }
  }

  void _onBountyRelevantChanged() {
    _syncBountyContext();
    _onHomeWidgetDataChanged();
  }

  Future<void> _consumePendingWidgetActionsAndRoute() async {
    final actions = await HomeWidgetSync.consumePendingActions();
    var mediaChanged = false;
    for (final action in actions) {
      if (action.type == 'media_increment') {
        await _media.stepProgress(action.id, action.delta);
        await _rpg.incrementBountyProgress(BountyType.logMediaReview);
        mediaChanged = true;
      }
    }
    if (mediaChanged) {
      await _pushAllHomeWidgets();
    }

    final route = await HomeWidgetSync.consumeInitialWidgetRoute();
    if (route != null) {
      _handleWidgetRoute(route);
    }
  }

  void _handleWidgetRoute(String route) {
    final trimmed = route.trim();
    if (trimmed.isEmpty || !trimmed.startsWith('/')) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      appRouter.go(trimmed);
    });
  }

  void _attachReactiveListeners() {
    if (_listenersAttached) return;
    _listenersAttached = true;
    _lastSyncedThemeMode = _settings.themeModeKey;
    _settings.addListener(_onSettingsChangedForWidgets);
    _planEvents.addListener(_onHomeWidgetDataChanged);
    _todos.addListener(_onBountyRelevantChanged);
    _habits.addListener(_onBountyRelevantChanged);
    _plant.addListener(_onBountyRelevantChanged);
    _media.addListener(_onHomeWidgetDataChanged);
    _journal.addListener(_onHomeWidgetDataChanged);
    _rollcall.addListener(_onHomeWidgetDataChanged);
    _rpg.addListener(_onHomeWidgetDataChanged);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleHabitMidnight();
    _initData();
  }

  @override
  void dispose() {
    _habitMidnightTimer?.cancel();
    if (_listenersAttached) {
      _settings.removeListener(_onSettingsChangedForWidgets);
      _planEvents.removeListener(_onHomeWidgetDataChanged);
      _todos.removeListener(_onBountyRelevantChanged);
      _habits.removeListener(_onBountyRelevantChanged);
      _plant.removeListener(_onBountyRelevantChanged);
      _media.removeListener(_onHomeWidgetDataChanged);
      _journal.removeListener(_onHomeWidgetDataChanged);
      _rollcall.removeListener(_onHomeWidgetDataChanged);
      _rpg.removeListener(_onHomeWidgetDataChanged);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (_settings.appLockEnabled) {
        setState(() => _isLocked = true);
      }
    } else if (state == AppLifecycleState.resumed) {
      _scheduleHabitMidnight();
      unawaited(_onResume());
    }
  }

  void _scheduleHabitMidnight() {
    _habitMidnightTimer?.cancel();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    _habitMidnightTimer = Timer(midnight.difference(now), () {
      _scheduleHabitMidnight();
      unawaited(_habits.refreshDay());
    });
  }

  Future<void> _onResume() async {
    await _habits.refreshDay();
    if (!mounted) return;
    _syncBountyContext();
    unawaited(_consumePendingWidgetActionsAndRoute());
    HomeWidgetSync.scheduleUpdateAllWidgets(
      push: _pushAllHomeWidgets,
      immediate: true,
    );
  }

  Future<void> _reloadAllData() async {
    await Future.wait([
      _settings.load(),
      _journal.loadEntries(),
      _habits.loadHabits(),
      _media.loadMedia(),
      _todos.loadTodos(),
      _planEvents.loadEvents(),
      _cycle.loadLogs(),
      _plant.load(),
      _badges.load(),
      _rpg.load(),
      _codex.load(),
      _expenses.load(),
      _healthTags.load(),
      _rollcall.load(),
    ]);
    await _codex.syncFromExistingData(
      harvests: _plant.harvests,
      gear: _rpg.gear,
      starShards: _rpg.starShards,
      dungeonKeys: _rpg.dungeonKeys,
      raidKeys: _rpg.raidKeys,
      fertilizerTickets: _plant.fertilizerTickets,
      starPrisms: _rpg.starPrisms,
    );
    _rpg.updatePassiveBonuses(
      unlockedSpeciesCount: _plant.unlockedSpeciesCount,
      unlockedBadgesCount: _badges.unlockedCount,
    );
    _syncBountyContext();
    await NotificationService.syncPlanReminders(
      todos: _todos.todos,
      events: _planEvents.events,
    );
    await NotificationService.syncHabitReminders(
      habits: _habits.habits,
      cancelledHabitIds: _habits.inactiveHabitIds,
    );
    _lastSyncedThemeMode = _settings.themeModeKey;
    await _pushAllHomeWidgets();
  }

  Future<void> _initData() async {
    HomeWidgetSync.attachRouteListener(_handleWidgetRoute);
    await _reloadAllData();
    await _consumePendingWidgetActionsAndRoute();
    if (_settings.appLockEnabled && mounted) {
      setState(() => _isLocked = true);
    }
    await NotificationService.syncAllReminders(
      predictedCycleStart: _cycle.predictedNextPeriod,
    );
    _attachReactiveListeners();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _journal),
        ChangeNotifierProvider.value(value: _habits),
        ChangeNotifierProvider.value(value: _media),
        ChangeNotifierProvider.value(value: _todos),
        ChangeNotifierProvider.value(value: _planEvents),
        ChangeNotifierProvider.value(value: _cycle),
        ChangeNotifierProvider.value(value: _plant),
        ChangeNotifierProvider.value(value: _badges),
        ChangeNotifierProvider.value(value: _rpg),
        ChangeNotifierProvider.value(value: _codex),
        ChangeNotifierProvider.value(value: _expenses),
        ChangeNotifierProvider.value(value: _healthTags),
        ChangeNotifierProvider.value(value: _rollcall),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          final theme = AppTheme(settings.font, settings.fontWeight);
          return MaterialApp.router(
            title: 'daeri',
            debugShowCheckedModeBanner: false,
            theme: theme.lightTheme,
            darkTheme: theme.darkTheme,
            themeMode: settings.themeMode,
            routerConfig: appRouter,
            builder: (context, child) {
              final content = (_isLocked && settings.appLockEnabled)
                  ? AppLockScreen(
                      onUnlocked: () => setState(() => _isLocked = false),
                    )
                  : (child ?? const SizedBox.shrink());
              return ResponsiveViewport(
                scaleFactor: settings.uiScaleFactor,
                child: content,
              );
            },
          );
        },
      ),
    );
  }
}
