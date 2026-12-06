import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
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
          // 3-segment pill bar (same style as HomeScreen & MediaScreen)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                children: [
                  _HealthPill(
                    label: 'to-do',
                    selected: _section == _HealthSection.todo,
                    onTap: () =>
                        setState(() => _section = _HealthSection.todo),
                  ),
                  _HealthPill(
                    label: 'habits',
                    selected: _section == _HealthSection.habits,
                    onTap: () =>
                        setState(() => _section = _HealthSection.habits),
                  ),
                  _HealthPill(
                    label: 'mood',
                    selected: _section == _HealthSection.mood,
                    onTap: () =>
                        setState(() => _section = _HealthSection.mood),
                  ),
                  _HealthPill(
                    label: 'cycle',
                    selected: _section == _HealthSection.cycle,
                    onTap: () =>
                        setState(() => _section = _HealthSection.cycle),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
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

class _HealthPill extends StatelessWidget {
  const _HealthPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.dustyRose.withAlpha(110)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelSmall.copyWith(
              color: selected ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
