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
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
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
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: 'add habit',
        onPressed: () => _showAddSheet(context),
      ),
    );
  }

  void _showAddSheet(BuildContext context, {HabitModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
class _HabitTile extends StatelessWidget {
  const _HabitTile({
    required this.habit,
    required this.habits,
    required this.onLongPress,
  });
  final HabitModel habit;
  final HabitProvider habits;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final done = habits.todayStatus[habit.id] ?? false;
    final frozen = habits.isFrozenToday(habit.id);
    final progress = habits.progressToday(habit.id);
    final isScheduledToday = habit.isScheduledOn(DateTime.now());
    final color = Color(habit.color);
    final streak = habits.currentStreak(habit.id);
    final isCounter = habit.targetCount > 1;
    final unitText = habit.unit != null ? ' ${habit.unit}' : '';

    Future<void> triggerRewardIfDone(bool newlyDone) async {
      if (newlyDone && context.mounted) {
        final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
        await handleTaskCompletionRewards(
          context,
          'habit_${habit.id}_$todayKey',
        );
      }
    }

    return GestureDetector(
      onTap: () async {
        final newlyDone = await habits.toggleHabit(habit.id);
        await triggerRewardIfDone(newlyDone);
      },
      onLongPress: onLongPress,
      child: Opacity(
        opacity: isScheduledToday || done ? 1.0 : 0.65,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: done
                ? color.withAlpha(75)
                : frozen
                ? AppColors.sky.withAlpha(55)
                : (Theme.of(context).cardTheme.color ?? AppColors.cardBg),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: done
                  ? color
                  : frozen
                  ? AppColors.skyDark
                  : Theme.of(context).dividerColor,
              width: done || frozen ? 1.5 : 1.2,
            ),
            boxShadow: done
                ? [
                    BoxShadow(
                      color: color.withAlpha(60),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Text(habit.icon, style: const TextStyle(fontSize: 26)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name.toLowerCase(),
                      style: AppTextStyles.bodyLarge.copyWith(
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: context.daeriColors.textSecondary,
                        color: done
                            ? context.daeriColors.textSecondary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (streak > 0)
                          Text(
                            '$streak day streak',
                            style: AppTextStyles.caption.copyWith(
                              color: context.daeriColors.roseText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (habit.reminderTime != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.bell,
                                size: 11,
                                color: context.daeriColors.skyText,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                habit.reminderTime!,
                                style: AppTextStyles.caption.copyWith(
                                  color: context.daeriColors.skyText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        if (isCounter)
                          Text(
                            '$progress/${habit.targetCount}$unitText',
                            style: AppTextStyles.caption.copyWith(
                              color: done
                                  ? context.daeriColors.sageText
                                  : context.daeriColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (frozen)
                          Text(
                            'rest day',
                            style: AppTextStyles.caption.copyWith(
                              color: context.daeriColors.skyText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (!isScheduledToday && !done)
                          Text(
                            'off today',
                            style: AppTextStyles.caption.copyWith(
                              color: context.daeriColors.textHint,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isCounter) ...[
                GestureDetector(
                  onTap: () => habits.incrementHabit(habit.id, delta: -1),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: context.daeriColors.divider.withAlpha(140),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      CupertinoIcons.minus,
                      size: 14,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () async {
                    final newlyDone = await habits.incrementHabit(
                      habit.id,
                      delta: 1,
                    );
                    await triggerRewardIfDone(newlyDone);
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: done ? color : color.withAlpha(140),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      done ? Icons.check_rounded : CupertinoIcons.plus,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ] else
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: done
                        ? color
                        : frozen
                        ? AppColors.skyDark
                        : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: done
                          ? color
                          : frozen
                          ? AppColors.skyDark
                          : context.daeriColors.textHint,
                      width: 2,
                    ),
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: Colors.white,
                        )
                      : frozen
                      ? const Icon(
                          CupertinoIcons.snow,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add Habit Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class _AddHabitSheet extends StatefulWidget {
  const _AddHabitSheet({this.existing});
  final HabitModel? existing;

  @override
  State<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<_AddHabitSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _unitCtrl;
  final _newTagCtrl = TextEditingController();
  late String _icon;
  late int _colorIdx;
  late List<String> _selectedTags;
  late int _targetCount;
  late Set<int> _scheduledDays;
  String? _reminderTime;

  bool get _isEditing => widget.existing != null;

  static const _colors = AppColors.pastelSwatches;
  static const _dayLabels = ['m', 't', 'w', 't', 'f', 's', 's'];
  static const _dayShortNames = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];
  static const _reminderPresets = ['07:00', '09:00', '13:00', '20:00'];

  String get _scheduleSummary {
    if (_scheduledDays.length >= 7) return 'daily';
    final sorted = _scheduledDays.toList()..sort();
    return sorted.map((d) => _dayShortNames[(d - 1).clamp(0, 6)]).join(', ');
  }

  Future<void> _pickReminderTime() async {
    final mins = parseHmToMinutes(_reminderTime);
    final initial = mins != null
        ? TimeOfDay(hour: mins ~/ 60, minute: mins % 60)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _reminderTime = formatted);
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _unitCtrl = TextEditingController(text: e?.unit ?? '');
    _icon = e?.icon ?? '✨';
    _selectedTags = List<String>.from(e?.tags ?? const []);
    _targetCount = e?.targetCount ?? 1;
    _scheduledDays = Set<int>.from(
      e?.scheduledDays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _reminderTime = e?.reminderTime;
    final foundColor = e != null
        ? _colors.indexWhere((c) => c.toARGB32() == e.color)
        : 0;
    _colorIdx = foundColor >= 0 ? foundColor : 0;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _newTagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _isEditing ? 'edit habit' : 'new habit',
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                GestureDetector(
                  onTap: () => EmojiPickerSheet.show(
                    context,
                    onEmojiSelected: (e) {
                      setState(() => _icon = e);
                      Navigator.of(context).pop();
                    },
                  ),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.dustyRose.withAlpha(60),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.dustyRose),
                    ),
                    child: Center(
                      child: Text(_icon, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(hintText: 'habit name'),
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('color', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: List.generate(
                _colors.length,
                (i) => GestureDetector(
                  onTap: () => setState(() => _colorIdx = i),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _colors[i],
                      shape: BoxShape.circle,
                      border: _colorIdx == i
                          ? Border.all(color: c.textPrimary, width: 2.5)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Target Counter & Unit
            Text('daily target', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: _targetCount > 1
                      ? () => setState(() => _targetCount -= 1)
                      : null,
                  icon: const Icon(CupertinoIcons.minus_circle),
                ),
                Text(
                  '$_targetCount',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _targetCount += 1),
                  icon: const Icon(CupertinoIcons.plus_circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      hintText: 'unit (e.g. glasses, mins)',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Scheduled Days
            Text('schedule', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (idx) {
                final dayNum = idx + 1;
                final active = _scheduledDays.contains(dayNum);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (active && _scheduledDays.length > 1) {
                        _scheduledDays.remove(dayNum);
                      } else {
                        _scheduledDays.add(dayNum);
                      }
                    });
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: active ? AppColors.roseDark : c.surfaceAlt,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? AppColors.roseDark : c.divider,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _dayLabels[idx],
                        style: AppTextStyles.labelSmall.copyWith(
                          color: active ? Colors.white : c.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            // Reminder
            Row(
              children: [
                const Icon(
                  CupertinoIcons.bell,
                  size: 14,
                  color: AppColors.roseDark,
                ),
                const SizedBox(width: 5),
                Text('reminder', style: AppTextStyles.labelLarge),
                const Spacer(),
                if (_reminderTime != null)
                  Text(
                    '$_reminderTime · $_scheduleSummary',
                    style: AppTextStyles.caption.copyWith(
                      color: c.skyText,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  Text(
                    'off',
                    style: AppTextStyles.caption.copyWith(color: c.textHint),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('off'),
                      selected: _reminderTime == null,
                      selectedColor: AppColors.sky.withAlpha(140),
                      onSelected: (_) => setState(() => _reminderTime = null),
                    ),
                  ),
                  ..._reminderPresets.map(
                    (preset) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(preset),
                        selected: _reminderTime == preset,
                        selectedColor: AppColors.sky.withAlpha(140),
                        onSelected: (_) =>
                            setState(() => _reminderTime = preset),
                      ),
                    ),
                  ),
                  ChoiceChip(
                    avatar: const Icon(CupertinoIcons.clock, size: 14),
                    label: Text(
                      _reminderTime != null &&
                              !_reminderPresets.contains(_reminderTime)
                          ? _reminderTime!
                          : 'custom',
                    ),
                    selected:
                        _reminderTime != null &&
                        !_reminderPresets.contains(_reminderTime),
                    selectedColor: AppColors.sky.withAlpha(140),
                    onSelected: (_) => _pickReminderTime(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final healthTags = context.watch<HealthTagProvider>();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (healthTags.tags.isNotEmpty) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: healthTags.tags.map((tag) {
                          final active = _selectedTags.contains(tag.id);
                          return FilterChip(
                            label: Text('#${tag.name}'),
                            selected: active,
                            selectedColor: Color(tag.color).withAlpha(110),
                            onSelected: (v) => setState(() {
                              if (v) {
                                _selectedTags.add(tag.id);
                              } else {
                                _selectedTags.remove(tag.id);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _newTagCtrl,
                            decoration: const InputDecoration(
                              hintText: 'add new tag...',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () async {
                            final created = await context
                                .read<HealthTagProvider>()
                                .addTag(_newTagCtrl.text);
                            if (created != null && mounted) {
                              _newTagCtrl.clear();
                              setState(() {
                                if (!_selectedTags.contains(created.id)) {
                                  _selectedTags.add(created.id);
                                }
                              });
                            }
                          },
                          child: const Text('add tag'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                ),
                child: Text(_isEditing ? 'save changes' : 'add habit'),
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
    final provider = context.read<HabitProvider>();
    final days = _scheduledDays.toList()..sort();
    final unit = _unitCtrl.text.trim();
    if (_isEditing) {
      await provider.updateHabit(
        widget.existing!.copyWith(
          name: name,
          icon: _icon,
          color: _colors[_colorIdx].toARGB32(),
          tags: _selectedTags,
          targetCount: _targetCount,
          unit: unit.isEmpty ? null : unit,
          clearUnit: unit.isEmpty,
          scheduledDays: days,
          reminderTime: _reminderTime,
          clearReminderTime: _reminderTime == null,
        ),
      );
    } else {
      await provider.addHabit(
        name: name,
        icon: _icon,
        color: _colors[_colorIdx].toARGB32(),
        tags: _selectedTags,
        targetCount: _targetCount,
        unit: unit.isEmpty ? null : unit,
        scheduledDays: days,
        reminderTime: _reminderTime,
      );
    }
    if (mounted) Navigator.pop(context);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Habit Mini Calendar Sheet (monthly view with month navigation & legend)
// ─────────────────────────────────────────────────────────────────────────────
class _HabitCalendarSheet extends StatefulWidget {
  const _HabitCalendarSheet({required this.habit, required this.provider});
  final HabitModel habit;
  final HabitProvider provider;

  @override
  State<_HabitCalendarSheet> createState() => _HabitCalendarSheetState();
}

class _HabitCalendarSheetState extends State<_HabitCalendarSheet> {
  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
  }

  @override
  Widget build(BuildContext context) {
    final habit = widget.habit;
    final provider = widget.provider;
    final completedSet = provider.completedDatesFor(habit.id).toSet();
    final frozenSet = provider.frozenDatesFor(habit.id);
    final color = Color(habit.color);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonth = DateTime(now.year, now.month);
    final isCurrentMonth =
        _focusedMonth.year == currentMonth.year &&
        _focusedMonth.month == currentMonth.month;

    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = firstDay.weekday - 1; // Mon=0 .. Sun=6
    final totalCells = leadingEmpty + daysInMonth;

    final cur = provider.currentStreak(habit.id);
    final lng = provider.longestStreak(habit.id);
    final total = completedSet.length;

    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.45,
      maxChildSize: 0.88,
      expand: false,
      builder: (_, ctrl) {
        final c = context.daeriColors;
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: ctrl,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Text(habit.icon, style: const TextStyle(fontSize: 32)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      habit.name.toLowerCase(),
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Stat row
              Row(
                children: [
                  _StatChip('🔥', 'streak', '$cur d'),
                  const SizedBox(width: 10),
                  _StatChip('⭐', 'best', '$lng d'),
                  const SizedBox(width: 10),
                  _StatChip('✅', 'total', '$total'),
                ],
              ),
              const SizedBox(height: 20),
              // Month & Year Header + Navigation
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month - 1,
                      );
                    }),
                    icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                    color: c.textSecondary,
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_focusedMonth).toLowerCase(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: isCurrentMonth
                        ? null
                        : () => setState(() {
                            _focusedMonth = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month + 1,
                            );
                          }),
                    icon: const Icon(CupertinoIcons.chevron_right, size: 18),
                    color: isCurrentMonth ? c.divider : c.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Day-of-week headers (lowercase Mon-Sun)
              Row(
                children: ['m', 't', 'w', 't', 'f', 's', 's']
                    .map(
                      (l) => Expanded(
                        child: Text(
                          l,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              // Calendar grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (_, i) {
                  if (i < leadingEmpty) {
                    return const SizedBox.shrink();
                  }
                  final dayNum = i - leadingEmpty + 1;
                  final d = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    dayNum,
                  );
                  final key =
                      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
                  final done = completedSet.contains(key);
                  final isFrozen = frozenSet.contains(key);
                  final isToday = d == today;
                  final isFuture = d.isAfter(today);
                  return Container(
                    decoration: BoxDecoration(
                      color: done
                          ? color
                          : isFrozen
                          ? AppColors.sky
                          : isFuture
                          ? Colors.transparent
                          : c.surfaceAlt,
                      shape: BoxShape.circle,
                      border: isToday
                          ? Border.all(
                              color: done ? c.textPrimary : color,
                              width: 2,
                            )
                          : null,
                    ),
                    child: Center(
                      child: Text(
                        '$dayNum',
                        style: AppTextStyles.caption.copyWith(
                          color: done
                              ? Colors.white
                              : isFuture
                              ? c.divider
                              : c.textSecondary,
                          fontWeight: isToday || done
                              ? FontWeight.w800
                              : FontWeight.w500,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Legend
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _LegendDot(color: color, label: 'done'),
                  const SizedBox(width: 14),
                  const _LegendDot(color: AppColors.sky, label: 'rest'),
                  const SizedBox(width: 14),
                  _LegendDot(color: c.surfaceAlt, label: 'missed'),
                  const SizedBox(width: 14),
                  _LegendDot(
                    color: Colors.transparent,
                    borderColor: color,
                    label: 'today',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.borderColor,
  });

  final Color color;
  final String label;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 2)
                : Border.all(color: c.divider),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: c.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.emoji, this.label, this.value);
  final String emoji, label, value;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 2),
            Text(
              value,
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}
