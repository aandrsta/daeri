import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../habits/habits_screen.dart';
import '../mood/mood_screen.dart';
import 'cycle_tab.dart';
import 'plan_tab.dart';

enum _HealthSection { plan, habits, mood, cycle }

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  _HealthSection _section = _HealthSection.plan;
  final Set<_HealthSection> _visitedSections = {_HealthSection.plan};

  void _selectSection(_HealthSection section) {
    if (_section == section) return;
    setState(() {
      _section = section;
      _visitedSections.add(section);
    });
  }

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
                DaeriSegmentOption(value: _HealthSection.plan, label: 'plan'),
                DaeriSegmentOption(
                  value: _HealthSection.habits,
                  label: 'habits',
                ),
                DaeriSegmentOption(value: _HealthSection.mood, label: 'mood'),
                DaeriSegmentOption(value: _HealthSection.cycle, label: 'cycle'),
              ],
              selected: _section,
              onChanged: _selectSection,
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _section.index,
              children: [
                const PlanTab(key: PageStorageKey('health_tab_plan')),
                if (_visitedSections.contains(_HealthSection.habits))
                  const HabitsScreen(
                    key: PageStorageKey('health_tab_habits'),
                    embedded: true,
                  )
                else
                  const SizedBox.shrink(),
                if (_visitedSections.contains(_HealthSection.mood))
                  const MoodScreen(
                    key: PageStorageKey('health_tab_mood'),
                    embedded: true,
                  )
                else
                  const SizedBox.shrink(),
                if (_visitedSections.contains(_HealthSection.cycle))
                  const CycleTab(key: PageStorageKey('health_tab_cycle'))
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
