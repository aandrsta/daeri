import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/database/db_platform_init.dart';
import 'core/theme/theme.dart';
import 'core/router.dart';
import 'core/providers/providers.dart';
import 'core/sync/sync_provider.dart';
import 'core/utils/desktop_window_helper.dart';
import 'core/utils/home_widget_sync.dart';
import 'core/utils/notification_service.dart';
import 'core/utils/platform_helper.dart';
import 'core/widgets/desktop_title_bar.dart';
import 'features/settings/app_lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize desktop SQLite FFI and Windows desktop window sizing.
  initDatabaseForPlatform();
  await DesktopWindowHelper.init();

  // Keep decoded image memory cache lean for smooth, lightweight scrolling
  PaintingBinding.instance.imageCache.maximumSize = 150;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20; // 50 MB

  // Lock to portrait on mobile devices only
  if (!PlatformHelper.isDesktop) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  runApp(const DaeriApp());

  if (PlatformHelper.isDesktop) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DesktopWindowHelper.init();
    });
  }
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
  final _sync = SyncProvider();

  bool _isLocked = false;
  bool _listenersAttached = false;

  List<ChangeNotifier> get _trackedDataProviders => [
        _settings,
        _journal,
        _habits,
        _media,
        _todos,
        _planEvents,
        _cycle,
        _plant,
        _badges,
        _rpg,
        _codex,
        _expenses,
        _healthTags,
        _rollcall,
      ];

  void _onAnyProviderChanged() {
    _sync.markLocalDataChanged();
  }

  void _onScheduleChanged() {
    HomeWidgetSync.updateScheduleWidget(
      events: _planEvents.events,
      todos: _todos.todos,
    );
  }

  void _attachSyncListeners() {
    if (_listenersAttached) return;
    _listenersAttached = true;
    for (final p in _trackedDataProviders) {
      p.addListener(_onAnyProviderChanged);
    }
    _planEvents.addListener(_onScheduleChanged);
    _todos.addListener(_onScheduleChanged);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sync.attachDependencies(
      settings: _settings,
      onReloadAllProviders: _reloadAllData,
    );
    _initData();
  }

  @override
  void dispose() {
    if (_listenersAttached) {
      for (final p in _trackedDataProviders) {
        p.removeListener(_onAnyProviderChanged);
      }
      _planEvents.removeListener(_onScheduleChanged);
      _todos.removeListener(_onScheduleChanged);
    }
    _sync.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      if (_settings.appLockEnabled) {
        setState(() => _isLocked = true);
      }
      _sync.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _sync.onAppResumed();
      HomeWidgetSync.updateScheduleWidget(
        events: _planEvents.events,
        todos: _todos.todos,
      );
    }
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
    await NotificationService.syncPlanReminders(
      todos: _todos.todos,
      events: _planEvents.events,
    );
    await NotificationService.syncHabitReminders(
      habits: _habits.habits,
      cancelledHabitIds: _habits.inactiveHabitIds,
    );
    await HomeWidgetSync.updateScheduleWidget(
      events: _planEvents.events,
      todos: _todos.todos,
    );
  }

  Future<void> _initData() async {
    await _reloadAllData();
    if (_settings.appLockEnabled && mounted) {
      setState(() => _isLocked = true);
    }
    await NotificationService.syncAllReminders(
      predictedCycleStart: _cycle.predictedNextPeriod,
    );
    _attachSyncListeners();
    await _sync.init();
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
        ChangeNotifierProvider.value(value: _sync),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp.router(
            title: 'daeri',
            debugShowCheckedModeBanner: false,
            scrollBehavior: const DaeriScrollBehavior(),
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            routerConfig: appRouter,
            builder: (context, child) {
              final content = (_isLocked && settings.appLockEnabled)
                  ? AppLockScreen(
                      onUnlocked: () => setState(() => _isLocked = false),
                    )
                  : (child ?? const SizedBox.shrink());
              final framed = ValueListenableBuilder<bool>(
                valueListenable: DesktopWindowHelper.customTitleBarNotifier,
                builder: (_, useCustomTitleBar, _) {
                  if (!useCustomTitleBar) return content;
                  return Column(
                    children: [
                      const DesktopTitleBar(),
                      Expanded(child: content),
                    ],
                  );
                },
              );
              return ResponsiveViewport(
                scaleFactor: settings.uiScaleFactor,
                child: framed,
              );
            },
          );
        },
      ),
    );
  }
}
