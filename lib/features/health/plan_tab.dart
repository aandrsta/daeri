import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/utils/notification_service.dart';
import '../../core/widgets/widgets.dart';
import 'plan_day_grid.dart';
import 'plan_item_sheet.dart';

enum _PlanViewMode { month, day, tasks }

enum _PlanTaskFilter { all, pending, noDate, today, overdue, important }

enum _PlanTaskSort { priority, dueDate, newest, oldest, az }

T? _maybeWatch<T>(BuildContext context) {
  try {
    return context.watch<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

class PlanTab extends StatefulWidget {
  const PlanTab({super.key});

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  _PlanViewMode _mode = _PlanViewMode.month;
  final Set<_PlanViewMode> _visitedModes = {_PlanViewMode.month};
  late DateTime _selectedDate;
  late DateTime _focusedMonth;
  bool _showCycleOverlay = true;
  bool _showUnscheduled = true;

  // Tasks list mode state
  bool _showCompleted = true;
  _PlanTaskFilter _filter = _PlanTaskFilter.all;
  _PlanTaskSort _sort = _PlanTaskSort.priority;
  String? _selectedTagId;

  void _selectMode(_PlanViewMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _visitedModes.add(mode);
    });
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _selectDate(DateTime d) {
    final normalized = DateTime(d.year, d.month, d.day);
    setState(() {
      _selectedDate = normalized;
      _focusedMonth = DateTime(normalized.year, normalized.month);
    });
  }

  String _filterLabel(_PlanTaskFilter f) => switch (f) {
        _PlanTaskFilter.all => 'all',
        _PlanTaskFilter.pending => 'pending',
        _PlanTaskFilter.noDate => 'no date',
        _PlanTaskFilter.today => 'today',
        _PlanTaskFilter.overdue => 'overdue',
        _PlanTaskFilter.important => 'important',
      };

  Future<void> _toggleTaskWithReward(TodoModel todo) async {
    final todos = context.read<TodoProvider>();
    final wasDone = todo.isDone;
    await todos.toggleTodo(todo.id);
    if (!wasDone && mounted) {
      await handleTaskCompletionRewards(
        context,
        'todo_${todo.id}',
        isHighPriorityTodo: todo.priority >= 1,
      );
    }
  }

  Future<void> _confirmDeleteTask(TodoModel todo) async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete task?',
      message: 'this task will be permanently removed.',
    );
    if (ok && mounted) {
      await context.read<TodoProvider>().deleteTodo(todo.id);
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'task deleted',
          type: DaeriToastType.info,
        );
      }
    }
  }

  Future<void> _confirmDeleteEvent(PlanEventModel event) async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete event?',
      message: 'this event will be permanently removed.',
    );
    if (ok && mounted) {
      await context.read<PlanEventProvider>().deleteEvent(event.id);
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'event deleted',
          type: DaeriToastType.info,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final todos = context.watch<TodoProvider>();
    final planEvents = _maybeWatch<PlanEventProvider>(context);
    final cycle = _maybeWatch<CycleProvider>(context);
    final healthTags = _maybeWatch<HealthTagProvider>(context);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isTodaySelected = _isSameDay(_selectedDate, today);

    final dayEvents = planEvents?.eventsForDate(_selectedDate) ?? const [];
    final dayTasks = todos.todosForDate(_selectedDate);
    final unscheduled = todos.unscheduledTodos;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // ── Compact Mode Switch + Cycle Overlay & Today Jump ─────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                _ModeChip(
                  label: 'month',
                  selected: _mode == _PlanViewMode.month,
                  onTap: () => _selectMode(_PlanViewMode.month),
                ),
                const SizedBox(width: 6),
                _ModeChip(
                  label: 'day',
                  selected: _mode == _PlanViewMode.day,
                  onTap: () => _selectMode(_PlanViewMode.day),
                ),
                const SizedBox(width: 6),
                _ModeChip(
                  label: 'tasks',
                  selected: _mode == _PlanViewMode.tasks,
                  onTap: () => _selectMode(_PlanViewMode.tasks),
                ),
                const Spacer(),
                if (_mode != _PlanViewMode.tasks && !isTodaySelected) ...[
                  GestureDetector(
                    onTap: () => _selectDate(today),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sky.withAlpha(c.isDark ? 60 : 120),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'today',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: c.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (_mode != _PlanViewMode.tasks && cycle != null)
                  GestureDetector(
                    onTap: () =>
                        setState(() => _showCycleOverlay = !_showCycleOverlay),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _showCycleOverlay
                            ? AppColors.dustyRose
                                .withAlpha(c.isDark ? 65 : 110)
                            : c.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _showCycleOverlay
                              ? AppColors.roseDark
                              : c.divider,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _showCycleOverlay
                                  ? AppColors.error
                                  : c.textHint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'cycle',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: _showCycleOverlay
                                  ? c.textPrimary
                                  : c.textSecondary,
                              fontWeight: _showCycleOverlay
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ── Active Mode Body ─────────────────────────────────────────────
          Expanded(
            child: IndexedStack(
              index: _mode.index,
              children: [
                _buildMonthView(
                  context: context,
                  today: today,
                  todos: todos,
                  planEvents: planEvents,
                  cycle: cycle,
                  dayEvents: dayEvents,
                  dayTasks: dayTasks,
                  unscheduled: unscheduled,
                ),
                if (_visitedModes.contains(_PlanViewMode.day))
                  PlanDayGrid(
                    key: const PageStorageKey('plan_day_grid'),
                    selectedDate: _selectedDate,
                    events: dayEvents,
                    tasks: dayTasks,
                    showCycleOverlay: _showCycleOverlay && cycle != null,
                    cyclePhaseForDate: (d) =>
                        cycle?.phaseForDate(d) ?? CyclePhase.unknown,
                    hasItemsOnDate: (d) {
                      final hasE =
                          (planEvents?.eventsForDate(d).isNotEmpty ?? false);
                      final hasT = todos.todosForDate(d).isNotEmpty;
                      return hasE || hasT;
                    },
                    onSelectDate: _selectDate,
                    onTapEmptyHour: (hour) => showPlanItemSheet(
                      context,
                      initialType: PlanItemType.event,
                      initialDate: _selectedDate,
                      initialStartTime: TimeOfDay(hour: hour, minute: 0),
                    ),
                    onEditEvent: (e) => showPlanItemSheet(
                      context,
                      existingEvent: e,
                    ),
                    onEditTask: (t) => showPlanItemSheet(
                      context,
                      existingTodo: t,
                    ),
                    onToggleTask: _toggleTaskWithReward,
                  )
                else
                  const SizedBox.shrink(),
                if (_visitedModes.contains(_PlanViewMode.tasks))
                  _buildTasksListView(
                    context: context,
                    todos: todos,
                    allHealthTags: healthTags?.tags ?? const <HealthTag>[],
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: _mode == _PlanViewMode.tasks ? 'add task' : 'add to plan',
        onPressed: () => showPlanItemSheet(
          context,
          initialType: _mode == _PlanViewMode.tasks
              ? PlanItemType.task
              : PlanItemType.event,
          initialDate: _mode == _PlanViewMode.tasks ? null : _selectedDate,
        ),
      ),
    );
  }

  Widget _buildMonthView({
    required BuildContext context,
    required DateTime today,
    required TodoProvider todos,
    required PlanEventProvider? planEvents,
    required CycleProvider? cycle,
    required List<PlanEventModel> dayEvents,
    required List<TodoModel> dayTasks,
    required List<TodoModel> unscheduled,
  }) {
    final c = context.daeriColors;
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1;
    final totalCells = leadingEmpty + daysInMonth;

    final selectedPhase = (_showCycleOverlay && cycle != null)
        ? cycle.phaseForDate(_selectedDate)
        : CyclePhase.unknown;

    return ListView(
      key: const PageStorageKey('plan_month_list'),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 100),
      children: [
        // ── Monthly Calendar Card ──────────────────────────────────────────
        DaeriCard(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month - 1,
                      );
                    }),
                    icon: const Icon(CupertinoIcons.chevron_left, size: 17),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_focusedMonth).toLowerCase(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() {
                      _focusedMonth = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month + 1,
                      );
                    }),
                    icon: const Icon(CupertinoIcons.chevron_right, size: 17),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: ['m', 't', 'w', 't', 'f', 's', 's']
                    .map(
                      (l) => Expanded(
                        child: Text(
                          l,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: c.textHint,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (_, i) {
                  if (i < leadingEmpty) return const SizedBox.shrink();
                  final dayNum = i - leadingEmpty + 1;
                  final d = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    dayNum,
                  );
                  final isSelected = _isSameDay(d, _selectedDate);
                  final isToday = _isSameDay(d, today);
                  final eventsOnDay =
                      planEvents?.eventsForDate(d) ?? const <PlanEventModel>[];
                  final tasksOnDay = todos.todosForDate(d);
                  final phase = (_showCycleOverlay && cycle != null)
                      ? cycle.phaseForDate(d)
                      : CyclePhase.unknown;
                  final isFertile = (_showCycleOverlay && cycle != null)
                      ? cycle.isFertileDate(d)
                      : false;

                  Color? cycleUnderline;
                  Color? subtleBg;
                  if (phase == CyclePhase.menstruation) {
                    cycleUnderline = AppColors.error.withAlpha(200);
                    subtleBg = AppColors.error.withAlpha(c.isDark ? 36 : 28);
                  } else if (phase == CyclePhase.ovulation) {
                    cycleUnderline = AppColors.amberDark.withAlpha(190);
                  } else if (isFertile) {
                    cycleUnderline = AppColors.sageDark.withAlpha(170);
                  } else if (phase == CyclePhase.luteal) {
                    cycleUnderline = AppColors.roseDark.withAlpha(130);
                  }

                  final dotColors = <Color>[
                    for (final e in eventsOnDay.take(2)) Color(e.color),
                    if (tasksOnDay.isNotEmpty) AppColors.lavenderDark,
                  ];

                  return GestureDetector(
                    onTap: () => _selectDate(d),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.roseDark
                            : (subtleBg ?? Colors.transparent),
                        borderRadius: BorderRadius.circular(12),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: AppColors.roseDark,
                                width: 1.6,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 12,
                              color: isSelected ? Colors.white : c.textPrimary,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (dotColors.isNotEmpty)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: dotColors
                                  .take(3)
                                  .map(
                                    (dc) => Container(
                                      width: 4.5,
                                      height: 4.5,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected ? Colors.white : dc,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            )
                          else
                            const SizedBox(height: 4.5),
                          if (cycleUnderline != null) ...[
                            const SizedBox(height: 2),
                            Container(
                              width: 14,
                              height: 2,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withAlpha(200)
                                    : cycleUnderline,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  const _LegendDot(
                    color: AppColors.dustyRose,
                    label: 'event',
                  ),
                  const _LegendDot(
                    color: AppColors.lavenderDark,
                    label: 'task',
                  ),
                  if (_showCycleOverlay &&
                      cycle != null &&
                      cycle.logs.isNotEmpty) ...[
                    const _LegendBar(
                      color: AppColors.error,
                      label: 'period',
                    ),
                    const _LegendBar(
                      color: AppColors.sageDark,
                      label: 'fertile',
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Selected Day Agenda Header ─────────────────────────────────────
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE, d MMM')
                        .format(_selectedDate)
                        .toLowerCase(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (selectedPhase != CyclePhase.unknown)
                    DaeriChip(
                      label: selectedPhase.name,
                      color: AppColors.dustyRose.withAlpha(
                        c.isDark ? 60 : 95,
                      ),
                      textColor: c.textPrimary,
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => _selectMode(_PlanViewMode.day),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('day grid'),
            ),
          ],
        ),
        const SizedBox(height: 6),

        if (dayEvents.isEmpty && dayTasks.isEmpty)
          DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                const Text('🗓️', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'nothing planned for this day yet',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => showPlanItemSheet(
                    context,
                    initialType: PlanItemType.event,
                    initialDate: _selectedDate,
                  ),
                  child: const Text('add'),
                ),
              ],
            ),
          ),

        ...dayEvents.map(
          (ev) => _PlanEventCard(
            event: ev,
            onEdit: () => showPlanItemSheet(context, existingEvent: ev),
            onDelete: () => _confirmDeleteEvent(ev),
          ),
        ),

        ...dayTasks.map(
          (todo) => _PlanTaskCard(
            todo: todo,
            onEdit: () => showPlanItemSheet(context, existingTodo: todo),
            onToggle: () => _toggleTaskWithReward(todo),
            onTogglePriority: () => todos.togglePriority(todo.id),
            onToggleSubtask: (stId) => todos.toggleSubtask(todo.id, stId),
            onDelete: () => _confirmDeleteTask(todo),
          ),
        ),

        // ── Collapsible Anytime / No-Deadline Tasks ────────────────────────
        const SizedBox(height: 14),
        InkWell(
          onTap: () => setState(() => _showUnscheduled = !_showUnscheduled),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              children: [
                Icon(
                  _showUnscheduled
                      ? CupertinoIcons.chevron_down
                      : CupertinoIcons.chevron_right,
                  size: 14,
                  color: c.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'anytime · no date (${unscheduled.length})',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => showPlanItemSheet(
                    context,
                    initialType: PlanItemType.task,
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('add task'),
                ),
              ],
            ),
          ),
        ),
        if (_showUnscheduled) ...[
          if (unscheduled.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                'tasks without a deadline will appear here.',
                style: AppTextStyles.caption,
              ),
            )
          else
            ...unscheduled.map(
              (todo) => _PlanTaskCard(
                todo: todo,
                onEdit: () => showPlanItemSheet(context, existingTodo: todo),
                onToggle: () => _toggleTaskWithReward(todo),
                onTogglePriority: () => todos.togglePriority(todo.id),
                onToggleSubtask: (stId) => todos.toggleSubtask(todo.id, stId),
                onDelete: () => _confirmDeleteTask(todo),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildTasksListView({
    required BuildContext context,
    required TodoProvider todos,
    required List<HealthTag> allHealthTags,
  }) {
    final c = context.daeriColors;
    final todayKey = formatDateKey(DateTime.now());

    bool matchesTag(TodoModel t) =>
        _selectedTagId == null || t.tags.contains(_selectedTagId);

    bool matchesFilter(TodoModel t) {
      if (!matchesTag(t)) return false;
      return switch (_filter) {
        _PlanTaskFilter.all => true,
        _PlanTaskFilter.pending => !t.isDone,
        _PlanTaskFilter.noDate => !t.isDone && t.dueDate == null,
        _PlanTaskFilter.today => t.dueDate == todayKey,
        _PlanTaskFilter.overdue =>
          !t.isDone && t.dueDate != null && t.dueDate!.compareTo(todayKey) < 0,
        _PlanTaskFilter.important => t.priority == 1,
      };
    }

    int compareTodos(TodoModel a, TodoModel b) => switch (_sort) {
          _PlanTaskSort.priority => b.priority != a.priority
              ? b.priority.compareTo(a.priority)
              : b.createdAt.compareTo(a.createdAt),
          _PlanTaskSort.dueDate => (a.dueDate ?? '9999-99-99')
              .compareTo(b.dueDate ?? '9999-99-99'),
          _PlanTaskSort.newest => b.createdAt.compareTo(a.createdAt),
          _PlanTaskSort.oldest => a.createdAt.compareTo(b.createdAt),
          _PlanTaskSort.az =>
            a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        };

    final pending = todos.pendingTodos.where(matchesFilter).toList()
      ..sort(compareTodos);
    final completed = _filter == _PlanTaskFilter.pending ||
            _filter == _PlanTaskFilter.overdue ||
            _filter == _PlanTaskFilter.noDate
        ? const <TodoModel>[]
        : (todos.completedTodos.where(matchesFilter).toList()
          ..sort(compareTodos));

    final noDateCount = todos.unscheduledTodos.length;

    if (todos.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      key: const PageStorageKey('plan_tasks_list'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.dustyRose.withAlpha(70),
                AppColors.lavender.withAlpha(70),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.dustyRose),
          ),
          child: Row(
            children: [
              const Text('📝', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pending.isEmpty
                          ? 'all caught up!'
                          : '${pending.length} task${pending.length == 1 ? '' : 's'} remaining',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$noDateCount no date · ${completed.length} completed',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ..._PlanTaskFilter.values.map((f) {
                final active = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(_filterLabel(f)),
                    selected: active,
                    selectedColor: AppColors.dustyRose.withAlpha(110),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }),
              const SizedBox(width: 4),
              PopupMenuButton<_PlanTaskSort>(
                onSelected: (s) => setState(() => _sort = s),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _PlanTaskSort.priority,
                    child: Text('sort: priority'),
                  ),
                  PopupMenuItem(
                    value: _PlanTaskSort.dueDate,
                    child: Text('sort: due date'),
                  ),
                  PopupMenuItem(
                    value: _PlanTaskSort.newest,
                    child: Text('sort: newest'),
                  ),
                  PopupMenuItem(
                    value: _PlanTaskSort.oldest,
                    child: Text('sort: oldest'),
                  ),
                  PopupMenuItem(
                    value: _PlanTaskSort.az,
                    child: Text('sort: a-z'),
                  ),
                ],
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: c.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.divider),
                  ),
                  child: Text(
                    'sort: ${_sort.name}',
                    style: AppTextStyles.labelSmall,
                  ),
                ),
              ),
              if (allHealthTags.isNotEmpty) ...[
                const SizedBox(width: 6),
                HealthTagFilterPill(
                  tags: allHealthTags,
                  selectedTagId: _selectedTagId,
                  onChanged: (id) => setState(() => _selectedTagId = id),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (pending.isEmpty && completed.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: DaeriEmptyState(
              emoji: '🌷',
              title: 'no tasks yet',
              subtitle: 'tap + to add a task with or without a deadline.',
              action: ElevatedButton(
                onPressed: () => showPlanItemSheet(
                  context,
                  initialType: PlanItemType.task,
                ),
                child: const Text('add first task'),
              ),
            ),
          ),
        ...pending.map(
          (todo) => _PlanTaskCard(
            todo: todo,
            onEdit: () => showPlanItemSheet(context, existingTodo: todo),
            onToggleSubtask: (stId) => todos.toggleSubtask(todo.id, stId),
            onToggle: () => _toggleTaskWithReward(todo),
            onTogglePriority: () => todos.togglePriority(todo.id),
            onDelete: () => _confirmDeleteTask(todo),
          ),
        ),
        if (completed.isNotEmpty) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () => setState(() => _showCompleted = !_showCompleted),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    _showCompleted
                        ? CupertinoIcons.chevron_down
                        : CupertinoIcons.chevron_right,
                    size: 15,
                    color: c.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'completed (${completed.length})',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_showCompleted)
            ...completed.map(
              (todo) => _PlanTaskCard(
                todo: todo,
                onEdit: () => showPlanItemSheet(context, existingTodo: todo),
                onToggle: () => todos.toggleTodo(todo.id),
                onTogglePriority: () => todos.togglePriority(todo.id),
                onDelete: () => _confirmDeleteTask(todo),
              ),
            ),
        ],
      ],
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.roseDark : c.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.roseDark : c.divider,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: selected ? Colors.white : c.textSecondary,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
      ],
    );
  }
}

class _LegendBar extends StatelessWidget {
  const _LegendBar({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 2.5,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
      ],
    );
  }
}

class _PlanEventCard extends StatelessWidget {
  const _PlanEventCard({
    required this.event,
    required this.onEdit,
    required this.onDelete,
  });

  final PlanEventModel event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final col = Color(event.color);
    final timeLabel = event.isAllDay
        ? 'all-day'
        : '${event.startTime ?? ''}${event.endTime != null ? ' – ${event.endTime}' : ''}';
    final hasLoc = event.location != null && event.location!.isNotEmpty;
    final hasNotes = event.notes != null && event.notes!.isNotEmpty;
    final hasReminder = event.reminderMinutesBefore != null;
    final hasRecurrence =
        event.recurrence != null && event.recurrence!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DaeriCard(
        onTap: onEdit,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 38,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: col,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title.toLowerCase(),
                    style: AppTextStyles.bodyLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (hasNotes) ...[
                    const SizedBox(height: 2),
                    Text(
                      event.notes!.toLowerCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _MetaBadge(
                        icon: CupertinoIcons.clock,
                        label: timeLabel,
                        bgColor: col.withAlpha(c.isDark ? 65 : 120),
                        iconColor: c.textPrimary,
                      ),
                      if (hasLoc)
                        _MetaBadge(
                          icon: CupertinoIcons.location,
                          label: event.location!.toLowerCase(),
                          bgColor: c.surfaceAlt,
                          iconColor: c.textSecondary,
                        ),
                      if (hasReminder)
                        _MetaBadge(
                          icon: CupertinoIcons.bell,
                          label: NotificationService.reminderOffsetLabel(
                            event.reminderMinutesBefore,
                          ),
                          bgColor: AppColors.sky.withAlpha(c.isDark ? 55 : 95),
                          iconColor: AppColors.skyDark,
                        ),
                      if (hasRecurrence)
                        _MetaBadge(
                          icon: CupertinoIcons.repeat,
                          label: event.recurrence!,
                          bgColor:
                              AppColors.lavender.withAlpha(c.isDark ? 55 : 95),
                          iconColor: AppColors.lavenderDark,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onDelete,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: Icon(
                CupertinoIcons.trash,
                size: 16,
                color: c.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  const _MetaBadge({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: iconColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _PlanTaskCard extends StatelessWidget {
  const _PlanTaskCard({
    required this.todo,
    required this.onEdit,
    required this.onToggle,
    required this.onTogglePriority,
    required this.onDelete,
    this.onToggleSubtask,
  });

  final TodoModel todo;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onTogglePriority;
  final VoidCallback onDelete;
  final ValueChanged<String>? onToggleSubtask;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final isImportant = todo.priority == 1;
    final hasNotes = todo.notes != null && todo.notes!.isNotEmpty;
    final hasDueDate = todo.dueDate != null;
    final hasDueTime = todo.dueTime != null && todo.dueTime!.isNotEmpty;
    final hasReminder = todo.reminderMinutesBefore != null;
    final hasRecurrence =
        todo.recurrence != null && todo.recurrence!.isNotEmpty;
    final hasSubtasks = todo.subtasks.isNotEmpty;
    final doneSubtasks = todo.subtasks.where((s) => s.isDone).length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DaeriCard(
        onTap: onEdit,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: onToggle,
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color:
                          todo.isDone ? AppColors.sageDark : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: todo.isDone
                            ? AppColors.sageDark
                            : (isImportant
                                ? AppColors.roseDark
                                : AppColors.dustyRose),
                        width: 2,
                      ),
                    ),
                    child: todo.isDone
                        ? const Icon(
                            CupertinoIcons.checkmark,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    todo.title.toLowerCase(),
                    style: AppTextStyles.bodyLarge.copyWith(
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      decoration: todo.isDone
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: todo.isDone ? c.textHint : c.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onTogglePriority,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 32, height: 32),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    isImportant
                        ? CupertinoIcons.star_fill
                        : CupertinoIcons.star,
                    size: 17,
                    color: isImportant ? AppColors.amber : c.textHint,
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 32, height: 32),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    CupertinoIcons.trash,
                    size: 16,
                    color: c.textHint,
                  ),
                ),
              ],
            ),
            if (hasNotes ||
                hasDueDate ||
                hasDueTime ||
                hasReminder ||
                hasRecurrence ||
                hasSubtasks)
              Padding(
                padding: const EdgeInsets.only(left: 34, top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasNotes)
                      Text(
                        todo.notes!.toLowerCase(),
                        style: AppTextStyles.caption.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    if (hasDueDate ||
                        hasDueTime ||
                        hasReminder ||
                        hasRecurrence ||
                        hasSubtasks) ...[
                      if (hasNotes) const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (hasDueDate)
                            _MetaBadge(
                              icon: CupertinoIcons.calendar,
                              label: hasDueTime
                                  ? '${DateFormat('MMM d').format(DateTime.parse(todo.dueDate!)).toLowerCase()} · ${todo.dueTime}'
                                  : DateFormat('MMM d')
                                      .format(DateTime.parse(todo.dueDate!))
                                      .toLowerCase(),
                              bgColor:
                                  AppColors.sky.withAlpha(c.isDark ? 55 : 85),
                              iconColor: AppColors.skyDark,
                            ),
                          if (hasReminder)
                            _MetaBadge(
                              icon: CupertinoIcons.bell,
                              label: NotificationService.reminderOffsetLabel(
                                todo.reminderMinutesBefore,
                              ),
                              bgColor: AppColors.dustyRose
                                  .withAlpha(c.isDark ? 55 : 85),
                              iconColor: AppColors.roseDark,
                            ),
                          if (hasRecurrence)
                            _MetaBadge(
                              icon: CupertinoIcons.repeat,
                              label: todo.recurrence!,
                              bgColor: AppColors.lavender
                                  .withAlpha(c.isDark ? 55 : 85),
                              iconColor: AppColors.lavenderDark,
                            ),
                          if (hasSubtasks)
                            _MetaBadge(
                              icon: CupertinoIcons.list_bullet,
                              label: '$doneSubtasks/${todo.subtasks.length}',
                              bgColor:
                                  AppColors.sage.withAlpha(c.isDark ? 55 : 85),
                              iconColor: AppColors.sageDark,
                            ),
                        ],
                      ),
                    ],
                    if (hasSubtasks && !todo.isDone && onToggleSubtask != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          children: todo.subtasks.map((st) {
                            return InkWell(
                              onTap: () => onToggleSubtask!(st.id),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  children: [
                                    Icon(
                                      st.isDone
                                          ? CupertinoIcons
                                              .check_mark_circled_solid
                                          : CupertinoIcons.circle,
                                      size: 14,
                                      color: st.isDone
                                          ? AppColors.sageDark
                                          : c.textHint,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        st.title.toLowerCase(),
                                        style: AppTextStyles.caption.copyWith(
                                          decoration: st.isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: st.isDone
                                              ? c.textHint
                                              : c.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
