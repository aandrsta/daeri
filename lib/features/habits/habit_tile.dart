part of 'habits_screen.dart';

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
