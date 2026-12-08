import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/theme.dart';
import 'core/router.dart';
import 'core/providers/providers.dart';
import 'core/utils/notification_service.dart';
import 'features/settings/app_lock_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded image memory cache lean for smooth, lightweight scrolling
  PaintingBinding.instance.imageCache.maximumSize = 150;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20; // 50 MB

  // Lock to portrait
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
  final _mood = MoodProvider();
  final _habits = HabitProvider();
  final _media = MediaProvider();
  final _todos = TodoProvider();
  final _cycle = CycleProvider();
  final _plant = PlantProvider();
  final _badges = BadgeProvider();
  final _rpg = RpgProvider();
  final _codex = CodexProvider();
  final _expenses = ExpenseProvider();
  final _healthTags = HealthTagProvider();

  bool _isLocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _settings.appLockEnabled) {
      setState(() => _isLocked = true);
    }
  }

  Future<void> _initData() async {
    await Future.wait([
      _settings.load(),
      _journal.loadEntries(),
      _mood.loadLogs(),
      _habits.loadHabits(),
      _media.loadMedia(),
      _todos.loadTodos(),
      _cycle.loadLogs(),
      _plant.load(),
      _badges.load(),
      _rpg.load(),
      _codex.load(),
      _expenses.load(),
      _healthTags.load(),
    ]);
    await _codex.syncFromExistingData(
      harvests: _plant.harvests,
      gear: _rpg.gear,
      starShards: _rpg.starShards,
      dungeonKeys: _rpg.dungeonKeys,
      raidKeys: _rpg.raidKeys,
      fertilizerTickets: _plant.fertilizerTickets,
      morningMist: _plant.morningMistCount,
      sunbeamBottles: _plant.sunbeamBottleCount,
      starPrisms: _rpg.starPrisms,
    );
    if (_settings.appLockEnabled && mounted) {
      setState(() => _isLocked = true);
    }
    _rpg.updatePassiveBonuses(
      unlockedSpeciesCount: _plant.unlockedSpeciesCount,
      unlockedBadgesCount: _badges.unlockedCount,
      bouquetCritBonus: _plant.hasActiveBouquet &&
              _plant.bouquet.buff == BouquetBuffType.crit
          ? 2
          : 0,
      bouquetExpBonusPercent: _plant.hasActiveBouquet &&
              _plant.bouquet.buff == BouquetBuffType.exp
          ? 5
          : 0,
    );
    await NotificationService.syncAllReminders(
      predictedCycleStart: _cycle.predictedNextPeriod,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _settings),
        ChangeNotifierProvider.value(value: _journal),
        ChangeNotifierProvider.value(value: _mood),
        ChangeNotifierProvider.value(value: _habits),
        ChangeNotifierProvider.value(value: _media),
        ChangeNotifierProvider.value(value: _todos),
        ChangeNotifierProvider.value(value: _cycle),
        ChangeNotifierProvider.value(value: _plant),
        ChangeNotifierProvider.value(value: _badges),
        ChangeNotifierProvider.value(value: _rpg),
        ChangeNotifierProvider.value(value: _codex),
        ChangeNotifierProvider.value(value: _expenses),
        ChangeNotifierProvider.value(value: _healthTags),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp.router(
            title: 'daeri',
            debugShowCheckedModeBanner: false,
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
              return ResponsiveViewport(child: content);
            },
          );
        },
      ),
    );
  }
}
