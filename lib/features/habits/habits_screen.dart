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

class _HabitsScreenState extends State<HabitsScreen> {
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
    if (h < 12) return 'good morning ☀️';
    if (h < 17) return 'good afternoon 🌸';
    if (h < 21) return 'good evening 🌙';
    return 'good night 💤';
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
                                : AppColors.textPrimary,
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
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          allDone
                              ? 'all done! you\'re amazing 🎉'
                              : '${habits.completedToday} of ${habits.totalToday} done',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: allDone
                                ? Colors.white
                                : AppColors.textPrimary,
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
                'suggested habits 💡',
                style: AppTextStyles.labelLarge.copyWith(
                  color: AppColors.textSecondary,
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
                          child: const Text('Add'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ] else ...[
              Row(
                children: [
                  Text('today\'s habits', style: AppTextStyles.titleMedium),
                  const Spacer(),
                  Text(
                    '${habits.completedToday}/${habits.totalToday}',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.sageDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: habits.habits.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _HabitTile(
                  habit: habits.habits[i],
                  habits: habits,
                  onLongPress: () =>
                      _showHabitOptions(context, habits.habits[i], habits),
                ),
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

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddHabitSheet(),
    );
  }

  void _showHabitOptions(
    BuildContext context,
    HabitModel habit,
    HabitProvider provider,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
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
      backgroundColor: AppColors.cardBg,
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
        _badge('🔥 $cur day${cur == 1 ? '' : 's'}', AppColors.moodBurntOut),
        const SizedBox(width: 8),
        _badge('⭐ best $lng', AppColors.moodHappy),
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
    final color = Color(habit.color);
    final streak = habits.currentStreak(habit.id);

    return GestureDetector(
      onTap: () async {
        final wasDone = habits.todayStatus[habit.id] ?? false;
        await habits.toggleHabit(habit.id);
        if (!wasDone && context.mounted) {
          final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
          await handleTaskCompletionRewards(
            context,
            'habit:${habit.id}:$todayKey',
          );
        }
      },
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: done ? color.withAlpha(75) : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: done ? color : AppColors.divider,
            width: done ? 1.5 : 1.2,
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
                    habit.name,
                    style: AppTextStyles.bodyLarge.copyWith(
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.textSecondary,
                      color: done
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (streak > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '🔥 $streak day streak',
                      style: AppTextStyles.caption.copyWith(
                        color: done
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: done ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: done ? color : AppColors.textHint,
                  width: 2,
                ),
              ),
              child: done
                  ? const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add Habit Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class _AddHabitSheet extends StatefulWidget {
  const _AddHabitSheet();

  @override
  State<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<_AddHabitSheet> {
  final _nameCtrl = TextEditingController();
  String _icon = '✨';
  int _colorIdx = 0;

  static const _colors = [
    AppColors.dustyRose,
    AppColors.lavender,
    AppColors.sage,
    AppColors.sky,
    AppColors.study,
    AppColors.health,
    Color(0xFFFFD6B8), // peach
    Color(0xFFB8DDB8), // mint
    Color(0xFFF5D5E0), // blush pink
    Color(0xFFD8E2DC), // pastel eucalyptus
    Color(0xFFFDE2E4), // soft strawberry
    Color(0xFFE2ECE9), // seafoam mist
    Color(0xFFDFE7FD), // periwinkle
    Color(0xFFFFE5D9), // apricot cream
    Color(0xFFE8D5F5), // soft lilac
    Color(0xFFD4F0F0), // pastel aqua
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('new habit', style: AppTextStyles.titleLarge),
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
                          ? Border.all(color: AppColors.textPrimary, width: 2.5)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                ),
                child: const Text('add habit'),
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
      builder: (_, ctrl) => Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                  color: AppColors.divider,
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
                  color: AppColors.textSecondary,
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_focusedMonth).toLowerCase(),
                  style: AppTextStyles.titleMedium.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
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
                  color: isCurrentMonth
                      ? AppColors.divider
                      : AppColors.textSecondary,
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
                          color: AppColors.textSecondary,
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
                final isToday = d == today;
                final isFuture = d.isAfter(today);
                return Container(
                  decoration: BoxDecoration(
                    color: done
                        ? color
                        : isFuture
                        ? Colors.transparent
                        : AppColors.scaffoldBg,
                    shape: BoxShape.circle,
                    border: isToday
                        ? Border.all(
                            color: done ? AppColors.textPrimary : color,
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
                            ? AppColors.divider
                            : AppColors.textSecondary,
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
                const SizedBox(width: 16),
                const _LegendDot(color: AppColors.scaffoldBg, label: 'missed'),
                const SizedBox(width: 16),
                _LegendDot(
                  color: Colors.transparent,
                  borderColor: color,
                  label: 'today',
                ),
              ],
            ),
          ],
        ),
      ),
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
                : Border.all(color: AppColors.divider),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.textSecondary,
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
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.scaffoldBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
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
