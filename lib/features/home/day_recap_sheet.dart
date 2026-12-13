import 'dart:io';
import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import '../mood/mood_screen.dart';

T? _maybeWatch<T>(BuildContext context) {
  try {
    return context.watch<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// "That Day in Daeri" — cross-module summary sheet for a chosen calendar date.
class DayRecapSheet extends StatelessWidget {
  const DayRecapSheet({
    super.key,
    required this.date,
    this.onFilterFeedToDate,
  });

  final DateTime date;
  final VoidCallback? onFilterFeedToDate;

  static Future<void> show(
    BuildContext context, {
    required DateTime date,
    VoidCallback? onFilterFeedToDate,
  }) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => DayRecapSheet(
        date: date,
        onFilterFeedToDate: onFilterFeedToDate,
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final dateKey = DateFormat('yyyy-MM-dd').format(date);
    final dateTitle = DateFormat('EEE, d MMM yyyy').format(date).toLowerCase();

    final journal = _maybeWatch<JournalProvider>(context);
    final mood = _maybeWatch<MoodProvider>(context);
    final todos = _maybeWatch<TodoProvider>(context);
    final planEvents = _maybeWatch<PlanEventProvider>(context);
    final habits = _maybeWatch<HabitProvider>(context);
    final expenses = _maybeWatch<ExpenseProvider>(context);
    final cycle = _maybeWatch<CycleProvider>(context);
    final rollcall = _maybeWatch<RollcallProvider>(context);

    final dayRollcall = rollcall?.rollcallForDate(date);
    final dayEntries = (journal?.entries ?? const <EntryModel>[])
        .where((e) => _sameDay(e.createdAt, date))
        .toList();
    final dayMoods = mood?.logsForDate(date) ?? const <MoodLog>[];
    final dayEvents = planEvents?.eventsForDate(date) ?? const <PlanEventModel>[];
    final dayTodos = (todos?.todos ?? const <TodoModel>[])
        .where(
          (t) =>
              t.isDone &&
              t.completedAt != null &&
              _sameDay(t.completedAt!, date),
        )
        .toList();
    final dayHabits = (habits?.habits ?? const <HabitModel>[])
        .where((h) => habits!.completedDatesFor(h.id).contains(dateKey))
        .toList();
    final dayExpenses = (expenses?.expenses ?? const <ExpenseModel>[])
        .where((e) => _sameDay(e.spentAt, date))
        .toList();
    final dayExpenseTotal = dayExpenses.fold<int>(0, (s, e) => s + e.amount);
    final cyclePhase = cycle?.phaseForDate(date) ?? CyclePhase.unknown;

    final hasAnything =
        dayRollcall != null ||
        dayEntries.isNotEmpty ||
        dayMoods.isNotEmpty ||
        dayEvents.isNotEmpty ||
        dayTodos.isNotEmpty ||
        dayHabits.isNotEmpty ||
        dayExpenses.isNotEmpty ||
        cyclePhase != CyclePhase.unknown;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: SingleChildScrollView(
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
                        Text(
                          'that day in daeri',
                          style: AppTextStyles.caption.copyWith(
                            color: c.roseText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateTitle,
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (cyclePhase != CyclePhase.unknown)
                    DaeriChip(
                      label: cyclePhase.name,
                      color: AppColors.dustyRose.withAlpha(
                        c.isDark ? 65 : 105,
                      ),
                      textColor: c.textPrimary,
                    ),
                ],
              ),
              const SizedBox(height: 14),

              if (!hasAnything)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'nothing logged on this day yet',
                      style: AppTextStyles.caption,
                    ),
                  ),
                ),

              // ── Rollcall ──────────────────────────────────────────────────
              if (dayRollcall != null) ...[
                const _RecapSectionTitle('rollcall'),
                const SizedBox(height: 6),
                Builder(
                  builder: (_) {
                    final photoExists = dayRollcall.photoPath.isNotEmpty &&
                        File(dayRollcall.photoPath).existsSync();
                    return GestureDetector(
                      onTap: photoExists
                          ? () => FullscreenImageViewer.show(
                              context,
                              imagePaths: [
                                dayRollcall.photoPath,
                                if (dayRollcall.selfiePath != null &&
                                    File(dayRollcall.selfiePath!).existsSync())
                                  dayRollcall.selfiePath!,
                              ],
                              initialIndex: 0,
                            )
                          : null,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: c.divider),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: photoExists
                                  ? Image.file(
                                      File(dayRollcall.photoPath),
                                      width: 58,
                                      height: 58,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 58,
                                      height: 58,
                                      color: AppColors.lavender.withAlpha(70),
                                      child: const Center(
                                        child: Text(
                                          '📸',
                                          style: TextStyle(fontSize: 22),
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dayRollcall.caption?.isNotEmpty == true
                                        ? dayRollcall.caption!
                                        : dayRollcall.prompt,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${DateFormat('HH:mm').format(dayRollcall.capturedAt)} · ${dayRollcall.timelinessLabel}',
                                    style: AppTextStyles.captionOf(context),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],

              // ── Daets ─────────────────────────────────────────────────────
              if (dayEntries.isNotEmpty) ...[
                _RecapSectionTitle('daets (${dayEntries.length})'),
                const SizedBox(height: 6),
                ...dayEntries.map((entry) {
                  final timeStr = DateFormat('HH:mm').format(entry.createdAt);
                  final locked = entry.isLockedCapsule;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: locked
                          ? null
                          : () {
                              Navigator.pop(context);
                              context.push('/tweet/${entry.id}');
                            },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              locked
                                  ? 'sealed time capsule'
                                  : (entry.body.isEmpty
                                        ? '(media attachment)'
                                        : entry.body),
                              style: AppTextStyles.bodyMedium,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(timeStr, style: AppTextStyles.caption),
                                if (!locked && entry.location != null)
                                  LocationBadgePill(location: entry.location!),
                                if (!locked &&
                                    entry.weatherId != null &&
                                    entry.weatherId!.isNotEmpty)
                                  WeatherStampBadge(
                                    weatherId: entry.weatherId!,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],

              // ── Mood Check-ins ────────────────────────────────────────────
              if (dayMoods.isNotEmpty) ...[
                _RecapSectionTitle('mood (${dayMoods.length})'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: dayMoods.map((m) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: MoodScreen.colorForEmotion(
                          m.emotion,
                        ).withAlpha(c.isDark ? 65 : 100),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            MoodScreen.emojiForEmotion(m.emotion),
                            style: const TextStyle(fontSize: 14),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            m.emotion.toLowerCase(),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],

              // ── Planned Events ────────────────────────────────────────────
              if (dayEvents.isNotEmpty) ...[
                _RecapSectionTitle('events (${dayEvents.length})'),
                const SizedBox(height: 6),
                ...dayEvents.map((ev) {
                  final timeText = ev.isAllDay
                      ? 'all-day'
                      : '${ev.startTime ?? ''}${ev.endTime != null ? ' – ${ev.endTime}' : ''}';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Color(ev.color),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ev.title.toLowerCase(),
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(timeText, style: AppTextStyles.caption),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
              ],

              // ── Health: Habits & To-Dos ───────────────────────────────────
              if (dayHabits.isNotEmpty || dayTodos.isNotEmpty) ...[
                _RecapSectionTitle(
                  'completed (${dayHabits.length + dayTodos.length})',
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...dayHabits.map(
                      (h) => DaeriChip(
                        label: h.name.toLowerCase(),
                        color: AppColors.sage.withAlpha(c.isDark ? 65 : 105),
                        textColor: c.textPrimary,
                      ),
                    ),
                    ...dayTodos.map(
                      (t) => DaeriChip(
                        label: t.title.toLowerCase(),
                        color: AppColors.lavender.withAlpha(
                          c.isDark ? 65 : 105,
                        ),
                        textColor: c.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // ── Expenses ──────────────────────────────────────────────────
              if (dayExpenses.isNotEmpty) ...[
                _RecapSectionTitle(
                  'expenses · ${formatRupiah(dayExpenseTotal)}',
                ),
                const SizedBox(height: 6),
                ...dayExpenses.take(5).map((e) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.title,
                            style: AppTextStyles.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          formatRupiah(e.amount),
                          style: AppTextStyles.labelSmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
              ],

              if (onFilterFeedToDate != null)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      onFilterFeedToDate!();
                    },
                    child: const Text('filter timeline to this day'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecapSectionTitle extends StatelessWidget {
  const _RecapSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.labelLarge.copyWith(
        color: context.daeriColors.textSecondary,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

/// Random Memory / Throwback bottom sheet showing a shuffled past Daet.
class ThrowbackMemorySheet extends StatefulWidget {
  const ThrowbackMemorySheet({super.key, this.random});

  final math.Random? random;

  static Future<void> show(BuildContext context, {math.Random? random}) {
    final journal = context.read<JournalProvider>();
    final unlocked = journal.entries
        .where((e) => !e.isLockedCapsule)
        .toList(growable: false);
    if (unlocked.isEmpty) {
      DaeriToast.show(
        context,
        message: 'write a daet first to unlock throwbacks',
        type: DaeriToastType.info,
      );
      return Future.value();
    }
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => ThrowbackMemorySheet(random: random),
    );
  }

  @override
  State<ThrowbackMemorySheet> createState() => _ThrowbackMemorySheetState();
}

class _ThrowbackMemorySheetState extends State<ThrowbackMemorySheet> {
  late final math.Random _rng;
  EntryModel? _current;

  @override
  void initState() {
    super.initState();
    _rng = widget.random ?? math.Random();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current ??= _pickNext(context.read<JournalProvider>());
  }

  EntryModel? _pickNext(JournalProvider journal) {
    final pool = journal.entries
        .where((e) => !e.isLockedCapsule)
        .toList(growable: false);
    if (pool.isEmpty) return null;
    if (pool.length == 1) return pool.first;
    final others = _current == null
        ? pool
        : pool.where((e) => e.id != _current!.id).toList(growable: false);
    final source = others.isEmpty ? pool : others;
    return source[_rng.nextInt(source.length)];
  }

  String _relativeAgeLabel(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    final days = today.difference(day).inDays;
    if (days <= 0) return 'today';
    if (days == 1) return 'yesterday';
    if (days < 30) return '$days days ago';
    final months = days ~/ 30;
    if (months < 12) return '$months month${months == 1 ? '' : 's'} ago';
    final years = days ~/ 365;
    return '$years year${years == 1 ? '' : 's'} ago';
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final c = context.daeriColors;
    final entry = _current;
    if (entry == null) {
      return const SizedBox.shrink();
    }
    final mood = findMoodMeta(entry.moodId);
    final dateStr = DateFormat(
      'EEE, d MMM yyyy · HH:mm',
    ).format(entry.createdAt).toLowerCase();
    final validImages = entry.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DaeriSheetHandle(),
            const SizedBox(height: 14),
            Row(
              children: [
                DaeriChip(
                  label: 'throwback · ${_relativeAgeLabel(entry.createdAt)}',
                  color: AppColors.lavender.withAlpha(c.isDark ? 65 : 110),
                  textColor: c.textPrimary,
                ),
                const Spacer(),
                if (mood != null)
                  Text(mood.emoji, style: const TextStyle(fontSize: 18)),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(dateStr, style: AppTextStyles.caption),
                if (entry.location != null)
                  LocationBadgePill(location: entry.location!),
                if (entry.weatherId != null && entry.weatherId!.isNotEmpty)
                  WeatherStampBadge(weatherId: entry.weatherId!),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.surfaceAlt,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: c.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.body.isNotEmpty)
                    SimpleMarkdownText(content: entry.body),
                  if (validImages.isNotEmpty) ...[
                    if (entry.body.isNotEmpty) const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(validImages.first),
                        height: 160,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() => _current = _pickNext(journal));
                    },
                    child: const Text('shuffle again'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/tweet/${entry.id}');
                    },
                    child: const Text('open daet'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
