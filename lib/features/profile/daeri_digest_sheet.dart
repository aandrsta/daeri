import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

enum _DigestRange { week, month }

/// Offline visual life recap aggregating Journal, Mood, Habits, To-Do,
/// Expenses, Garden, and Daeri Quest progress for the current week or month.
class DaeriDigestSheet extends StatefulWidget {
  const DaeriDigestSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => const DaeriDigestSheet(),
    );
  }

  @override
  State<DaeriDigestSheet> createState() => _DaeriDigestSheetState();
}

class _DaeriDigestSheetState extends State<DaeriDigestSheet> {
  _DigestRange _range = _DigestRange.month;

  ({DateTime start, String label}) _periodWindow(DateTime now) {
    if (_range == _DigestRange.week) {
      final start = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 6));
      return (start: start, label: 'last 7 days');
    }
    return (
      start: DateTime(now.year, now.month, 1),
      label: DateFormat('MMMM yyyy').format(now).toLowerCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final now = DateTime.now();
    final window = _periodWindow(now);

    final journal = context.watch<JournalProvider>();
    final mood = context.watch<MoodProvider>();
    final habits = context.watch<HabitProvider>();
    final todos = context.watch<TodoProvider>();
    final expenses = context.watch<ExpenseProvider>();
    final plant = context.watch<PlantProvider>();
    final rpg = context.watch<RpgProvider>();

    // 1. Journal stats
    final periodDaets = journal.entries
        .where((e) => !e.createdAt.isBefore(window.start))
        .toList();
    final sealedCapsules =
        journal.entries.where((e) => e.isLockedCapsule).length;
    final weekdayCounts = <int, int>{};
    for (final e in periodDaets) {
      weekdayCounts[e.createdAt.weekday] =
          (weekdayCounts[e.createdAt.weekday] ?? 0) + 1;
    }
    const dayNames = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    String? topDay;
    if (weekdayCounts.isNotEmpty) {
      final best = weekdayCounts.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      topDay = dayNames[(best.key - 1).clamp(0, 6)];
    }

    // 2. Mood stats
    final periodMoods = mood.logs
        .where((m) => !m.date.isBefore(window.start))
        .toList();
    final moodFreq = <String, int>{};
    for (final m in periodMoods) {
      moodFreq[m.emotion] = (moodFreq[m.emotion] ?? 0) + 1;
    }
    MoodMeta? topMood;
    if (moodFreq.isNotEmpty) {
      final bestId = moodFreq.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      ).key;
      topMood = findMoodMeta(bestId);
    }
    final avgEnergy = periodMoods.isEmpty
        ? 0
        : (periodMoods.fold<int>(0, (s, m) => s + m.energy) /
                periodMoods.length)
            .round();

    // 3. Productivity stats
    final doneTodos = todos.todos
        .where(
          (t) =>
              t.isDone &&
              t.completedAt != null &&
              !t.completedAt!.isBefore(window.start),
        )
        .length;
    var bestHabitStreak = 0;
    for (final h in habits.habits) {
      final s = habits.currentStreak(h.id);
      if (s > bestHabitStreak) bestHabitStreak = s;
    }

    // 4. Expense stats
    final periodExpenses = expenses.expenses
        .where((e) => !e.spentAt.isBefore(window.start))
        .toList();
    final totalSpent = periodExpenses.fold<int>(0, (s, e) => s + e.amount);
    final catMap = <String, int>{};
    for (final e in periodExpenses) {
      catMap[e.categoryId] = (catMap[e.categoryId] ?? 0) + e.amount;
    }
    final topCats = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // 5. Garden & RPG stats
    final periodHarvests = plant.harvests
        .where((h) => !h.harvestedAt.isBefore(window.start))
        .length;

    String buildShareText() {
      final buf = StringBuffer()
        ..writeln('# daeri digest (${window.label})')
        ..writeln('- daets written: ${periodDaets.length}${topDay != null ? ' (most active: $topDay)' : ''}')
        ..writeln('- dominant mood: ${topMood?.label ?? 'none'} · avg energy $avgEnergy%')
        ..writeln('- to-dos cleared: $doneTodos · best habit streak: ${bestHabitStreak}d')
        ..writeln('- total spent: ${formatRupiah(totalSpent)}')
        ..writeln('- garden harvests: $periodHarvests · total harvests: ${plant.totalHarvests}')
        ..writeln('- daeri quest: lv. ${rpg.level}${rpg.heroJob != null ? ' ${rpg.heroJob!.label}' : ''} · tower best f.${rpg.towerBestFloor}');
      return buf.toString();
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DaeriSheetHandle(),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('daeri digest', style: AppTextStyles.titleLarge),
                      Text(window.label, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'share digest',
                  onPressed: () => SharePlus.instance.share(
                    ShareParams(
                      text: buildShareText(),
                      subject: 'daeri digest (${window.label})',
                    ),
                  ),
                  icon: const Icon(
                    CupertinoIcons.share,
                    size: 20,
                    color: AppColors.roseDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DaeriSegmentBar<_DigestRange>(
              options: const [
                DaeriSegmentOption(
                  value: _DigestRange.week,
                  label: 'this week',
                ),
                DaeriSegmentOption(
                  value: _DigestRange.month,
                  label: 'this month',
                ),
              ],
              selected: _range,
              onChanged: (v) => setState(() => _range = v),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2x2 Summary Grid
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: context.adaptiveAspectRatio(1.65),
                      children: [
                        _DigestStatTile(
                          title: 'daets',
                          value: '${periodDaets.length}',
                          sub: topDay != null
                              ? 'peak day: $topDay'
                              : (sealedCapsules > 0
                                    ? '$sealedCapsules sealed'
                                    : 'start writing'),
                          color: AppColors.dustyRose.withAlpha(
                            c.isDark ? 45 : 75,
                          ),
                        ),
                        _DigestStatTile(
                          title: 'mood',
                          value: topMood?.label ?? 'quiet',
                          sub: periodMoods.isNotEmpty
                              ? 'avg energy $avgEnergy%'
                              : 'no check-ins',
                          color: AppColors.lavender.withAlpha(
                            c.isDark ? 45 : 80,
                          ),
                        ),
                        _DigestStatTile(
                          title: 'productivity',
                          value: '$doneTodos done',
                          sub: 'best streak ${bestHabitStreak}d',
                          color: AppColors.sage.withAlpha(c.isDark ? 45 : 75),
                        ),
                        _DigestStatTile(
                          title: 'garden & quest',
                          value: 'lv. ${rpg.level}',
                          sub: '$periodHarvests harvests · f.${rpg.towerBestFloor}',
                          color: AppColors.study.withAlpha(c.isDark ? 40 : 95),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Expense Summary Card
                    DaeriCard(
                      color: c.surfaceAlt,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('expenses', style: AppTextStyles.labelLarge),
                              Text(
                                formatRupiah(totalSpent),
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: AppColors.roseDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          if (topCats.isEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'no expenses logged in this period',
                              style: AppTextStyles.caption,
                            ),
                          ] else ...[
                            const SizedBox(height: 8),
                            ...topCats.take(3).map((e) {
                              final cat = expenses.categoryById(e.key);
                              final pct = totalSpent > 0
                                  ? ((e.value / totalSpent) * 100).round()
                                  : 0;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(
                                  children: [
                                    Icon(
                                      cat.iconData,
                                      size: 13,
                                      color: Color(cat.color),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        cat.name,
                                        style: AppTextStyles.caption.copyWith(
                                          color: c.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${formatRupiah(e.value)} ($pct%)',
                                      style: AppTextStyles.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                    if (sealedCapsules > 0) ...[
                      const SizedBox(height: 10),
                      DaeriCard(
                        color: AppColors.lavender.withAlpha(
                          c.isDark ? 40 : 55,
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(
                              CupertinoIcons.lock_fill,
                              size: 16,
                              color: AppColors.lavenderDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$sealedCapsules sealed time capsule${sealedCapsules == 1 ? '' : 's'} waiting for the future',
                              style: AppTextStyles.caption.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DigestStatTile extends StatelessWidget {
  const _DigestStatTile({
    required this.title,
    required this.value,
    required this.sub,
    required this.color,
  });

  final String title;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: AppTextStyles.caption.copyWith(
              color: c.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: AppTextStyles.caption.copyWith(
              color: c.textSecondary,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
