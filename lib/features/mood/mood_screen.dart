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

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  _MoodView _view = _MoodView.checkin;
  String? _selected;
  int _energy = 50, _anxiety = 50, _motivation = 50;
  final Set<String> _selectedActivities = {};
  final _noteCtrl = TextEditingController();
  late DateTime _gridMonth;
  late int _pixelYear;

  static const _emotions = [
    ('🫶', 'cozy', AppColors.moodCozy),
    ('🌸', 'soft', AppColors.moodSoft),
    ('😊', 'happy', AppColors.moodHappy),
    ('🌀', 'anxious', AppColors.moodAnxious),
    ('🔥', 'burnt out', AppColors.moodBurntOut),
    ('🎯', 'focused', AppColors.moodFocused),
    ('🌊', 'overwhelmed', AppColors.moodOverwhelm),
    ('🥺', 'sad', AppColors.moodSad),
  ];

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
    _noteCtrl.dispose();
    super.dispose();
  }

  static Color colorForEmotion(String emotion) {
    final lower = emotion.toLowerCase();
    for (final e in _emotions) {
      if (e.$2 == lower) return e.$3;
    }
    if (lower.contains('focus')) return AppColors.moodFocused;
    return AppColors.lavender;
  }

  static String emojiForEmotion(String emotion) {
    final lower = emotion.toLowerCase();
    for (final e in _emotions) {
      if (e.$2 == lower) return e.$1;
    }
    if (lower.contains('focus')) return '🎯';
    return '🌙';
  }

  Future<void> _save() async {
    if (_selected == null) return;
    await context.read<MoodProvider>().logMood(
          emotion: _selected!,
          energy: _energy,
          anxiety: _anxiety,
          motivation: _motivation,
          activities: _selectedActivities.toList(),
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
    if (!mounted) return;
    await trackBounty(context, BountyType.logMood);
    setState(() {
      _selected = null;
      _selectedActivities.clear();
      _noteCtrl.clear();
      _energy = 50;
      _anxiety = 50;
      _motivation = 50;
    });
    if (mounted) {
      DaeriToast.show(context, message: 'mood check-in saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();

    final content = SingleChildScrollView(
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
          subtitle: 'pick an emotion, activities & energy',
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 8,
          childAspectRatio: 0.75,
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

        // Activity tags
        const DaeriSectionHeader(title: 'what have you been doing?'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _activities.map((act) {
            final active = _selectedActivities.contains(act);
            return DaeriFilterChip(
              label: act,
              selected: active,
              onTap: () => setState(() {
                if (active) {
                  _selectedActivities.remove(act);
                } else {
                  _selectedActivities.add(act);
                }
              }),
            );
          }).toList(),
        ),
        const SizedBox(height: 18),

        // Sliders
        const DaeriSectionHeader(title: 'energy levels'),
        const SizedBox(height: 10),
        _MoodSlider(
          label: 'energy',
          value: _energy,
          onChanged: (v) => setState(() => _energy = v),
        ),
        const SizedBox(height: 8),
        _MoodSlider(
          label: 'anxiety',
          value: _anxiety,
          onChanged: (v) => setState(() => _anxiety = v),
        ),
        const SizedBox(height: 8),
        _MoodSlider(
          label: 'motivation',
          value: _motivation,
          onChanged: (v) => setState(() => _motivation = v),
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
                  return Container(
                    decoration: BoxDecoration(
                      color: log != null
                          ? colorForEmotion(log.emotion)
                          : AppColors.scaffoldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: log != null
                            ? colorForEmotion(log.emotion)
                            : AppColors.divider,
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
                                color: AppColors.textHint,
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
                                  color: AppColors.textHint,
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
                                          : AppColors.divider.withAlpha(110),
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
    final recent = mood.logs.take(14).toList().reversed.toList();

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
              Text('14-entry mood trend', style: AppTextStyles.titleMedium),
              const SizedBox(height: 4),
              Row(
                children: const [
                  _TrendLegend(color: AppColors.sageDark, label: 'energy'),
                  SizedBox(width: 12),
                  _TrendLegend(color: AppColors.roseDark, label: 'anxiety'),
                  SizedBox(width: 12),
                  _TrendLegend(
                    color: AppColors.lavenderDark,
                    label: 'motivation',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (recent.length < 2)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'log at least 2 moods to see your trend chart',
                      style: AppTextStyles.caption,
                    ),
                  ),
                )
              else
                SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _MoodTrendPainter(logs: recent),
                  ),
                ),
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
                'average energy & anxiety across your cycle phases',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              if (phaseGroups.isEmpty)
                Text(
                  'log both moods and cycle dates to unlock phase insights',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                ...CyclePhase.values
                    .where((p) => phaseGroups.containsKey(p))
                    .map((p) {
                      final items = phaseGroups[p]!;
                      final avgEnergy = (items.fold<int>(
                                0,
                                (s, l) => s + l.energy,
                              ) /
                              items.length)
                          .round();
                      final avgAnx = (items.fold<int>(
                                0,
                                (s, l) => s + l.anxiety,
                              ) /
                              items.length)
                          .round();
                      final counts = <String, int>{};
                      for (final l in items) {
                        final em = l.emotion.toLowerCase();
                        counts[em] = (counts[em] ?? 0) + 1;
                      }
                      final topEmotion = (counts.entries.toList()
                            ..sort((a, b) => b.value.compareTo(a.value)))
                          .first
                          .key;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.divider),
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
                                      'often $topEmotion · energy $avgEnergy · anxiety $avgAnx',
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

class _TrendLegend extends StatelessWidget {
  const _TrendLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 11)),
        ],
      );
}

class _MoodTrendPainter extends CustomPainter {
  const _MoodTrendPainter({required this.logs});
  final List<MoodLog> logs;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    void drawSeries(List<int> values, Color color) {
      final path = Path();
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final stepX = values.length > 1 ? size.width / (values.length - 1) : 0.0;
      for (int i = 0; i < values.length; i++) {
        final x = i * stepX;
        final y = size.height - (values[i].clamp(0, 100) / 100.0) * size.height;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }

    drawSeries(logs.map((l) => l.energy).toList(), AppColors.sageDark);
    drawSeries(logs.map((l) => l.anxiety).toList(), AppColors.roseDark);
    drawSeries(logs.map((l) => l.motivation).toList(), AppColors.lavenderDark);
  }

  @override
  bool shouldRepaint(_MoodTrendPainter old) => old.logs != logs;
}

class _MoodSlider extends StatelessWidget {
  const _MoodSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTextStyles.labelLarge),
            const Spacer(),
            Text('$value', style: AppTextStyles.caption),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 6,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            activeTrackColor: AppColors.lavenderDark,
            inactiveTrackColor: AppColors.lavender.withAlpha(80),
            thumbColor: AppColors.lavenderDark,
            overlayColor: AppColors.lavender.withAlpha(60),
          ),
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: 100,
            onChanged: (v) => onChanged(v.round()),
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
                const SizedBox(height: 2),
                Text(
                  'energy ${log.energy} · anxiety ${log.anxiety} · focus ${log.motivation}',
                  style: AppTextStyles.caption,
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
                            color: AppColors.lavender.withAlpha(70),
                            textColor: AppColors.lavenderDark,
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
                      color: AppColors.textSecondary,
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
              icon: const Icon(
                CupertinoIcons.trash,
                size: 15,
                color: AppColors.textHint,
              ),
            ),
        ],
      ),
    );
  }
}
