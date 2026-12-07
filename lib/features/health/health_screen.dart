import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../habits/habits_screen.dart';
import '../mood/mood_screen.dart';
import 'cycle_tab.dart';
import 'todo_tab.dart';

enum _HealthSection { todo, habits, mood, cycle }

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  _HealthSection _section = _HealthSection.todo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'daeri',
          style: AppTextStyles.displayMedium.copyWith(
            color: AppColors.roseDark,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Column(
        children: [
          // Segment pill bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: DaeriSegmentBar<_HealthSection>(
              options: const [
                DaeriSegmentOption(value: _HealthSection.todo, label: 'to-do'),
                DaeriSegmentOption(
                  value: _HealthSection.habits,
                  label: 'habits',
                ),
                DaeriSegmentOption(value: _HealthSection.mood, label: 'mood'),
                DaeriSegmentOption(value: _HealthSection.cycle, label: 'cycle'),
              ],
              selected: _section,
              onChanged: (v) => setState(() => _section = v),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    ...previousChildren,
                    ?currentChild,
                  ],
                );
              },
              child: switch (_section) {
                _HealthSection.todo => const TodoTab(key: ValueKey('todo')),
                _HealthSection.habits => const HabitsScreen(
                  key: ValueKey('habits'),
                  embedded: true,
                ),
                _HealthSection.mood => const MoodScreen(
                  key: ValueKey('mood'),
                  embedded: true,
                ),
                _HealthSection.cycle => const CycleTab(key: ValueKey('cycle')),
              },
            ),
          ),
        ],
      ),
    );
  }
}
