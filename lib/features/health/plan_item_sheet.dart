import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/notification_service.dart';
import '../../core/widgets/widgets.dart';

enum PlanItemType { task, event }

String formatDateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String formatTimeOfDay(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay? parseHmToTimeOfDay(String? hm) {
  final mins = parseHmToMinutes(hm);
  if (mins == null) return null;
  return TimeOfDay(hour: mins ~/ 60, minute: mins % 60);
}

Future<void> showPlanItemSheet(
  BuildContext context, {
  PlanItemType initialType = PlanItemType.task,
  TodoModel? existingTodo,
  PlanEventModel? existingEvent,
  DateTime? initialDate,
  TimeOfDay? initialStartTime,
}) {
  return showDaeriBottomSheet<void>(
    context,
    topRadius: 28,
    builder: (_) => _PlanItemSheetBody(
      initialType: existingEvent != null
          ? PlanItemType.event
          : (existingTodo != null ? PlanItemType.task : initialType),
      existingTodo: existingTodo,
      existingEvent: existingEvent,
      initialDate: initialDate,
      initialStartTime: initialStartTime,
    ),
  );
}

class _PlanItemSheetBody extends StatefulWidget {
  const _PlanItemSheetBody({
    required this.initialType,
    this.existingTodo,
    this.existingEvent,
    this.initialDate,
    this.initialStartTime,
  });

  final PlanItemType initialType;
  final TodoModel? existingTodo;
  final PlanEventModel? existingEvent;
  final DateTime? initialDate;
  final TimeOfDay? initialStartTime;

  @override
  State<_PlanItemSheetBody> createState() => _PlanItemSheetBodyState();
}

class _PlanItemSheetBodyState extends State<_PlanItemSheetBody> {
  late PlanItemType _type;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _locationCtrl;
  final _newTagCtrl = TextEditingController();
  final _newSubtaskCtrl = TextEditingController();

  // Task fields
  int _priority = 0;
  String? _taskDueDate;
  String? _taskDueTime;
  int? _taskReminderMinutes;
  String? _taskRecurrence;
  late List<TodoSubtask> _subtasks;

  // Event fields
  late String _eventStartDate;
  String? _eventEndDate;
  bool _eventAllDay = true;
  String? _eventStartTime;
  String? _eventEndTime;
  late int _eventColor;
  String? _eventRecurrence;
  int? _eventReminderMinutes;

  // Shared
  late List<String> _selectedTags;

  bool get _isEditing =>
      widget.existingTodo != null || widget.existingEvent != null;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    final defaultDate = widget.initialDate ?? DateTime.now();
    final defaultDateKey = formatDateKey(defaultDate);
    final initTime = widget.initialStartTime;

    final todo = widget.existingTodo;
    final event = widget.existingEvent;

    _titleCtrl = TextEditingController(
      text: todo?.title ?? event?.title ?? '',
    );
    _notesCtrl = TextEditingController(
      text: todo?.notes ?? event?.notes ?? '',
    );
    _locationCtrl = TextEditingController(text: event?.location ?? '');

    // Task defaults
    _priority = todo?.priority ?? 0;
    _taskDueDate = todo != null
        ? todo.dueDate
        : (widget.initialDate != null ? defaultDateKey : null);
    _taskDueTime = todo != null
        ? todo.dueTime
        : (initTime != null ? formatTimeOfDay(initTime) : null);
    _taskReminderMinutes = todo?.reminderMinutesBefore;
    _taskRecurrence = todo?.recurrence;
    _subtasks = List<TodoSubtask>.from(todo?.subtasks ?? const []);

    // Event defaults
    _eventStartDate = event?.startDate ?? defaultDateKey;
    _eventEndDate = event?.endDate;
    if (event != null) {
      _eventAllDay = event.isAllDay;
      _eventStartTime = event.startTime;
      _eventEndTime = event.endTime;
    } else if (initTime != null) {
      _eventAllDay = false;
      _eventStartTime = formatTimeOfDay(initTime);
      final endHour = (initTime.hour + 1).clamp(0, 23);
      _eventEndTime = formatTimeOfDay(
        TimeOfDay(hour: endHour, minute: initTime.minute),
      );
    } else {
      _eventAllDay = true;
      _eventStartTime = '09:00';
      _eventEndTime = '10:00';
    }
    _eventColor = event?.color ?? AppColors.dustyRose.toARGB32();
    _eventRecurrence = event?.recurrence;
    _eventReminderMinutes = event?.reminderMinutesBefore;

    _selectedTags = List<String>.from(
      todo?.tags ?? event?.tags ?? const [],
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _locationCtrl.dispose();
    _newTagCtrl.dispose();
    _newSubtaskCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTaskDate() async {
    final init = _taskDueDate != null
        ? (DateTime.tryParse(_taskDueDate!) ?? DateTime.now())
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() => _taskDueDate = formatDateKey(picked));
    }
  }

  Future<void> _pickTaskTime() async {
    final init =
        parseHmToTimeOfDay(_taskDueTime) ?? const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: init);
    if (picked != null) {
      setState(() => _taskDueTime = formatTimeOfDay(picked));
    }
  }

  Future<void> _pickEventStartDate() async {
    final init = DateTime.tryParse(_eventStartDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      final key = formatDateKey(picked);
      setState(() {
        _eventStartDate = key;
        if (_eventEndDate != null && _eventEndDate!.compareTo(key) < 0) {
          _eventEndDate = null;
        }
      });
    }
  }

  Future<void> _pickEventEndDate() async {
    final start = DateTime.tryParse(_eventStartDate) ?? DateTime.now();
    final init = _eventEndDate != null
        ? (DateTime.tryParse(_eventEndDate!) ?? start)
        : start.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: init.isBefore(start) ? start : init,
      firstDate: start,
      lastDate: start.add(const Duration(days: 365)),
    );
    if (picked != null) {
      final key = formatDateKey(picked);
      setState(() {
        _eventEndDate = key == _eventStartDate ? null : key;
      });
    }
  }

  Future<void> _pickEventTime({required bool isStart}) async {
    final current = isStart
        ? (parseHmToTimeOfDay(_eventStartTime) ??
            const TimeOfDay(hour: 9, minute: 0))
        : (parseHmToTimeOfDay(_eventEndTime) ??
            const TimeOfDay(hour: 10, minute: 0));
    final picked = await showTimePicker(context: context, initialTime: current);
    if (picked == null) return;
    final formatted = formatTimeOfDay(picked);
    setState(() {
      if (isStart) {
        _eventStartTime = formatted;
        final sMin = parseHmToMinutes(_eventStartTime) ?? 0;
        final eMin = parseHmToMinutes(_eventEndTime) ?? 0;
        if (eMin <= sMin) {
          final nextEnd = (sMin + 60).clamp(0, 23 * 60 + 55);
          _eventEndTime = formatTimeOfDay(
            TimeOfDay(hour: nextEnd ~/ 60, minute: nextEnd % 60),
          );
        }
      } else {
        _eventEndTime = formatted;
      }
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;

    if (_type == PlanItemType.task) {
      final todoProv = context.read<TodoProvider>();
      final hasDate = _taskDueDate != null && _taskDueDate!.isNotEmpty;
      final existing = widget.existingTodo;
      if (existing != null) {
        await todoProv.updateTodo(
          existing.copyWith(
            title: title,
            notes: _notesCtrl.text.trim(),
            clearNotes: _notesCtrl.text.trim().isEmpty,
            priority: _priority,
            dueDate: _taskDueDate,
            clearDueDate: !hasDate,
            dueTime: hasDate ? _taskDueTime : null,
            clearDueTime: !hasDate || _taskDueTime == null,
            reminderMinutesBefore: hasDate ? _taskReminderMinutes : null,
            clearReminderMinutesBefore:
                !hasDate || _taskReminderMinutes == null,
            tags: _selectedTags,
            subtasks: _subtasks,
            recurrence: _taskRecurrence,
            clearRecurrence: _taskRecurrence == null,
          ),
        );
      } else {
        await todoProv.addTodo(
          title: title,
          notes: _notesCtrl.text.trim(),
          priority: _priority,
          dueDate: hasDate ? _taskDueDate : null,
          dueTime: hasDate ? _taskDueTime : null,
          reminderMinutesBefore: hasDate ? _taskReminderMinutes : null,
          tags: _selectedTags,
          subtasks: _subtasks,
          recurrence: _taskRecurrence,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      DaeriToast.show(
        context,
        message: existing != null ? 'task updated' : 'task added',
      );
      return;
    }

    final eventProv = context.read<PlanEventProvider>();
    final existing = widget.existingEvent;
    if (existing != null) {
      await eventProv.updateEvent(
        existing.copyWith(
          title: title,
          notes: _notesCtrl.text.trim(),
          clearNotes: _notesCtrl.text.trim().isEmpty,
          location: _locationCtrl.text.trim(),
          clearLocation: _locationCtrl.text.trim().isEmpty,
          startDate: _eventStartDate,
          endDate: _eventEndDate,
          clearEndDate: _eventEndDate == null,
          startTime: _eventAllDay ? null : (_eventStartTime ?? '09:00'),
          clearStartTime: _eventAllDay,
          endTime: _eventAllDay ? null : (_eventEndTime ?? '10:00'),
          clearEndTime: _eventAllDay,
          isAllDay: _eventAllDay,
          color: _eventColor,
          tags: _selectedTags,
          recurrence: _eventRecurrence,
          clearRecurrence: _eventRecurrence == null,
          reminderMinutesBefore: _eventReminderMinutes,
          clearReminderMinutesBefore: _eventReminderMinutes == null,
        ),
      );
    } else {
      await eventProv.addEvent(
        title: title,
        notes: _notesCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        startDate: _eventStartDate,
        endDate: _eventEndDate,
        startTime: _eventAllDay ? null : (_eventStartTime ?? '09:00'),
        endTime: _eventAllDay ? null : (_eventEndTime ?? '10:00'),
        isAllDay: _eventAllDay,
        color: _eventColor,
        tags: _selectedTags,
        recurrence: _eventRecurrence,
        reminderMinutesBefore: _eventReminderMinutes,
      );
    }
    if (!mounted) return;
    Navigator.pop(context);
    DaeriToast.show(
      context,
      message: existing != null ? 'event updated' : 'event added',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    HealthTagProvider? healthTags;
    try {
      healthTags = context.watch<HealthTagProvider>();
    } on ProviderNotFoundException {
      healthTags = null;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DaeriSheetHandle(width: 40),
              const SizedBox(height: 14),
              if (!_isEditing) ...[
                DaeriSegmentBar<PlanItemType>(
                  options: const [
                    DaeriSegmentOption(
                      value: PlanItemType.task,
                      label: 'task',
                    ),
                    DaeriSegmentOption(
                      value: PlanItemType.event,
                      label: 'event',
                    ),
                  ],
                  selected: _type,
                  onChanged: (v) => setState(() => _type = v),
                ),
                const SizedBox(height: 14),
              ] else ...[
                Text(
                  _type == PlanItemType.task ? 'edit task' : 'edit event',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _titleCtrl,
                autofocus: !_isEditing,
                textCapitalization: TextCapitalization.none,
                decoration: InputDecoration(
                  hintText: _type == PlanItemType.task
                      ? 'what do you need to do?'
                      : 'event title...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'optional notes...',
                ),
              ),
              const SizedBox(height: 12),

              if (_type == PlanItemType.task)
                ..._buildTaskFields(c)
              else
                ..._buildEventFields(c),

              if (healthTags != null) ...[
                const SizedBox(height: 12),
                Text('tags', style: AppTextStyles.labelLarge),
                const SizedBox(height: 6),
                if (healthTags.tags.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: healthTags.tags.map((tag) {
                      final active = _selectedTags.contains(tag.id);
                      return FilterChip(
                        label: Text('#${tag.name}'),
                        selected: active,
                        selectedColor: Color(tag.color).withAlpha(110),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedTags.add(tag.id);
                          } else {
                            _selectedTags.remove(tag.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTagCtrl,
                        decoration: const InputDecoration(
                          hintText: 'add new tag...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () async {
                        final created = await context
                            .read<HealthTagProvider>()
                            .addTag(_newTagCtrl.text);
                        if (created != null) {
                          _newTagCtrl.clear();
                          setState(() {
                            if (!_selectedTags.contains(created.id)) {
                              _selectedTags.add(created.id);
                            }
                          });
                        }
                      },
                      child: const Text('add tag'),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isEditing
                      ? 'save changes'
                      : (_type == PlanItemType.task
                          ? 'add task'
                          : 'add event'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTaskFields(DaeriColorScheme c) {
    final now = DateTime.now();
    final todayKey = formatDateKey(now);
    final tomorrowKey = formatDateKey(now.add(const Duration(days: 1)));

    return [
      Text('schedule (optional)', style: AppTextStyles.labelLarge),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            ChoiceChip(
              label: const Text('no date'),
              selected: _taskDueDate == null,
              selectedColor: AppColors.dustyRose.withAlpha(120),
              onSelected: (_) => setState(() {
                _taskDueDate = null;
                _taskDueTime = null;
                _taskReminderMinutes = null;
              }),
            ),
            const SizedBox(width: 6),
            ChoiceChip(
              label: const Text('today'),
              selected: _taskDueDate == todayKey,
              selectedColor: AppColors.dustyRose.withAlpha(120),
              onSelected: (_) => setState(() => _taskDueDate = todayKey),
            ),
            const SizedBox(width: 6),
            ChoiceChip(
              label: const Text('tomorrow'),
              selected: _taskDueDate == tomorrowKey,
              selectedColor: AppColors.dustyRose.withAlpha(120),
              onSelected: (_) => setState(() => _taskDueDate = tomorrowKey),
            ),
            const SizedBox(width: 6),
            ActionChip(
              avatar: const Icon(CupertinoIcons.calendar, size: 14),
              label: Text(
                _taskDueDate != null &&
                        _taskDueDate != todayKey &&
                        _taskDueDate != tomorrowKey
                    ? DateFormat('MMM d')
                        .format(DateTime.parse(_taskDueDate!))
                        .toLowerCase()
                    : 'pick date',
              ),
              onPressed: _pickTaskDate,
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(
            label: const Text('important'),
            selected: _priority == 1,
            selectedColor: AppColors.study,
            onSelected: (v) => setState(() => _priority = v ? 1 : 0),
          ),
          if (_taskDueDate != null) ...[
            ActionChip(
              avatar: const Icon(CupertinoIcons.clock, size: 14),
              label: Text(_taskDueTime ?? 'add time'),
              onPressed: _pickTaskTime,
            ),
            if (_taskDueTime != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(CupertinoIcons.xmark, size: 14),
                onPressed: () => setState(() => _taskDueTime = null),
              ),
          ],
        ],
      ),
      if (_taskDueDate != null) ...[
        const SizedBox(height: 10),
        _buildReminderSelector(
          value: _taskReminderMinutes,
          onChanged: (v) => setState(() => _taskReminderMinutes = v),
        ),
      ],
      const SizedBox(height: 10),
      Text('repeat', style: AppTextStyles.labelLarge),
      const SizedBox(height: 6),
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
                selected: _taskRecurrence == opt.$1,
                selectedColor: AppColors.lavender.withAlpha(120),
                onSelected: (_) => setState(() => _taskRecurrence = opt.$1),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
      const SizedBox(height: 10),
      if (_subtasks.isNotEmpty) ...[
        ..._subtasks.asMap().entries.map((entry) {
          final idx = entry.key;
          final st = entry.value;
          return Row(
            children: [
              Icon(
                st.isDone
                    ? CupertinoIcons.check_mark_circled_solid
                    : CupertinoIcons.circle,
                size: 16,
                color: st.isDone ? AppColors.sageDark : c.textHint,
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
                onPressed: () => setState(() => _subtasks.removeAt(idx)),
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
              controller: _newSubtaskCtrl,
              decoration: const InputDecoration(
                hintText: 'add subtask step...',
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () {
              final txt = _newSubtaskCtrl.text.trim();
              if (txt.isEmpty) return;
              _newSubtaskCtrl.clear();
              setState(() {
                _subtasks.add(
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
    ];
  }

  List<Widget> _buildEventFields(DaeriColorScheme c) {
    final startLabel = DateFormat('EEE, MMM d')
        .format(DateTime.tryParse(_eventStartDate) ?? DateTime.now())
        .toLowerCase();
    final endLabel = _eventEndDate == null
        ? 'end date (optional)'
        : DateFormat('MMM d')
            .format(DateTime.tryParse(_eventEndDate!) ?? DateTime.now())
            .toLowerCase();

    return [
      TextField(
        controller: _locationCtrl,
        decoration: const InputDecoration(
          hintText: 'optional location...',
          prefixIcon: Icon(CupertinoIcons.location, size: 16),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickEventStartDate,
              icon: const Icon(CupertinoIcons.calendar, size: 15),
              label: Text(startLabel),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _pickEventEndDate,
              icon: const Icon(CupertinoIcons.calendar_badge_plus, size: 15),
              label: Text(endLabel, overflow: TextOverflow.ellipsis),
            ),
          ),
          if (_eventEndDate != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(CupertinoIcons.xmark, size: 15),
              onPressed: () => setState(() => _eventEndDate = null),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text('all-day event', style: AppTextStyles.labelLarge),
          ),
          Switch.adaptive(
            value: _eventAllDay,
            activeTrackColor: AppColors.roseDark,
            onChanged: (v) => setState(() {
              _eventAllDay = v;
              if (!v) {
                _eventStartTime ??= '09:00';
                _eventEndTime ??= '10:00';
              }
            }),
          ),
        ],
      ),
      if (!_eventAllDay) ...[
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickEventTime(isStart: true),
                icon: const Icon(CupertinoIcons.clock, size: 15),
                label: Text('start ${_eventStartTime ?? '09:00'}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickEventTime(isStart: false),
                icon: const Icon(CupertinoIcons.clock_fill, size: 15),
                label: Text('end ${_eventEndTime ?? '10:00'}'),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      _buildReminderSelector(
        value: _eventReminderMinutes,
        onChanged: (v) => setState(() => _eventReminderMinutes = v),
      ),
      const SizedBox(height: 12),
      Text('color', style: AppTextStyles.labelLarge),
      const SizedBox(height: 8),
      SizedBox(
        height: 34,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: AppColors.pastelSwatches.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, idx) {
            final swatch = AppColors.pastelSwatches[idx];
            final swatchVal = swatch.toARGB32();
            final selected = _eventColor == swatchVal;
            return GestureDetector(
              onTap: () => setState(() => _eventColor = swatchVal),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: swatch,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? c.textPrimary : c.divider,
                    width: selected ? 2.4 : 1.2,
                  ),
                ),
                child: selected
                    ? const Icon(
                        CupertinoIcons.checkmark_alt,
                        size: 14,
                        color: AppColors.textPrimary,
                      )
                    : null,
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      Text('repeat', style: AppTextStyles.labelLarge),
      const SizedBox(height: 6),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final opt in [
              (null, 'one-time'),
              ('daily', 'daily'),
              ('weekly', 'weekly'),
              ('monthly', 'monthly'),
              ('yearly', 'yearly'),
            ]) ...[
              ChoiceChip(
                label: Text(opt.$2),
                selected: _eventRecurrence == opt.$1,
                selectedColor: AppColors.lavender.withAlpha(120),
                onSelected: (_) => setState(() => _eventRecurrence = opt.$1),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _buildReminderSelector({
    required int? value,
    required ValueChanged<int?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              CupertinoIcons.bell,
              size: 14,
              color: AppColors.roseDark,
            ),
            const SizedBox(width: 5),
            Text('reminder', style: AppTextStyles.labelLarge),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: NotificationService.reminderOffsetOptions.map((opt) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(NotificationService.reminderOffsetLabel(opt)),
                  selected: value == opt,
                  selectedColor: AppColors.sky.withAlpha(140),
                  onSelected: (_) => onChanged(opt),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
