import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme/theme.dart';
import 'core/router.dart';
import 'core/providers/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  runApp(const DaeriApp());
}

class DaeriApp extends StatefulWidget {
  const DaeriApp({super.key});

  @override
  State<DaeriApp> createState() => _DaeriAppState();
}

class _DaeriAppState extends State<DaeriApp> {
  final _settings = SettingsProvider();
  final _journal = JournalProvider();
  final _mood = MoodProvider();
  final _habits = HabitProvider();
  final _media = MediaProvider();
  final _todos = TodoProvider();
  final _cycle = CycleProvider();
  final _plant = PlantProvider();

  @override
  void initState() {
    super.initState();
    _settings.load();
    _journal.loadEntries();
    _mood.loadLogs();
    _habits.loadHabits();
    _media.loadMedia();
    _todos.loadTodos();
    _cycle.loadLogs();
    _plant.load();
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
      ],
      child: MaterialApp.router(
        title: 'Daeri 🌸',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        routerConfig: appRouter,
      ),
    );
  }
}
