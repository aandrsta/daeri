part of 'habits_screen.dart';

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
