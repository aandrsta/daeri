import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/models.dart';
import '../../core/providers/cycle_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class _TimedBlock {
  _TimedBlock({
    required this.startMin,
    required this.endMin,
    this.event,
    this.task,
  });

  final int startMin;
  final int endMin;
  final PlanEventModel? event;
  final TodoModel? task;
  int col = 0;
  int colCount = 1;
}

/// Google Calendar-style Day Time-Grid (`00:00–23:00`) with a 7-day week strip
/// and an all-day / untimed tasks tray.
class PlanDayGrid extends StatefulWidget {
  const PlanDayGrid({
    super.key,
    required this.selectedDate,
    required this.events,
    required this.tasks,
    required this.showCycleOverlay,
    required this.cyclePhaseForDate,
    required this.hasItemsOnDate,
    required this.onSelectDate,
    required this.onTapEmptyHour,
    required this.onEditEvent,
    required this.onEditTask,
    required this.onToggleTask,
  });

  final DateTime selectedDate;
  final List<PlanEventModel> events;
  final List<TodoModel> tasks;
  final bool showCycleOverlay;
  final CyclePhase Function(DateTime) cyclePhaseForDate;
  final bool Function(DateTime) hasItemsOnDate;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<int> onTapEmptyHour;
  final ValueChanged<PlanEventModel> onEditEvent;
  final ValueChanged<TodoModel> onEditTask;
  final ValueChanged<TodoModel> onToggleTask;

  @override
  State<PlanDayGrid> createState() => _PlanDayGridState();
}

class _PlanDayGridState extends State<PlanDayGrid> {
  static const double _hourHeight = 56.0;
  static const double _timeColumnWidth = 48.0;

  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final initialHour = _isSameDay(widget.selectedDate, now)
        ? math.max(0, now.hour - 1)
        : 7;
    _scrollCtrl = ScrollController(
      initialScrollOffset: initialHour * _hourHeight,
    );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<_TimedBlock> _layoutTimedBlocks() {
    final blocks = <_TimedBlock>[];
    for (final e in widget.events) {
      final s = e.startMinutes;
      final end = e.endMinutes;
      if (!e.isAllDay && s != null && end != null) {
        blocks.add(
          _TimedBlock(
            startMin: s,
            endMin: math.max(s + 30, end),
            event: e,
          ),
        );
      }
    }
    for (final t in widget.tasks) {
      final m = t.dueTimeMinutes;
      if (m != null) {
        blocks.add(
          _TimedBlock(
            startMin: m,
            endMin: math.min(24 * 60, m + 45),
            task: t,
          ),
        );
      }
    }
    blocks.sort((a, b) {
      final cmp = a.startMin.compareTo(b.startMin);
      return cmp != 0 ? cmp : b.endMin.compareTo(a.endMin);
    });

    // Cluster overlapping intervals and assign columns greedily.
    var i = 0;
    while (i < blocks.length) {
      var clusterEnd = blocks[i].endMin;
      var j = i + 1;
      while (j < blocks.length && blocks[j].startMin < clusterEnd) {
        clusterEnd = math.max(clusterEnd, blocks[j].endMin);
        j++;
      }
      final colEndTimes = <int>[];
      for (var k = i; k < j; k++) {
        final b = blocks[k];
        var placed = false;
        for (var c = 0; c < colEndTimes.length; c++) {
          if (colEndTimes[c] <= b.startMin) {
            b.col = c;
            colEndTimes[c] = b.endMin;
            placed = true;
            break;
          }
        }
        if (!placed) {
          b.col = colEndTimes.length;
          colEndTimes.add(b.endMin);
        }
      }
      final totalCols = math.max(1, colEndTimes.length);
      for (var k = i; k < j; k++) {
        blocks[k].colCount = totalCols;
      }
      i = j;
    }

    return blocks;
  }

  Color? _cycleTint(CyclePhase phase) => switch (phase) {
        CyclePhase.menstruation => AppColors.error,
        CyclePhase.ovulation => AppColors.amberDark,
        CyclePhase.luteal => AppColors.roseDark,
        CyclePhase.follicular => AppColors.skyDark,
        CyclePhase.unknown => null,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );
    final monday = selected.subtract(Duration(days: selected.weekday - 1));
    final weekDays = List.generate(7, (i) => monday.add(Duration(days: i)));

    final allDayEvents = widget.events.where((e) => e.isAllDay).toList();
    final untimedTasks =
        widget.tasks.where((t) => t.dueTimeMinutes == null).toList();
    final timedBlocks = _layoutTimedBlocks();
    final isToday = _isSameDay(selected, today);
    final nowMinutes = now.hour * 60 + now.minute;

    return Column(
      children: [
        // ── 7-day week strip ───────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onSelectDate(
                        selected.subtract(const Duration(days: 7)),
                      ),
                      icon: const Icon(CupertinoIcons.chevron_left, size: 16),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat('EEE, d MMM yyyy')
                            .format(selected)
                            .toLowerCase(),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onSelectDate(
                        selected.add(const Duration(days: 7)),
                      ),
                      icon: const Icon(CupertinoIcons.chevron_right, size: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: weekDays.map((d) {
                    final isSel = _isSameDay(d, selected);
                    final isT = _isSameDay(d, today);
                    final hasItems = widget.hasItemsOnDate(d);
                    final phase = widget.showCycleOverlay
                        ? widget.cyclePhaseForDate(d)
                        : CyclePhase.unknown;
                    final cycleColor = _cycleTint(phase);
                    final wk = DateFormat('E').format(d)[0].toLowerCase();
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => widget.onSelectDate(d),
                        behavior: HitTestBehavior.opaque,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: isSel
                                ? AppColors.roseDark
                                : (isT
                                    ? AppColors.dustyRose.withAlpha(
                                        c.isDark ? 55 : 85,
                                      )
                                    : Colors.transparent),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                wk,
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 10,
                                  color: isSel
                                      ? Colors.white.withAlpha(220)
                                      : c.textHint,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${d.day}',
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontSize: 13,
                                  color: isSel ? Colors.white : c.textPrimary,
                                  fontWeight: isSel || isT
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (hasItems)
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? Colors.white
                                            : AppColors.lavenderDark,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  if (hasItems && cycleColor != null)
                                    const SizedBox(width: 3),
                                  if (cycleColor != null)
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? Colors.white.withAlpha(190)
                                            : cycleColor.withAlpha(185),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  if (!hasItems && cycleColor == null)
                                    const SizedBox(height: 5),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),

        // ── All-day events & untimed tasks tray ────────────────────────────
        if (allDayEvents.isNotEmpty || untimedTasks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DaeriCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'all-day & tasks',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...allDayEvents.map((e) {
                        final col = Color(e.color);
                        return GestureDetector(
                          onTap: () => widget.onEditEvent(e),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: col.withAlpha(c.isDark ? 75 : 145),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: col),
                            ),
                            child: Text(
                              e.title.toLowerCase(),
                              style: AppTextStyles.labelSmall.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }),
                      ...untimedTasks.map((t) {
                        return GestureDetector(
                          onTap: () => widget.onEditTask(t),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: c.surfaceAlt,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: c.divider),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () => widget.onToggleTask(t),
                                  child: Icon(
                                    t.isDone
                                        ? CupertinoIcons
                                            .check_mark_circled_solid
                                        : CupertinoIcons.circle,
                                    size: 14,
                                    color: t.isDone
                                        ? AppColors.sageDark
                                        : AppColors.roseDark,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  t.title.toLowerCase(),
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: t.isDone
                                        ? c.textHint
                                        : c.textPrimary,
                                    decoration: t.isDone
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),

        // ── 24-hour vertical timeline ──────────────────────────────────────
        Expanded(
          child: SingleChildScrollView(
            key: const PageStorageKey('plan_day_timeline'),
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(12, 4, 16, 100),
            child: SizedBox(
              height: _hourHeight * 24,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final trackWidth =
                      math.max(120.0, constraints.maxWidth - _timeColumnWidth);
                  return Stack(
                    children: [
                      // Hour rows
                      for (var h = 0; h < 24; h++)
                        Positioned(
                          top: h * _hourHeight,
                          left: 0,
                          right: 0,
                          height: _hourHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: _timeColumnWidth,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Text(
                                    '${h.toString().padLeft(2, '0')}:00',
                                    textAlign: TextAlign.right,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 10.5,
                                      color: c.textHint,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.translucent,
                                  onTap: () => widget.onTapEmptyHour(h),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border(
                                        top: BorderSide(
                                          color: c.divider,
                                          width: 0.9,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Positioned timed events & tasks
                      ...timedBlocks.map((b) {
                        final top = (b.startMin / 60.0) * _hourHeight;
                        final height = math.max(
                          28.0,
                          ((b.endMin - b.startMin) / 60.0) * _hourHeight - 2,
                        );
                        final colW = trackWidth / b.colCount;
                        final left = _timeColumnWidth + (b.col * colW) + 2;
                        final width = math.max(48.0, colW - 4);

                        if (b.event != null) {
                          final e = b.event!;
                          final col = Color(e.color);
                          final range =
                              '${e.startTime ?? ''}${e.endTime != null ? ' – ${e.endTime}' : ''}';
                          return Positioned(
                            top: top + 1,
                            left: left,
                            width: width,
                            height: height,
                            child: GestureDetector(
                              onTap: () => widget.onEditEvent(e),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: col.withAlpha(c.isDark ? 85 : 155),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border(
                                    left: BorderSide(color: col, width: 3.5),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      e.title.toLowerCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: c.textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (height >= 40)
                                      Text(
                                        e.location != null &&
                                                e.location!.isNotEmpty
                                            ? '$range · ${e.location!.toLowerCase()}'
                                            : range,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10,
                                          color: c.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }

                        final t = b.task!;
                        return Positioned(
                          top: top + 1,
                          left: left,
                          width: width,
                          height: height,
                          child: GestureDetector(
                            onTap: () => widget.onEditTask(t),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: c.cardBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: t.isDone
                                      ? AppColors.sageDark
                                      : AppColors.lavenderDark,
                                  width: 1.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => widget.onToggleTask(t),
                                    child: Icon(
                                      t.isDone
                                          ? CupertinoIcons
                                              .check_mark_circled_solid
                                          : CupertinoIcons.circle,
                                      size: 15,
                                      color: t.isDone
                                          ? AppColors.sageDark
                                          : AppColors.lavenderDark,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      t.title.toLowerCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: t.isDone
                                            ? c.textHint
                                            : c.textPrimary,
                                        decoration: t.isDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),

                      // Live current-time indicator line
                      if (isToday)
                        Positioned(
                          top: (nowMinutes / 60.0) * _hourHeight - 4,
                          left: _timeColumnWidth - 5,
                          right: 0,
                          child: IgnorePointer(
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.roseDark,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 1.6,
                                    color: AppColors.roseDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
