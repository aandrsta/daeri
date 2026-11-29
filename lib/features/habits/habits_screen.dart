import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/providers.dart';
import '../../core/models/models.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  static const _defaultHabits = [
    ('💊', 'Take medication',  AppColors.health,  'health'),
    ('💧', 'Drink 8 glasses',  AppColors.sky,     'health'),
    ('📚', 'Review drug cards', AppColors.study,  'study'),
    ('🛁', 'Self-care',        AppColors.lavender,'self-care'),
    ('🌙', 'Sleep by 11pm',    AppColors.mood,    'health'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HabitProvider>().loadHabits();
    });
  }

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final pct = habits.totalToday == 0
        ? 0.0
        : habits.completedToday / habits.totalToday;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habits ✅'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddSheet(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Progress card
            DaeriCard(
              color: AppColors.sage.withAlpha(60),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Today\'s progress',
                          style: AppTextStyles.titleMedium),
                      const Spacer(),
                      Text(
                        '${habits.completedToday}/${habits.totalToday}',
                        style: AppTextStyles.displayMedium
                            .copyWith(color: AppColors.sageDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 10,
                      backgroundColor: AppColors.sage.withAlpha(80),
                      valueColor: const AlwaysStoppedAnimation(AppColors.sageDark),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pct == 1.0
                        ? 'All done! You\'re amazing 🎉'
                        : '${((1 - pct) * habits.totalToday).ceil()} habits left ✨',
                    style: AppTextStyles.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (habits.habits.isEmpty) ...[
              const DaeriSectionHeader(
                title: 'No habits yet',
                subtitle: 'Start with some suggestions or add your own!',
              ),
              const SizedBox(height: 12),
              const Text('Suggested habits 💡',
                  style: AppTextStyles.labelLarge),
              const SizedBox(height: 10),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _defaultHabits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final h = _defaultHabits[i];
                  return DaeriCard(
                    child: Row(
                      children: [
                        Text(h.$1, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(h.$2, style: AppTextStyles.bodyLarge)),
                        TextButton(
                          onPressed: () async {
                            await context.read<HabitProvider>().addHabit(
                                  name: h.$2,
                                  icon: h.$1,
                                  color: h.$3.toARGB32(),
                                  category: h.$4,
                                );
                          },
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ] else ...[
              const DaeriSectionHeader(title: 'Today\'s habits'),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: habits.habits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) =>
                    _HabitTile(habit: habits.habits[i], habits: habits),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddHabitSheet(),
    );
  }
}

class _HabitTile extends StatelessWidget {
  const _HabitTile({required this.habit, required this.habits});
  final HabitModel habit;
  final HabitProvider habits;

  @override
  Widget build(BuildContext context) {
    final done = habits.todayStatus[habit.id] ?? false;
    final color = Color(habit.color);

    return GestureDetector(
      onTap: () => habits.toggleHabit(habit.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: done ? color.withAlpha(80) : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: done ? Border.all(color: color, width: 1.5) : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Text(habit.icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                habit.name,
                style: AppTextStyles.bodyLarge.copyWith(
                  decoration: done ? TextDecoration.lineThrough : null,
                  color: done ? AppColors.textSecondary : AppColors.textPrimary,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: done ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: done ? color : AppColors.textHint,
                  width: 2,
                ),
              ),
              child: done
                  ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddHabitSheet extends StatefulWidget {
  const _AddHabitSheet();

  @override
  State<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<_AddHabitSheet> {
  final _nameCtrl = TextEditingController();
  String _icon = '✨';
  int _colorIdx = 0;

  static const _icons = ['✨', '💊', '💧', '📚', '🛁', '🌙', '🏃', '🍎', '🧘', '🎨'];
  static const _colors = [
    AppColors.dustyRose, AppColors.lavender, AppColors.sage,
    AppColors.sky, AppColors.study, AppColors.health,
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('New habit', style: AppTextStyles.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'Habit name'),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            Text('Icon', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              children: _icons.map((e) => GestureDetector(
                onTap: () => setState(() => _icon = e),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: _icon == e ? AppColors.dustyRose.withAlpha(100) : AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: _icon == e ? Border.all(color: AppColors.roseDark) : null,
                  ),
                  child: Center(child: Text(e, style: const TextStyle(fontSize: 22))),
                ),
              )).toList(),
            ),
            const SizedBox(height: 16),
            Text('Color', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: List.generate(_colors.length, (i) => GestureDetector(
                onTap: () => setState(() => _colorIdx = i),
                child: Container(
                  margin: const EdgeInsets.only(right: 10),
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: _colors[i],
                    shape: BoxShape.circle,
                    border: _colorIdx == i
                        ? Border.all(color: AppColors.textPrimary, width: 2.5)
                        : null,
                  ),
                ),
              )),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Add habit ✅'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    await context.read<HabitProvider>().addHabit(
          name: name,
          icon: _icon,
          color: _colors[_colorIdx].toARGB32(),
        );
    if (mounted) Navigator.pop(context);
  }
}
