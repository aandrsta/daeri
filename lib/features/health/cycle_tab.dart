import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/backup_service.dart';
import '../../core/widgets/widgets.dart';

class CycleTab extends StatefulWidget {
  const CycleTab({super.key});

  @override
  State<CycleTab> createState() => _CycleTabState();
}

class _CycleTabState extends State<CycleTab> {
  static const _flowOptions = ['light', 'medium', 'heavy', 'spotting'];
  static const _symptomOptions = [
    'cramps',
    'tired',
    'mood swing',
    'headache',
    'bloating',
    'craving',
    'tender',
    'acne',
  ];

  late DateTime _focusedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
  }

  Future<void> _openLogSheet() async {
    final now = DateTime.now();
    DateTime startDate = DateTime(now.year, now.month, now.day);
    DateTime? endDate;
    String flow = 'medium';
    final selectedSymptoms = <String>{};
    final notesCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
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
                    'log cycle',
                    style: AppTextStyles.titleMedium.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDaeriDatePicker(
                              ctx,
                              initialDate: startDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(
                                const Duration(days: 7),
                              ),
                            );
                            if (p != null) {
                              setSheetState(() => startDate = p);
                            }
                          },
                          icon: const Icon(CupertinoIcons.calendar, size: 15),
                          label: Text(
                            'start: ${DateFormat('MMM d').format(startDate).toLowerCase()}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final p = await showDaeriDatePicker(
                              ctx,
                              initialDate:
                                  endDate ??
                                  startDate.add(const Duration(days: 4)),
                              firstDate: startDate,
                              lastDate: startDate.add(const Duration(days: 14)),
                            );
                            if (p != null) {
                              setSheetState(() => endDate = p);
                            }
                          },
                          icon: const Icon(CupertinoIcons.calendar, size: 15),
                          label: Text(
                            endDate == null
                                ? 'end (optional)'
                                : 'end: ${DateFormat('MMM d').format(endDate!).toLowerCase()}',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('flow intensity', style: AppTextStyles.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: _flowOptions
                        .map(
                          (f) => ChoiceChip(
                            label: Text(f),
                            selected: flow == f,
                            selectedColor: AppColors.dustyRose,
                            onSelected: (_) => setSheetState(() => flow = f),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 14),
                  Text('symptoms', style: AppTextStyles.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _symptomOptions
                        .map(
                          (s) => FilterChip(
                            label: Text(s),
                            selected: selectedSymptoms.contains(s),
                            selectedColor: AppColors.lavender.withAlpha(140),
                            onSelected: (v) => setSheetState(() {
                              if (v) {
                                selectedSymptoms.add(s);
                              } else {
                                selectedSymptoms.remove(s);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'any notes for today...',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () async {
                      await context.read<CycleProvider>().addLog(
                        startDate: DateFormat('yyyy-MM-dd').format(startDate),
                        endDate: endDate != null
                            ? DateFormat('yyyy-MM-dd').format(endDate!)
                            : null,
                        flow: flow,
                        symptoms: selectedSymptoms.toList(),
                        notes: notesCtrl.text.trim(),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        DaeriToast.show(context, message: 'cycle logged');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('save log'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openQuickSymptomSheet() async {
    final now = DateTime.now();
    DateTime targetDate = DateTime(now.year, now.month, now.day);
    final selectedSymptoms = <String>{};
    final notesCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardTheme.color ?? AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'daily symptom quick-log',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final p = await showDaeriDatePicker(
                            ctx,
                            initialDate: targetDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (p != null) setSheetState(() => targetDate = p);
                        },
                        icon: const Icon(CupertinoIcons.calendar, size: 14),
                        label: Text(
                          DateFormat('MMM d').format(targetDate).toLowerCase(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _symptomOptions
                        .map(
                          (s) => FilterChip(
                            label: Text(s),
                            selected: selectedSymptoms.contains(s),
                            selectedColor: AppColors.lavender.withAlpha(140),
                            onSelected: (v) => setSheetState(() {
                              if (v) {
                                selectedSymptoms.add(s);
                              } else {
                                selectedSymptoms.remove(s);
                              }
                            }),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'optional symptom note...',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed:
                        selectedSymptoms.isEmpty &&
                            notesCtrl.text.trim().isEmpty
                        ? null
                        : () async {
                            await context
                                .read<CycleProvider>()
                                .logDailySymptoms(
                                  date: DateFormat('yyyy-MM-dd')
                                      .format(targetDate),
                                  symptoms: selectedSymptoms.toList(),
                                  notes: notesCtrl.text.trim(),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              DaeriToast.show(
                                context,
                                message: 'daily symptoms saved',
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('save symptoms'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Color _phaseColor(CyclePhase phase) => switch (phase) {
    CyclePhase.menstruation => AppColors.error.withAlpha(190),
    CyclePhase.follicular => AppColors.sky,
    CyclePhase.ovulation => AppColors.study,
    CyclePhase.luteal => AppColors.dustyRose,
    CyclePhase.unknown => Colors.transparent,
  };

  String _phaseTitle(CyclePhase phase) => switch (phase) {
    CyclePhase.menstruation => 'menstruation phase',
    CyclePhase.follicular => 'follicular phase',
    CyclePhase.ovulation => 'ovulation window',
    CyclePhase.luteal => 'luteal / pms phase',
    CyclePhase.unknown => 'no cycle logged yet',
  };

  @override
  Widget build(BuildContext context) {
    final cycle = context.watch<CycleProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final todayPhase = cycle.phaseForDate(today);
    final cycleDay = cycle.currentCycleDay;
    final nextPeriod = cycle.predictedNextPeriod;

    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;
    final leadingEmpty = firstDay.weekday - 1;
    final totalCells = leadingEmpty + daysInMonth;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: cycle.isLoading
          ? const Center(child: CupertinoActivityIndicator())
          : ListView(
              key: const PageStorageKey('cycle_list'),
              padding: EdgeInsets.fromLTRB(
                16, 4, 16, DaeriFloatingAddButton.scrollClearance(context),
              ),
              children: [
                // Phase Hero Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.health.withAlpha(110),
                        AppColors.lavender.withAlpha(90),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.dustyRose),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _phaseTitle(todayPhase),
                              style: AppTextStyles.titleMedium.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (cycle.logs.isNotEmpty)
                            IconButton(
                              tooltip: 'export cycle summary',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => BackupService.shareCycleSummary(
                                logs: cycle.logs,
                                avgCycleLength: cycle.averageCycleLength
                                    .toDouble(),
                                nextPredicted: cycle.predictedNextPeriod,
                              ),
                              icon: const Icon(
                                CupertinoIcons.share,
                                size: 18,
                                color: AppColors.roseDark,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cycleDay != null
                            ? 'cycle day $cycleDay · next period est. ${DateFormat('MMM d').format(nextPeriod!).toLowerCase()}${cycle.cycleVariabilityDays != null && cycle.cycleVariabilityDays! > 0 ? ' (±${cycle.cycleVariabilityDays}d)' : ''}'
                            : 'tap + below to log your period start date.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: context.daeriColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Stats row
                Row(
                  children: [
                    _CycleStat(
                      label: 'avg cycle',
                      value: '${cycle.averageCycleLength} d',
                    ),
                    const SizedBox(width: 10),
                    _CycleStat(
                      label: 'avg period',
                      value: '${cycle.averagePeriodDuration} d',
                    ),
                    const SizedBox(width: 10),
                    _CycleStat(label: 'logs', value: '${cycle.logs.length}'),
                  ],
                ),
                const SizedBox(height: 12),

                // Daily Symptom Quick-Log CTA
                DaeriCard(
                  onTap: _openQuickSymptomSheet,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.lavender.withAlpha(100),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.heart_circle,
                          size: 18,
                          color: AppColors.lavenderDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'daily symptom quick-log',
                              style: AppTextStyles.labelLarge,
                            ),
                            Text(
                              'track cramps, mood, or pms anytime outside period',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        CupertinoIcons.plus_circle_fill,
                        size: 20,
                        color: AppColors.lavenderDark,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Phase Tips Card
                Builder(
                  builder: (_) {
                    final tip = CycleProvider.tipForPhase(todayPhase);
                    final c = context.daeriColors;
                    return DaeriCard(
                      color: c.surfaceAlt,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'phase tips · ${tip.title}',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: c.roseText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            tip.body,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: tip.selfCare
                                .map(
                                  (s) => DaeriChip(
                                    label: s,
                                    color: AppColors.dustyRose.withAlpha(
                                      c.isDark ? 60 : 80,
                                    ),
                                    textColor: c.roseText,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),

                // Monthly Calendar Card
                DaeriCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              _focusedMonth = DateTime(
                                _focusedMonth.year,
                                _focusedMonth.month - 1,
                              );
                            }),
                            icon: const Icon(
                              CupertinoIcons.chevron_left,
                              size: 18,
                            ),
                          ),
                          Text(
                            DateFormat('MMMM yyyy')
                                .format(_focusedMonth)
                                .toLowerCase(),
                            style: AppTextStyles.titleMedium.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              _focusedMonth = DateTime(
                                _focusedMonth.year,
                                _focusedMonth.month + 1,
                              );
                            }),
                            icon: const Icon(
                              CupertinoIcons.chevron_right,
                              size: 18,
                            ),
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
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                            ),
                        itemBuilder: (_, i) {
                          if (i < leadingEmpty) return const SizedBox.shrink();
                          final dayNum = i - leadingEmpty + 1;
                          final d = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month,
                            dayNum,
                          );
                          final phase = cycle.phaseForDate(d);
                          final isFertile = cycle.isFertileDate(d);
                          final bg = _phaseColor(phase);
                          final isToday = d == today;
                          final c = context.daeriColors;
                          return Container(
                            decoration: BoxDecoration(
                              color: bg == Colors.transparent
                                  ? c.surfaceAlt
                                  : bg,
                              shape: BoxShape.circle,
                              border: isToday
                                  ? Border.all(color: c.textPrimary, width: 2)
                                  : isFertile
                                  ? Border.all(
                                      color: AppColors.sageDark,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                '$dayNum',
                                style: AppTextStyles.caption.copyWith(
                                  color: phase == CyclePhase.menstruation
                                      ? Colors.white
                                      : (bg == Colors.transparent
                                            ? c.textPrimary
                                            : AppColors.textPrimary),
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _PhaseLegend(
                            color: _phaseColor(CyclePhase.menstruation),
                            label: 'period',
                          ),
                          _PhaseLegend(
                            color: _phaseColor(CyclePhase.ovulation),
                            label: 'ovulation',
                          ),
                          _PhaseLegend(
                            color: _phaseColor(CyclePhase.luteal),
                            label: 'pms',
                          ),
                          _PhaseLegend(
                            color: _phaseColor(CyclePhase.follicular),
                            label: 'follicular',
                          ),
                          const _PhaseLegend(
                            color: AppColors.sageDark,
                            label: 'fertile',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Cycle Length History Comparison
                if (cycle.cycleHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  DaeriCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'cycle length history',
                              style: AppTextStyles.titleMedium,
                            ),
                            const Spacer(),
                            Text(
                              'avg ${cycle.averageCycleLength}d',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.roseDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...cycle.cycleHistory.take(6).map((rec) {
                          final len =
                              rec.cycleLengthDays ?? cycle.averageCycleLength;
                          final ratio = (len / 45.0).clamp(0.2, 1.0);
                          final dt = DateTime.tryParse(rec.startDate);
                          final label = dt != null
                              ? DateFormat('MMM d').format(dt).toLowerCase()
                              : rec.startDate;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      label,
                                      style: AppTextStyles.caption.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      rec.cycleLengthDays != null
                                          ? '${rec.cycleLengthDays}d cycle · ${rec.periodDurationDays}d period'
                                          : 'current · ${rec.periodDurationDays}d period',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 8,
                                    backgroundColor: AppColors.dustyRose
                                        .withAlpha(55),
                                    valueColor: AlwaysStoppedAnimation(
                                      rec.cycleLengthDays != null
                                          ? AppColors.roseDark
                                          : AppColors.lavenderDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],

                if (cycle.logs.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text('recent logs', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 8),
                  ...cycle.logs.map((log) {
                    final s = DateTime.tryParse(log.startDate);
                    final e = log.endDate != null
                        ? DateTime.tryParse(log.endDate!)
                        : null;
                    final rangeText = s == null
                        ? log.startDate
                        : e != null
                        ? '${DateFormat('MMM d').format(s).toLowerCase()} – ${DateFormat('MMM d').format(e).toLowerCase()}'
                        : DateFormat('MMM d, yyyy').format(s).toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DaeriCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$rangeText · ${log.flow ?? 'logged'}',
                                    style: AppTextStyles.labelLarge,
                                  ),
                                  if (log.symptoms.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      log.symptoms.join('  '),
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                  if (log.notes != null &&
                                      log.notes!.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      log.notes!.toLowerCase(),
                                      style: AppTextStyles.caption.copyWith(
                                        color:
                                            context.daeriColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                                color: context.daeriColors.textHint,
                              ),
                              onPressed: () async {
                                final ok = await showDaeriConfirmDialog(
                                  context,
                                  title: 'delete cycle log?',
                                  message:
                                      'this log will be permanently removed.',
                                );
                                if (ok && context.mounted) {
                                  await cycle.deleteLog(log.id);
                                  if (context.mounted) {
                                    DaeriToast.show(
                                      context,
                                      message: 'cycle log deleted',
                                      type: DaeriToastType.info,
                                    );
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: DaeriFloatingAddButton(
          tooltip: 'log cycle',
          onPressed: _openLogSheet,
        ),
      ),
    );
  }
}

class _CycleStat extends StatelessWidget {
  const _CycleStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.divider),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      ),
    );
  }
}

class _PhaseLegend extends StatelessWidget {
  const _PhaseLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            color: context.daeriColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
