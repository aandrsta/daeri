import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class TodoTab extends StatefulWidget {
  const TodoTab({super.key});

  @override
  State<TodoTab> createState() => _TodoTabState();
}

class _TodoTabState extends State<TodoTab> {
  bool _showCompleted = true;

  Future<void> _openAddTodoSheet() async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    int priority = 0;
    String? dueDate;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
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
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'new to-do ✨',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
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
                      label: const Text('important ⭐'),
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
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now().subtract(
                            const Duration(days: 1),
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
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final t = titleCtrl.text.trim();
                    if (t.isEmpty) return;
                    await context.read<TodoProvider>().addTodo(
                      title: t,
                      notes: notesCtrl.text.trim(),
                      priority: priority,
                      dueDate: dueDate,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      DaeriToast.show(context, message: 'to-do added ✨');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('add to-do'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final todos = context.watch<TodoProvider>();
    final pending = todos.pendingTodos;
    final completed = todos.completedTodos;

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
                const SizedBox(height: 14),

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
                    onToggle: () async {
                      await todos.toggleTodo(todo.id);
                      if (context.mounted) {
                        await handleTaskCompletionRewards(
                          context,
                          'todo:${todo.id}',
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
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'completed (${completed.length})',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: AppColors.textSecondary,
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
    required this.onToggle,
    required this.onTogglePriority,
    required this.onDelete,
  });

  final TodoModel todo;
  final VoidCallback onToggle;
  final VoidCallback onTogglePriority;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isImportant = todo.priority == 1;
    final hasNotes = todo.notes != null && todo.notes!.isNotEmpty;
    final hasDueDate = todo.dueDate != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DaeriCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onToggle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: todo.isDone ? AppColors.sageDark : Colors.transparent,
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
                          ? AppColors.textHint
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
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
                        ? const Color(0xFFE6A817)
                        : AppColors.textHint,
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
                  icon: const Icon(
                    CupertinoIcons.trash,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
            if (hasNotes || hasDueDate)
              Padding(
                padding: const EdgeInsets.only(left: 34, top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasNotes)
                      Text(
                        todo.notes!.toLowerCase(),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    if (hasDueDate) ...[
                      if (hasNotes) const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sky.withAlpha(80),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '📅 ${DateFormat('MMM d').format(DateTime.parse(todo.dueDate!)).toLowerCase()}',
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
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
