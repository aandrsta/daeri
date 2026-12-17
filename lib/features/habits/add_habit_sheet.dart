part of 'habits_screen.dart';

class _AddHabitSheet extends StatefulWidget {
  const _AddHabitSheet({this.existing});
  final HabitModel? existing;

  @override
  State<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends State<_AddHabitSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _unitCtrl;
  final _newTagCtrl = TextEditingController();
  late String _icon;
  late int _colorIdx;
  late List<String> _selectedTags;
  late int _targetCount;
  late Set<int> _scheduledDays;
  String? _reminderTime;

  bool get _isEditing => widget.existing != null;

  static const _colors = AppColors.pastelSwatches;
  static const _dayLabels = ['m', 't', 'w', 't', 'f', 's', 's'];
  static const _dayShortNames = [
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];
  static const _reminderPresets = ['07:00', '09:00', '13:00', '20:00'];

  String get _scheduleSummary {
    if (_scheduledDays.length >= 7) return 'daily';
    final sorted = _scheduledDays.toList()..sort();
    return sorted.map((d) => _dayShortNames[(d - 1).clamp(0, 6)]).join(', ');
  }

  Future<void> _pickReminderTime() async {
    final mins = parseHmToMinutes(_reminderTime);
    final initial = mins != null
        ? TimeOfDay(hour: mins ~/ 60, minute: mins % 60)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => _reminderTime = formatted);
  }

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _unitCtrl = TextEditingController(text: e?.unit ?? '');
    _icon = e?.icon ?? '✨';
    _selectedTags = List<String>.from(e?.tags ?? const []);
    _targetCount = e?.targetCount ?? 1;
    _scheduledDays = Set<int>.from(
      e?.scheduledDays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _reminderTime = e?.reminderTime;
    final foundColor = e != null
        ? _colors.indexWhere((c) => c.toARGB32() == e.color)
        : 0;
    _colorIdx = foundColor >= 0 ? foundColor : 0;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _unitCtrl.dispose();
    _newTagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _isEditing ? 'edit habit' : 'new habit',
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                GestureDetector(
                  onTap: () => EmojiPickerSheet.show(
                    context,
                    onEmojiSelected: (e) {
                      setState(() => _icon = e);
                      Navigator.of(context).pop();
                    },
                  ),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.dustyRose.withAlpha(60),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.dustyRose),
                    ),
                    child: Center(
                      child: Text(_icon, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(hintText: 'habit name'),
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('color', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: List.generate(
                _colors.length,
                (i) => GestureDetector(
                  onTap: () => setState(() => _colorIdx = i),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _colors[i],
                      shape: BoxShape.circle,
                      border: _colorIdx == i
                          ? Border.all(color: c.textPrimary, width: 2.5)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Target Counter & Unit
            Text('daily target', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  onPressed: _targetCount > 1
                      ? () => setState(() => _targetCount -= 1)
                      : null,
                  icon: const Icon(CupertinoIcons.minus_circle),
                ),
                Text(
                  '$_targetCount',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _targetCount += 1),
                  icon: const Icon(CupertinoIcons.plus_circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      hintText: 'unit (e.g. glasses, mins)',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Scheduled Days
            Text('schedule', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (idx) {
                final dayNum = idx + 1;
                final active = _scheduledDays.contains(dayNum);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (active && _scheduledDays.length > 1) {
                        _scheduledDays.remove(dayNum);
                      } else {
                        _scheduledDays.add(dayNum);
                      }
                    });
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: active ? AppColors.roseDark : c.surfaceAlt,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: active ? AppColors.roseDark : c.divider,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _dayLabels[idx],
                        style: AppTextStyles.labelSmall.copyWith(
                          color: active ? Colors.white : c.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            // Reminder
            Row(
              children: [
                const Icon(
                  CupertinoIcons.bell,
                  size: 14,
                  color: AppColors.roseDark,
                ),
                const SizedBox(width: 5),
                Text('reminder', style: AppTextStyles.labelLarge),
                const Spacer(),
                if (_reminderTime != null)
                  Text(
                    '$_reminderTime · $_scheduleSummary',
                    style: AppTextStyles.caption.copyWith(
                      color: c.skyText,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  Text(
                    'off',
                    style: AppTextStyles.caption.copyWith(color: c.textHint),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: const Text('off'),
                      selected: _reminderTime == null,
                      selectedColor: AppColors.sky.withAlpha(140),
                      onSelected: (_) => setState(() => _reminderTime = null),
                    ),
                  ),
                  ..._reminderPresets.map(
                    (preset) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(preset),
                        selected: _reminderTime == preset,
                        selectedColor: AppColors.sky.withAlpha(140),
                        onSelected: (_) =>
                            setState(() => _reminderTime = preset),
                      ),
                    ),
                  ),
                  ChoiceChip(
                    avatar: const Icon(CupertinoIcons.clock, size: 14),
                    label: Text(
                      _reminderTime != null &&
                              !_reminderPresets.contains(_reminderTime)
                          ? _reminderTime!
                          : 'custom',
                    ),
                    selected:
                        _reminderTime != null &&
                        !_reminderPresets.contains(_reminderTime),
                    selectedColor: AppColors.sky.withAlpha(140),
                    onSelected: (_) => _pickReminderTime(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final healthTags = context.watch<HealthTagProvider>();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (healthTags.tags.isNotEmpty) ...[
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
                    ],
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
                            if (created != null && mounted) {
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
                );
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                ),
                child: Text(_isEditing ? 'save changes' : 'add habit'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final provider = context.read<HabitProvider>();
    final days = _scheduledDays.toList()..sort();
    final unit = _unitCtrl.text.trim();
    if (_isEditing) {
      await provider.updateHabit(
        widget.existing!.copyWith(
          name: name,
          icon: _icon,
          color: _colors[_colorIdx].toARGB32(),
          tags: _selectedTags,
          targetCount: _targetCount,
          unit: unit.isEmpty ? null : unit,
          clearUnit: unit.isEmpty,
          scheduledDays: days,
          reminderTime: _reminderTime,
          clearReminderTime: _reminderTime == null,
        ),
      );
    } else {
      await provider.addHabit(
        name: name,
        icon: _icon,
        color: _colors[_colorIdx].toARGB32(),
        tags: _selectedTags,
        targetCount: _targetCount,
        unit: unit.isEmpty ? null : unit,
        scheduledDays: days,
        reminderTime: _reminderTime,
      );
    }
    if (mounted) Navigator.pop(context);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Habit Mini Calendar Sheet (monthly view with month navigation & legend)
// ─────────────────────────────────────────────────────────────────────────────
