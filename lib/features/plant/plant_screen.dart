import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class PlantScreen extends StatelessWidget {
  const PlantScreen({super.key});

  int _daeriStreak(JournalProvider journal) {
    if (journal.entries.isEmpty) return 0;
    final dates = journal.entries
        .map(
          (e) => DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day),
        )
        .toSet();
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!dates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int count = 0;
    while (dates.contains(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  int _bestHabitStreak(HabitProvider habits) {
    int best = 0;
    for (final h in habits.habits) {
      final s = habits.currentStreak(h.id);
      if (s > best) best = s;
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final plant = context.watch<PlantProvider>();
    final journal = context.watch<JournalProvider>();
    final habits = context.watch<HabitProvider>();

    final daeriStreak = _daeriStreak(journal);
    final habitStreak = _bestHabitStreak(habits);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('my little plant 🪴'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // Plant Hero Card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: plant.isWilted
                    ? [
                        AppColors.study.withAlpha(110),
                        AppColors.dustyRose.withAlpha(80),
                      ]
                    : [
                        AppColors.sage.withAlpha(110),
                        AppColors.sky.withAlpha(90),
                      ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: plant.isWilted
                    ? AppColors.dustyRose
                    : AppColors.sageDark,
                width: 1.2,
              ),
            ),
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    plant.isWilted ? '🥀' : plant.stageEmoji,
                    key: ValueKey('${plant.stage.name}-${plant.isWilted}'),
                    style: const TextStyle(fontSize: 78),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  plant.isWilted
                      ? 'feeling a bit thirsty...'
                      : plant.stageLabel,
                  style: AppTextStyles.displayMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  plant.isWilted
                      ? 'water today to help your plant perk back up 💧'
                      : 'watered ${plant.waterPoints} time${plant.waterPoints == 1 ? '' : 's'} total',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: plant.stageProgress,
                    minHeight: 10,
                    backgroundColor: Colors.white.withAlpha(170),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.sageDark,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  plant.stage == PlantStage.thriving
                      ? 'max stage reached 🌸'
                      : '${plant.waterPoints} / ${plant.nextMilestonePoints} waters to next stage',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: plant.wateredToday
                        ? null
                        : () async {
                            final ok = await plant.waterPlant();
                            if (ok && context.mounted) {
                              DaeriToast.show(
                                context,
                                message:
                                    'plant watered! streak ${plant.streak}d 💧',
                              );
                            }
                          },
                    icon: Icon(
                      plant.wateredToday
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.drop_fill,
                      size: 18,
                    ),
                    label: Text(
                      plant.wateredToday
                          ? 'watered today :D'
                          : 'water plant today 💧',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.sageDark,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.sage.withAlpha(130),
                      disabledForegroundColor: AppColors.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('streaks & milestones', style: AppTextStyles.titleMedium),
          const SizedBox(height: 10),

          Row(
            children: [
              _StreakCard(
                emoji: '💧',
                label: 'plant streak',
                value: '${plant.streak} d',
              ),
              const SizedBox(width: 10),
              _StreakCard(
                emoji: '✍️',
                label: 'daeri streak',
                value: '$daeriStreak d',
              ),
              const SizedBox(width: 10),
              _StreakCard(
                emoji: '✅',
                label: 'habit streak',
                value: '$habitStreak d',
              ),
            ],
          ),
          const SizedBox(height: 12),

          DaeriCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'growth stages',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                ...PlantStage.values.map((s) {
                  final reached = plant.stage.index >= s.index;
                  final (emoji, name, req) = switch (s) {
                    PlantStage.seedling => ('🌱', 'seedling', '0+ waters'),
                    PlantStage.sprout => ('🌿', 'sprout', '3+ waters'),
                    PlantStage.growing => ('🪴', 'growing', '9+ waters'),
                    PlantStage.blooming => ('🌷', 'blooming', '18+ waters'),
                    PlantStage.thriving => ('🌸', 'thriving', '30+ waters'),
                  };
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            name,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: reached
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: reached
                                  ? AppColors.textPrimary
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                        Text(
                          req,
                          style: AppTextStyles.caption.copyWith(
                            color: reached
                                ? AppColors.sageDark
                                : AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({
    required this.emoji,
    required this.label,
    required this.value,
  });

  final String emoji;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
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
