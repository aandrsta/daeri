import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

part 'habit_tile.dart';
part 'add_habit_sheet.dart';
part 'habit_calendar_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HabitsScreen
// ─────────────────────────────────────────────────────────────────────────────
class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

enum _HabitFilter { all, undone, done }

enum _HabitSort { defaultOrder, streak, undoneFirst, az }

class _HabitsScreenState extends State<HabitsScreen> {
  _HabitFilter _filter = _HabitFilter.all;
  _HabitSort _sort = _HabitSort.defaultOrder;
  String? _selectedTagId;

  static const _defaultHabits = [
    ('💊', 'take medication', AppColors.health, 'health'),
    ('💧', 'drink 8 glasses', AppColors.sky, 'health'),
    ('📚', 'sead 20 mins', AppColors.study, 'study'),
    ('🛁', 'self-care routine', AppColors.lavender, 'self-care'),
    ('🌙', 'sleep by 11pm', AppColors.mood, 'health'),
    ('🏃', 'move your body', AppColors.sage, 'health'),
    ('🧘', 'meditate', AppColors.lavender, 'self-care'),
    ('🍎', 'eat a veggie', AppColors.health, 'health'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HabitProvider>().loadHabits();
    });
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'good morning';
    if (h < 17) return 'good afternoon';
    if (h < 21) return 'good evening';
    return 'good night';
  }

  @override
  Widget build(BuildContext context) {
    final habits = context.watch<HabitProvider>();
    final pct = habits.totalToday == 0
        ? 0.0
        : habits.completedToday / habits.totalToday;
    final allDone = habits.totalToday > 0 && pct >= 1.0;

    return Scaffold(
      backgroundColor: widget.embedded ? Colors.transparent : null,
      appBar: widget.embedded
          ? null
          : AppBar(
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
      body: SingleChildScrollView(
        key: const PageStorageKey('habits_scroll'),
        padding: EdgeInsets.fromLTRB(
          16, 8, 16, DaeriFloatingAddButton.scrollClearance(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Progress Hero Card ───────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: allDone
                      ? [AppColors.sage, AppColors.sageDark.withAlpha(180)]
                      : [
                          AppColors.dustyRose.withAlpha(80),
                          AppColors.lavender.withAlpha(80),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: allDone ? AppColors.sageDark : AppColors.dustyRose,
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  // Progress ring
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: CustomPaint(
                      painter: _RingPainter(progress: pct, allDone: allDone),
                      child: Center(
                        child: Text(
                          '${(pct * 100).round()}%',
                          style: AppTextStyles.labelLarge.copyWith(
                            fontWeight: FontWeight.w800,
                            color: allDone
                                ? Colors.white
                                : context.daeriColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _greeting(),
                          style: AppTextStyles.caption.copyWith(
                            color: allDone
                                ? Colors.white.withAlpha(220)
                                : context.daeriColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          allDone
                              ? 'all done! you\'re amazing'
                              : '${habits.completedToday} of ${habits.totalToday} done',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: allDone
                                ? Colors.white
                                : context.daeriColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (!allDone && habits.totalToday > 0) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 7,
                              backgroundColor: Colors.white.withAlpha(100),
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.sageDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Habit list or empty state ────────────────────────────────
            if (habits.habits.isEmpty) ...[
              Text(
                'suggested habits',
                style: AppTextStyles.labelLarge.copyWith(
                  color: context.daeriColors.textSecondary,
                ),
              ),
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
                        Expanded(
                          child: Text(h.$2, style: AppTextStyles.bodyLarge),
                        ),
                        TextButton(
                          onPressed: () async {
                            await context.read<HabitProvider>().addHabit(
                              name: h.$2,
                              icon: h.$1,
                              color: h.$3.toARGB32(),
                              category: h.$4,
                            );
                          },
                          child: const Text('add'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ] else ...[
              Builder(
                builder: (context) {
                  final healthTags = context.watch<HealthTagProvider>();
                  final visibleHabits = habits.habits.where((h) {
                    if (_selectedTagId != null &&
                        !h.tags.contains(_selectedTagId)) {
                      return false;
                    }
                    final isDone = habits.todayStatus[h.id] ?? false;
                    return switch (_filter) {
                      _HabitFilter.all => true,
                      _HabitFilter.undone => !isDone,
                      _HabitFilter.done => isDone,
                    };
                  }).toList();

                  switch (_sort) {
                    case _HabitSort.defaultOrder:
                      break;
                    case _HabitSort.streak:
                      visibleHabits.sort(
                        (a, b) => habits
                            .currentStreak(b.id)
                            .compareTo(habits.currentStreak(a.id)),
                      );
                    case _HabitSort.undoneFirst:
                      visibleHabits.sort((a, b) {
                        final aDone = (habits.todayStatus[a.id] ?? false)
                            ? 1
                            : 0;
                        final bDone = (habits.todayStatus[b.id] ?? false)
                            ? 1
                            : 0;
                        return aDone.compareTo(bDone);
                      });
                    case _HabitSort.az:
                      visibleHabits.sort(
                        (a, b) => a.name.toLowerCase().compareTo(
                          b.name.toLowerCase(),
                        ),
                      );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'today\'s habits',
                            style: AppTextStyles.titleMedium,
                          ),
                          const Spacer(),
                          Text(
                            '${habits.completedToday}/${habits.totalToday}',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: AppColors.sageDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ..._HabitFilter.values.map(
                              (f) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(f.name),
                                  selected: _filter == f,
                                  selectedColor: AppColors.sage.withAlpha(110),
                                  onSelected: (_) =>
                                      setState(() => _filter = f),
                                ),
                              ),
                            ),
                            PopupMenuButton<_HabitSort>(
                              onSelected: (s) => setState(() => _sort = s),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: _HabitSort.defaultOrder,
                                  child: Text('sort: default'),
                                ),
                                PopupMenuItem(
                                  value: _HabitSort.streak,
                                  child: Text('sort: streak'),
                                ),
                                PopupMenuItem(
                                  value: _HabitSort.undoneFirst,
                                  child: Text('sort: undone first'),
                                ),
                                PopupMenuItem(
                                  value: _HabitSort.az,
                                  child: Text('sort: a-z'),
                                ),
                              ],
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.daeriColors.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: context.daeriColors.divider,
                                  ),
                                ),
                                child: Text(
                                  'sort: ${_sort == _HabitSort.defaultOrder ? 'default' : (_sort == _HabitSort.undoneFirst ? 'undone' : _sort.name)}',
                                  style: AppTextStyles.labelSmall,
                                ),
                              ),
                            ),
                            if (healthTags.tags.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              HealthTagFilterPill(
                                tags: healthTags.tags,
                                selectedTagId: _selectedTagId,
                                onChanged: (id) =>
                                    setState(() => _selectedTagId = id),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: visibleHabits.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _HabitTile(
                          habit: visibleHabits[i],
                          habits: habits,
                          onLongPress: () => _showHabitOptions(
                            context,
                            visibleHabits[i],
                            habits,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: widget.embedded ? MediaQuery.paddingOf(context).bottom : 0,
        ),
        child: DaeriFloatingAddButton(
          tooltip: 'add habit',
          onPressed: () => _showAddSheet(context),
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, {HabitModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddHabitSheet(existing: existing),
    );
  }

  void _showHabitOptions(
    BuildContext context,
    HabitModel habit,
    HabitProvider provider,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // streak info row
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Row(
                  children: [
                    Text(habit.icon, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(habit.name, style: AppTextStyles.titleMedium),
                          const SizedBox(height: 4),
                          _StreakBadges(habit: habit, provider: provider),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(
                  CupertinoIcons.snow,
                  color: AppColors.skyDark,
                ),
                title: Text(
                  provider.isFrozenToday(habit.id)
                      ? 'cancel rest day'
                      : 'rest day (freeze streak)',
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final wasFrozen = provider.isFrozenToday(habit.id);
                  await provider.toggleFreezeToday(habit.id);
                  if (context.mounted) {
                    DaeriToast.show(
                      context,
                      message: wasFrozen
                          ? 'rest day removed'
                          : 'streak frozen for today',
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.roseDark,
                ),
                title: const Text('edit habit'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showAddSheet(context, existing: habit);
                },
              ),
              ListTile(
                leading: const Icon(
                  CupertinoIcons.calendar,
                  color: AppColors.lavenderDark,
                ),
                title: const Text('view mini calendar'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showHabitCalendar(context, habit, provider);
                },
              ),
              ListTile(
                leading: const Icon(
                  CupertinoIcons.delete,
                  color: AppColors.roseDark,
                ),
                title: const Text('delete habit'),
                onTap: () {
                  Navigator.pop(ctx);
                  provider.deleteHabit(habit.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHabitCalendar(
    BuildContext context,
    HabitModel habit,
    HabitProvider provider,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _HabitCalendarSheet(habit: habit, provider: provider),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Circular progress ring painter
// ─────────────────────────────────────────────────────────────────────────────
class _RingPainter extends CustomPainter {
  final double progress;
  final bool allDone;
  const _RingPainter({required this.progress, required this.allDone});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const start = -math.pi / 2;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withAlpha(90)
        ..strokeWidth = 7
        ..style = PaintingStyle.stroke,
    );
    // Progress arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      start,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = allDone ? Colors.white : AppColors.sageDark
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.allDone != allDone;
}

// ─────────────────────────────────────────────────────────────────────────────
// Streak badges (current + longest)
// ─────────────────────────────────────────────────────────────────────────────
class _StreakBadges extends StatelessWidget {
  const _StreakBadges({required this.habit, required this.provider});
  final HabitModel habit;
  final HabitProvider provider;

  @override
  Widget build(BuildContext context) {
    final cur = provider.currentStreak(habit.id);
    final lng = provider.longestStreak(habit.id);
    return Row(
      children: [
        _badge('$cur day${cur == 1 ? '' : 's'} streak', AppColors.moodBurntOut),
        const SizedBox(width: 8),
        _badge('best $lng', AppColors.moodHappy),
      ],
    );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withAlpha(80),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Habit Tile
// ─────────────────────────────────────────────────────────────────────────────
