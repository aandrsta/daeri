import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';
import 'pomodoro_sheet.dart';

class TodoTab extends StatefulWidget {
  const TodoTab({super.key});

  @override
  State<TodoTab> createState() => _TodoTabState();
}

enum _TodoFilter { all, pending, today, overdue, important }

enum _TodoSort { priority, dueDate, newest, oldest, az }

class _TodoTabState extends State<TodoTab> {
  bool _showCompleted = true;
  _TodoFilter _filter = _TodoFilter.all;
  _TodoSort _sort = _TodoSort.priority;
  String? _selectedTagId;

  Future<void> _openAddTodoSheet({TodoModel? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    final newTagCtrl = TextEditingController();
    final newSubtaskCtrl = TextEditingController();
    int priority = existing?.priority ?? 0;
    String? dueDate = existing?.dueDate;
    String? recurrence = existing?.recurrence;
    final selectedTags = List<String>.from(existing?.tags ?? const []);
    final subtasks = List<TodoSubtask>.from(existing?.subtasks ?? const []);
    final isEditing = existing != null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          final healthTags = ctx.watch<HealthTagProvider>();
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: ctx.daeriColors.divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    isEditing ? 'edit to-do' : 'new to-do',
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    autofocus: !isEditing,
                    textCapitalization: TextCapitalization.none,
                    decoration: const InputDecoration(
                      hintText: 'what do you need to do?',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'optional notes...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilterChip(
                        label: const Text('important'),
                        selected: priority == 1,
                        selectedColor: AppColors.study,
                        onSelected: (v) =>
                            setSheetState(() => priority = v ? 1 : 0),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        avatar: const Icon(CupertinoIcons.calendar, size: 15),
                        label: Text(
                          dueDate == null
                              ? 'due date'
                              : DateFormat(
                                  'MMM d',
                                ).format(DateTime.parse(dueDate!)).toLowerCase(),
                        ),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dueDate != null
                                ? DateTime.parse(dueDate!)
                                : DateTime.now(),
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 365),
                            ),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          if (picked != null) {
                            setSheetState(() {
                              dueDate = DateFormat('yyyy-MM-dd').format(picked);
                            });
                          }
                        },
                      ),
                      if (dueDate != null)
                        IconButton(
                          icon: const Icon(CupertinoIcons.xmark, size: 15),
                          onPressed: () => setSheetState(() => dueDate = null),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Recurrence selector
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final opt in [
                          (null, 'one-time'),
                          ('daily', 'daily'),
                          ('weekly', 'weekly'),
                          ('monthly', 'monthly'),
                        ]) ...[
                          ChoiceChip(
                            label: Text(opt.$2),
                            selected: recurrence == opt.$1,
                            selectedColor: AppColors.lavender.withAlpha(120),
                            onSelected: (_) =>
                                setSheetState(() => recurrence = opt.$1),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Subtasks editor
                  if (subtasks.isNotEmpty) ...[
                    ...subtasks.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final st = entry.value;
                      return Row(
                        children: [
                          Icon(
                            st.isDone
                                ? CupertinoIcons.check_mark_circled_solid
                                : CupertinoIcons.circle,
                            size: 16,
                            color: st.isDone
                                ? AppColors.sageDark
                                : ctx.daeriColors.textHint,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              st.title.toLowerCase(),
                              style: AppTextStyles.bodyMedium,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.xmark, size: 14),
                            onPressed: () =>
                                setSheetState(() => subtasks.removeAt(idx)),
                          ),
                        ],
                      );
                    }),
                    const SizedBox(height: 4),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newSubtaskCtrl,
                          decoration: const InputDecoration(
                            hintText: 'add subtask step...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () {
                          final txt = newSubtaskCtrl.text.trim();
                          if (txt.isEmpty) return;
                          newSubtaskCtrl.clear();
                          setSheetState(() {
                            subtasks.add(
                              TodoSubtask(
                                id: 'st_${DateTime.now().microsecondsSinceEpoch}',
                                title: txt,
                              ),
                            );
                          });
                        },
                        child: const Text('add step'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Shared health tags selector + inline creator
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...healthTags.tags.map((tag) {
                        final active = selectedTags.contains(tag.id);
                        return FilterChip(
                          label: Text('#${tag.name}'),
                          selected: active,
                          selectedColor: Color(tag.color).withAlpha(110),
                          onSelected: (v) => setSheetState(() {
                            if (v) {
                              selectedTags.add(tag.id);
                            } else {
                              selectedTags.remove(tag.id);
                            }
                          }),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newTagCtrl,
                          decoration: const InputDecoration(
                            hintText: 'add new tag...',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () async {
                          final created = await ctx
                              .read<HealthTagProvider>()
                              .addTag(newTagCtrl.text);
                          if (created != null) {
                            newTagCtrl.clear();
                            setSheetState(() {
                              if (!selectedTags.contains(created.id)) {
                                selectedTags.add(created.id);
                              }
                            });
                          }
                        },
                        child: const Text('add tag'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      final t = titleCtrl.text.trim();
                      if (t.isEmpty) return;
                      final todoProv = context.read<TodoProvider>();
                      if (isEditing) {
                        await todoProv.updateTodo(
                          existing.copyWith(
                            title: t,
                            notes: notesCtrl.text.trim(),
                            clearNotes: notesCtrl.text.trim().isEmpty,
                            priority: priority,
                            dueDate: dueDate,
                            clearDueDate: dueDate == null,
                            tags: selectedTags,
                            subtasks: subtasks,
                            recurrence: recurrence,
                            clearRecurrence: recurrence == null,
                          ),
                        );
                      } else {
                        await todoProv.addTodo(
                          title: t,
                          notes: notesCtrl.text.trim(),
                          priority: priority,
                          dueDate: dueDate,
                          tags: selectedTags,
                          subtasks: subtasks,
                          recurrence: recurrence,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        DaeriToast.show(
                          context,
                          message: isEditing ? 'to-do updated' : 'to-do added',
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(isEditing ? 'save changes' : 'add to-do'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = context.watch<TodoProvider>();
    HealthTagProvider? healthTags;
    try {
      healthTags = context.watch<HealthTagProvider>();
    } on ProviderNotFoundException {
      healthTags = null;
    }
    final allHealthTags = healthTags?.tags ?? const <HealthTag>[];
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());

    bool matchesTag(TodoModel t) =>
        _selectedTagId == null || t.tags.contains(_selectedTagId);

    bool matchesFilter(TodoModel t) {
      if (!matchesTag(t)) return false;
      return switch (_filter) {
        _TodoFilter.all => true,
        _TodoFilter.pending => !t.isDone,
        _TodoFilter.today => t.dueDate == todayKey,
        _TodoFilter.overdue =>
          !t.isDone && t.dueDate != null && t.dueDate!.compareTo(todayKey) < 0,
        _TodoFilter.important => t.priority == 1,
      };
    }

    int compareTodos(TodoModel a, TodoModel b) => switch (_sort) {
          _TodoSort.priority => b.priority != a.priority
              ? b.priority.compareTo(a.priority)
              : b.createdAt.compareTo(a.createdAt),
          _TodoSort.dueDate => (a.dueDate ?? '9999-99-99')
              .compareTo(b.dueDate ?? '9999-99-99'),
          _TodoSort.newest => b.createdAt.compareTo(a.createdAt),
          _TodoSort.oldest => a.createdAt.compareTo(b.createdAt),
          _TodoSort.az => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        };

    final pending = todos.pendingTodos.where(matchesFilter).toList()
      ..sort(compareTodos);
    final completed = _filter == _TodoFilter.pending ||
            _filter == _TodoFilter.overdue
        ? const <TodoModel>[]
        : (todos.completedTodos.where(matchesFilter).toList()
          ..sort(compareTodos));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: todos.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                // Summary pill banner
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
                              '${completed.length} completed',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Filter, Sort & Shared Tag chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ..._TodoFilter.values.map((f) {
                        final active = _filter == f;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(f.name),
                            selected: active,
                            selectedColor: AppColors.dustyRose.withAlpha(110),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        );
                      }),
                      const SizedBox(width: 4),
                      PopupMenuButton<_TodoSort>(
                        onSelected: (s) => setState(() => _sort = s),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: _TodoSort.priority,
                            child: Text('sort: priority'),
                          ),
                          PopupMenuItem(
                            value: _TodoSort.dueDate,
                            child: Text('sort: due date'),
                          ),
                          PopupMenuItem(
                            value: _TodoSort.newest,
                            child: Text('sort: newest'),
                          ),
                          PopupMenuItem(
                            value: _TodoSort.oldest,
                            child: Text('sort: oldest'),
                          ),
                          PopupMenuItem(
                            value: _TodoSort.az,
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
                            'sort: ${_sort.name}',
                            style: AppTextStyles.labelSmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (allHealthTags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: const Text('all tags'),
                            selected: _selectedTagId == null,
                            onSelected: (_) =>
                                setState(() => _selectedTagId = null),
                          ),
                        ),
                        ...allHealthTags.map(
                          (tag) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text('#${tag.name}'),
                              selected: _selectedTagId == tag.id,
                              selectedColor: Color(tag.color).withAlpha(110),
                              onSelected: (_) => setState(
                                () => _selectedTagId =
                                    _selectedTagId == tag.id ? null : tag.id,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                if (pending.isEmpty && completed.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: DaeriEmptyState(
                      emoji: '🌷',
                      title: 'no to-dos yet',
                      subtitle: 'tap + to jot down what you want to finish.',
                      action: ElevatedButton(
                        onPressed: _openAddTodoSheet,
                        child: const Text('add first to-do'),
                      ),
                    ),
                  ),

                ...pending.map(
                  (todo) => _TodoCard(
                    todo: todo,
                    onEdit: () => _openAddTodoSheet(existing: todo),
                    onFocus: () => PomodoroSheet.show(context, todo),
                    onToggleSubtask: (stId) =>
                        todos.toggleSubtask(todo.id, stId),
                    onToggle: () async {
                      await todos.toggleTodo(todo.id);
                      if (context.mounted) {
                        await handleTaskCompletionRewards(
                          context,
                          'todo_${todo.id}',
                          isHighPriorityTodo: todo.priority >= 1,
                        );
                      }
                    },
                    onTogglePriority: () => todos.togglePriority(todo.id),
                    onDelete: () async {
                      final ok = await showDaeriConfirmDialog(
                        context,
                        title: 'delete to-do?',
                        message: 'this task will be permanently removed.',
                      );
                      if (ok && context.mounted) {
                        await todos.deleteTodo(todo.id);
                        if (context.mounted) {
                          DaeriToast.show(
                            context,
                            message: 'to-do deleted',
                            type: DaeriToastType.info,
                          );
                        }
                      }
                    },
                  ),
                ),

                if (completed.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () =>
                        setState(() => _showCompleted = !_showCompleted),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _showCompleted
                                ? CupertinoIcons.chevron_down
                                : CupertinoIcons.chevron_right,
                            size: 15,
                            color: context.daeriColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'completed (${completed.length})',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: context.daeriColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showCompleted)
                    ...completed.map(
                      (todo) => _TodoCard(
                        todo: todo,
                        onEdit: () => _openAddTodoSheet(existing: todo),
                        onToggle: () => todos.toggleTodo(todo.id),
                        onTogglePriority: () => todos.togglePriority(todo.id),
                        onDelete: () async {
                          final ok = await showDaeriConfirmDialog(
                            context,
                            title: 'delete to-do?',
                            message: 'this task will be permanently removed.',
                          );
                          if (ok && context.mounted) {
                            await todos.deleteTodo(todo.id);
                            if (context.mounted) {
                              DaeriToast.show(
                                context,
                                message: 'to-do deleted',
                                type: DaeriToastType.info,
                              );
                            }
                          }
                        },
                      ),
                    ),
                ],
              ],
            ),
      floatingActionButton: DaeriFloatingAddButton(
        tooltip: 'add to-do',
        onPressed: _openAddTodoSheet,
      ),
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({
    required this.todo,
    required this.onEdit,
    required this.onToggle,
    required this.onTogglePriority,
    required this.onDelete,
    this.onFocus,
    this.onToggleSubtask,
  });

  final TodoModel todo;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onTogglePriority;
  final VoidCallback onDelete;
  final VoidCallback? onFocus;
  final ValueChanged<String>? onToggleSubtask;

  @override
  Widget build(BuildContext context) {
    final isImportant = todo.priority == 1;
    final hasNotes = todo.notes != null && todo.notes!.isNotEmpty;
    final hasDueDate = todo.dueDate != null;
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
                      color: todo.isDone
                          ? context.daeriColors.textHint
                          : context.daeriColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                if (onFocus != null && !todo.isDone)
                  IconButton(
                    onPressed: onFocus,
                    tooltip: 'focus timer',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(
                      CupertinoIcons.timer,
                      size: 16,
                      color: AppColors.lavenderDark,
                    ),
                  ),
                IconButton(
                  onPressed: onTogglePriority,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    isImportant ? CupertinoIcons.star_fill : CupertinoIcons.star,
                    size: 17,
                    color: isImportant
                        ? AppColors.amber
                        : context.daeriColors.textHint,
                  ),
                ),
                IconButton(
                  onPressed: onDelete,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    CupertinoIcons.trash,
                    size: 16,
                    color: context.daeriColors.textHint,
                  ),
                ),
              ],
            ),
            if (hasNotes || hasDueDate || hasRecurrence || hasSubtasks)
              Padding(
                padding: const EdgeInsets.only(left: 34, top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasNotes)
                      Text(
                        todo.notes!.toLowerCase(),
                        style: AppTextStyles.caption.copyWith(
                          color: context.daeriColors.textSecondary,
                        ),
                      ),
                    if (hasDueDate || hasRecurrence || hasSubtasks) ...[
                      if (hasNotes) const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (hasDueDate)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.sky.withAlpha(80),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.calendar,
                                    size: 11,
                                    color: AppColors.skyDark,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateFormat('MMM d')
                                        .format(DateTime.parse(todo.dueDate!))
                                        .toLowerCase(),
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (hasRecurrence)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.lavender.withAlpha(80),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.repeat,
                                    size: 11,
                                    color: AppColors.lavenderDark,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    todo.recurrence!,
                                    style: AppTextStyles.caption.copyWith(
                                      fontSize: 11,
                                      color: AppColors.lavenderDark,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (hasSubtasks)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.sage.withAlpha(80),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$doneSubtasks/${todo.subtasks.length} steps',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 11,
                                  color: AppColors.sageDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    if (hasSubtasks && !todo.isDone) ...[
                      const SizedBox(height: 6),
                      ...todo.subtasks.map(
                        (st) => GestureDetector(
                          onTap: () => onToggleSubtask?.call(st.id),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Icon(
                                  st.isDone
                                      ? CupertinoIcons.check_mark_circled_solid
                                      : CupertinoIcons.circle,
                                  size: 15,
                                  color: st.isDone
                                      ? AppColors.sageDark
                                      : context.daeriColors.textHint,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    st.title.toLowerCase(),
                                    style: AppTextStyles.caption.copyWith(
                                      decoration: st.isDone
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                      color: st.isDone
                                          ? context.daeriColors.textHint
                                          : context.daeriColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
    );
  }
}
