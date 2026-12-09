import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

enum _MoodView { checkin, pixels, insights }

class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key, this.embedded = false});
  final bool embedded;

  static const emotions = [
    ('🫶', 'cozy', AppColors.moodCozy),
    ('🌸', 'soft', AppColors.moodSoft),
    ('😊', 'happy', AppColors.moodHappy),
    ('🌀', 'anxious', AppColors.moodAnxious),
    ('🔥', 'burnt out', AppColors.moodBurntOut),
    ('🎯', 'focused', AppColors.moodFocused),
    ('🌊', 'overwhelmed', AppColors.moodOverwhelm),
    ('🥺', 'sad', AppColors.moodSad),
  ];

  static Color colorForEmotion(String emotion) {
    final lower = emotion.toLowerCase();
    for (final e in emotions) {
      if (e.$2 == lower) return e.$3;
    }
    if (lower.contains('focus')) return AppColors.moodFocused;
    return AppColors.lavender;
  }

  static String emojiForEmotion(String emotion) {
    final lower = emotion.toLowerCase();
    for (final e in emotions) {
      if (e.$2 == lower) return e.$1;
    }
    if (lower.contains('focus')) return '🎯';
    return '🌙';
  }

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  _MoodView _view = _MoodView.checkin;
  String? _selected;
  final Set<String> _selectedActivities = {};
  final _customActivityCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  late DateTime _gridMonth;
  late int _pixelYear;

  static const _emotions = MoodScreen.emotions;

  static const _activities = [
    'work',
    'study',
    'rest',
    'friends',
    'exercise',
    'music',
    'coffee',
    'walk',
    'sleep',
    'reading',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _gridMonth = DateTime(now.year, now.month);
    _pixelYear = now.year;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MoodProvider>().loadLogs();
    });
  }

  @override
  void dispose() {
    _customActivityCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  static Color colorForEmotion(String emotion) =>
      MoodScreen.colorForEmotion(emotion);

  static String emojiForEmotion(String emotion) =>
      MoodScreen.emojiForEmotion(emotion);

  Future<void> _addCustomActivity(MoodProvider mood) async {
    final val = _customActivityCtrl.text.trim().toLowerCase();
    if (val.isEmpty) return;
    if (!_activities.contains(val)) {
      await mood.addCustomActivity(val);
    }
    if (!mounted) return;
    setState(() {
      _selectedActivities.add(val);
      _customActivityCtrl.clear();
    });
  }

  Future<void> _save() async {
    if (_selected == null) return;
    await context.read<MoodProvider>().logMood(
          emotion: _selected!,
          activities: _selectedActivities.toList(),
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
    if (!mounted) return;
    await trackBounty(context, BountyType.logMood);
    setState(() {
      _selected = null;
      _selectedActivities.clear();
      _noteCtrl.clear();
    });
    if (mounted) {
      DaeriToast.show(context, message: 'mood check-in saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();

    final content = SingleChildScrollView(
      key: const PageStorageKey('mood_scroll'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DaeriSegmentBar<_MoodView>(
            options: const [
              DaeriSegmentOption(value: _MoodView.checkin, label: 'check-in'),
              DaeriSegmentOption(value: _MoodView.pixels, label: 'pixels'),
              DaeriSegmentOption(value: _MoodView.insights, label: 'insights'),
            ],
            selected: _view,
            onChanged: (v) => setState(() => _view = v),
          ),
          const SizedBox(height: 14),
          if (_view == _MoodView.checkin)
            _buildCheckInView(mood)
          else if (_view == _MoodView.pixels)
            _buildPixelsView(mood)
          else
            _buildInsightsView(mood),
        ],
      ),
    );

    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('mood')),
      body: content,
    );
  }

  Widget _buildCheckInView(MoodProvider mood) {
    final todayLogs = mood.todayLogs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (todayLogs.isNotEmpty) ...[
          DaeriSectionHeader(
            title: 'today\'s check-ins (${todayLogs.length})',
            subtitle: 'you can log multiple times a day',
          ),
          const SizedBox(height: 10),
          ...todayLogs.map(
            (log) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _MoodHistoryTile(
                log: log,
                showTime: true,
                onDelete: () => mood.deleteLog(log.id),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        const DaeriSectionHeader(
          title: 'how are you feeling right now?',
          subtitle: 'pick a mood, what you\'ve been doing & optional note',
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 8,
          childAspectRatio: context.adaptiveAspectRatio(0.75),
          children: _emotions
              .map(
                (e) => MoodBubble(
                  emoji: e.$1,
                  label: e.$2,
                  color: e.$3,
                  isSelected: _selected == e.$2,
                  onTap: () => setState(() => _selected = e.$2),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 18),

        // Activity tags (preset + custom pills like profile interests)
        DaeriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('what have you been doing?', style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Text(
                'tap pills to select or add your own.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: {
                  ..._activities,
                  ...mood.customActivities,
                  ..._selectedActivities,
                }.map((act) {
                  final active = _selectedActivities.contains(act);
                  final isCustom = !_activities.contains(act);
                  return GestureDetector(
                    onLongPress: isCustom
                        ? () async {
                            await mood.removeCustomActivity(act);
                            if (mounted) {
                              setState(() => _selectedActivities.remove(act));
                            }
                          }
                        : null,
                    child: DaeriFilterChip(
                      label: act,
                      selected: active,
                      activeColor: AppColors.lavender.withAlpha(170),
                      activeTextColor: context.daeriColors.textPrimary,
                      unselectedColor: context.daeriColors.surfaceAlt,
                      showCheckmark: true,
                      onTap: () => setState(() {
                        if (active) {
                          _selectedActivities.remove(act);
                        } else {
                          _selectedActivities.add(act);
                        }
                      }),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customActivityCtrl,
                      onSubmitted: (_) => _addCustomActivity(mood),
                      decoration: const InputDecoration(
                        hintText: 'add custom activity...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _addCustomActivity(mood),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('add'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        const DaeriSectionHeader(title: 'any note? (optional)'),
        const SizedBox(height: 8),
        TextField(
          controller: _noteCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'what\'s behind this feeling?',
          ),
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _selected == null ? null : _save,
            child: const Text('log mood'),
          ),
        ),

        const SizedBox(height: 24),
        const DaeriSectionHeader(
          title: 'recent moods',
          subtitle: 'your mood history',
        ),
        const SizedBox(height: 10),
        if (mood.logs.isEmpty)
          const DaeriEmptyState(
            emoji: '🌙',
            title: 'no mood logs yet',
            subtitle: 'check in daily to see your patterns',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: mood.logs.take(10).length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _MoodHistoryTile(
              log: mood.logs[i],
              onDelete: () => mood.deleteLog(mood.logs[i].id),
            ),
          ),
      ],
    );
  }

  Widget _buildPixelsView(MoodProvider mood) {
    final byDate = mood.latestLogByDateKey;
    final firstDay = DateTime(_gridMonth.year, _gridMonth.month, 1);
    final daysInMonth =
        DateTime(_gridMonth.year, _gridMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday - 1;
    final totalCells = leadingEmpty + daysInMonth;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Monthly Mood Grid
        DaeriCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => setState(() {
                      _gridMonth =
                          DateTime(_gridMonth.year, _gridMonth.month - 1);
                    }),
                    icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_gridMonth).toLowerCase(),
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _gridMonth =
                          DateTime(_gridMonth.year, _gridMonth.month + 1);
                    }),
                    icon: const Icon(CupertinoIcons.chevron_right, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: ['m', 't', 'w', 't', 'f', 's', 's']
                    .map(
                      (d) => Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (_, i) {
                  if (i < leadingEmpty) return const SizedBox.shrink();
                  final day = i - leadingEmpty + 1;
                  final key =
                      '${_gridMonth.year}-${_gridMonth.month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
                  final log = byDate[key];
                  final c = context.daeriColors;
                  return Container(
                    decoration: BoxDecoration(
                      color: log != null
                          ? colorForEmotion(log.emotion)
                          : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: log != null
                            ? colorForEmotion(log.emotion)
                            : c.divider,
                      ),
                    ),
                    child: Center(
                      child: log != null
                          ? Text(
                              emojiForEmotion(log.emotion),
                              style: const TextStyle(fontSize: 15),
                            )
                          : Text(
                              '$day',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                                color: c.textHint,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Year in Pixels
        DaeriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('year in pixels', style: AppTextStyles.titleMedium),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _pixelYear -= 1),
                    icon: const Icon(CupertinoIcons.chevron_left, size: 16),
                  ),
                  Text(
                    '$_pixelYear',
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _pixelYear >= DateTime.now().year
                        ? null
                        : () => setState(() => _pixelYear += 1),
                    icon: const Icon(CupertinoIcons.chevron_right, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 24),
                        for (int m = 1; m <= 12; m++)
                          SizedBox(
                            width: 22,
                            child: Text(
                              DateFormat('MMM')
                                  .format(DateTime(_pixelYear, m))
                                  .substring(0, 1)
                                  .toLowerCase(),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    for (int d = 1; d <= 31; d++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                d % 5 == 0 || d == 1 ? '$d' : '',
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 9,
                                  color: context.daeriColors.textHint,
                                ),
                              ),
                            ),
                            for (int m = 1; m <= 12; m++)
                              Builder(
                                builder: (_) {
                                  final maxD =
                                      DateTime(_pixelYear, m + 1, 0).day;
                                  if (d > maxD) {
                                    return const SizedBox(width: 22, height: 14);
                                  }
                                  final key =
                                      '$_pixelYear-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
                                  final log = byDate[key];
                                  return Container(
                                    width: 18,
                                    height: 12,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: log != null
                                          ? colorForEmotion(log.emotion)
                                          : context.daeriColors.divider.withAlpha(110),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 6,
                children: _emotions
                    .map(
                      (e) => Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: e.$3,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            e.$2,
                            style: AppTextStyles.caption.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsView(MoodProvider mood) {
    final cycle = context.watch<CycleProvider>();
    final c = context.daeriColors;
    final recent = mood.logs.take(30).toList();

    // Emotion frequency breakdown across recent check-ins
    final emotionCounts = <String, int>{};
    for (final log in recent) {
      final em = log.emotion.toLowerCase();
      emotionCounts[em] = (emotionCounts[em] ?? 0) + 1;
    }
    final sortedEmotions = emotionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Activity -> dominant mood patterns
    final actEmotions = <String, Map<String, int>>{};
    final actTotals = <String, int>{};
    for (final log in mood.logs) {
      final em = log.emotion.toLowerCase();
      for (final act in log.activities) {
        final key = act.toLowerCase();
        actTotals[key] = (actTotals[key] ?? 0) + 1;
        final map = actEmotions.putIfAbsent(key, () => {});
        map[em] = (map[em] ?? 0) + 1;
      }
    }
    final topActivities = actTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Group mood logs by cycle phase
    final phaseGroups = <CyclePhase, List<MoodLog>>{};
    for (final log in mood.logs) {
      final p = cycle.phaseForDate(log.date);
      if (p != CyclePhase.unknown) {
        phaseGroups.putIfAbsent(p, () => []).add(log);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DaeriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'mood breakdown',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                recent.isEmpty
                    ? 'frequency of your recent check-ins'
                    : 'across your last ${recent.length} check-in${recent.length == 1 ? '' : 's'}',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 14),
              if (sortedEmotions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'log a mood to see your breakdown',
                      style: AppTextStyles.caption,
                    ),
                  ),
                )
              else
                ...sortedEmotions.map((entry) {
                  final ratio = recent.isEmpty ? 0.0 : entry.value / recent.length;
                  final pct = (ratio * 100).round();
                  final emColor = colorForEmotion(entry.key);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              emojiForEmotion(entry.key),
                              style: const TextStyle(fontSize: 15),
                            ),
                            const SizedBox(width: 6),
                            Text(entry.key, style: AppTextStyles.labelLarge),
                            const Spacer(),
                            Text(
                              '${entry.value}x · $pct%',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: c.surfaceAlt,
                            valueColor: AlwaysStoppedAnimation(emColor),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DaeriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('activity & mood patterns', style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Text(
                'most common mood for things you\'ve been doing',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              if (topActivities.isEmpty)
                Text(
                  'pick activities during check-in to see patterns here',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: c.textSecondary,
                  ),
                )
              else
                ...topActivities.take(5).map((entry) {
                  final counts = actEmotions[entry.key]!;
                  final topEm = (counts.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value)))
                      .first
                      .key;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: c.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.divider),
                      ),
                      child: Row(
                        children: [
                          Text(
                            emojiForEmotion(topEm),
                            style: const TextStyle(fontSize: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: AppTextStyles.labelLarge,
                            ),
                          ),
                          Text(
                            'often $topEm (${entry.value}x)',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DaeriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('cycle phase correlation', style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Text(
                'most frequent mood & activity across your cycle phases',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              if (phaseGroups.isEmpty)
                Text(
                  'log both moods and cycle dates to unlock phase insights',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: c.textSecondary,
                  ),
                )
              else
                ...CyclePhase.values
                    .where((p) => phaseGroups.containsKey(p))
                    .map((p) {
                      final items = phaseGroups[p]!;
                      final counts = <String, int>{};
                      final phaseActs = <String, int>{};
                      for (final l in items) {
                        final em = l.emotion.toLowerCase();
                        counts[em] = (counts[em] ?? 0) + 1;
                        for (final a in l.activities) {
                          final key = a.toLowerCase();
                          phaseActs[key] = (phaseActs[key] ?? 0) + 1;
                        }
                      }
                      final topEmotion = (counts.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                          .first
                          .key;
                      final topActList = phaseActs.entries.toList()
                        ..sort((a, b) => b.value.compareTo(a.value));
                      final actHint = topActList.isEmpty
                          ? ''
                          : ' · top: ${topActList.take(2).map((e) => e.key).join(', ')}';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.divider),
                          ),
                          child: Row(
                            children: [
                              Text(
                                emojiForEmotion(topEmotion),
                                style: const TextStyle(fontSize: 22),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${p.name} (${items.length} logs)',
                                      style: AppTextStyles.labelLarge,
                                    ),
                                    Text(
                                      'often $topEmotion$actHint',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
            ],
          ),
        ),
      ],
    );
  }
}

class _MoodHistoryTile extends StatelessWidget {
  const _MoodHistoryTile({
    required this.log,
    this.showTime = false,
    this.onDelete,
  });
  final MoodLog log;
  final bool showTime;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final dateText = showTime
        ? DateFormat('HH:mm').format(log.createdAt)
        : '${log.date.day}/${log.date.month}/${log.date.year}';

    return DaeriCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _MoodScreenState.emojiForEmotion(log.emotion),
            style: const TextStyle(fontSize: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      log.emotion.toLowerCase(),
                      style: AppTextStyles.labelLarge,
                    ),
                    const SizedBox(width: 6),
                    Text(dateText, style: AppTextStyles.caption),
                  ],
                ),
                if (log.activities.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: log.activities
                        .map(
                          (a) => DaeriChip(
                            label: a,
                            color: AppColors.lavender.withAlpha(
                              context.isDark ? 60 : 70,
                            ),
                            textColor: context.daeriColors.lavenderText,
                          ),
                        )
                        .toList(),
                  ),
                ],
                if (log.note != null && log.note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.note!.toLowerCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              onPressed: onDelete,
              icon: Icon(
                CupertinoIcons.trash,
                size: 15,
                color: context.daeriColors.textHint,
              ),
            ),
        ],
      ),
    );
  }
}
