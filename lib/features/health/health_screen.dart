import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../habits/habits_screen.dart';
import 'cycle_tab.dart';
import 'plan_tab.dart';

enum _HealthSection { plan, habits, cycle }

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key, this.initialTab});

  final String? initialTab;

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  late _HealthSection _section;
  late final Set<_HealthSection> _visitedSections;

  static _HealthSection _parseSection(String? tab) => switch (tab) {
    'habits' => _HealthSection.habits,
    'cycle' => _HealthSection.cycle,
    _ => _HealthSection.plan,
  };

  @override
  void initState() {
    super.initState();
    _section = _parseSection(widget.initialTab);
    _visitedSections = {_section};
  }

  @override
  void didUpdateWidget(covariant HealthScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab &&
        widget.initialTab != null) {
      _selectSection(_parseSection(widget.initialTab));
    }
  }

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
