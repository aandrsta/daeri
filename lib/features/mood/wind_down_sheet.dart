import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Compact evening wind-down & sleep card inside MoodScreen's check-in tab.
class NightWindDownCard extends StatelessWidget {
  const NightWindDownCard({super.key});

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();
    final c = context.daeriColors;
    final todaySleep = mood.todaySleepLog;

    return DaeriCard(
      onTap: () => WindDownSheet.show(context),
      color: AppColors.lavender.withAlpha(c.isDark ? 35 : 55),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.moon_stars_fill,
                size: 18,
                color: AppColors.lavenderDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'night wind-down & sleep',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              DaeriChip(
                label: todaySleep != null
                    ? todaySleep.durationLabel
                    : '+${MoodProvider.windDownBonusExp} exp',
                color: todaySleep != null
                    ? AppColors.sage.withAlpha(110)
                    : AppColors.lavender.withAlpha(120),
                textColor:
                    todaySleep != null ? c.sageText : c.lavenderText,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (todaySleep == null)
            Text(
              'log bedtime, wake time, sleep quality & 1-3 tiny gratitudes before bed',
              style: AppTextStyles.caption.copyWith(color: c.textSecondary),
            )
          else ...[
            Text(
              '${todaySleep.bedTimeLabel} -> ${todaySleep.wakeTimeLabel} · quality ${todaySleep.quality}/5',
              style: AppTextStyles.caption.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (todaySleep.gratitude.isNotEmpty) ...[
              const SizedBox(height: 6),
              ...todaySleep.gratitude.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '- $item',
                    style: AppTextStyles.caption.copyWith(
                      color: c.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Interactive Night Wind-Down modal sheet for logging sleep & 1-3 gratitudes.
class WindDownSheet extends StatefulWidget {
  const WindDownSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => const WindDownSheet(),
    );
  }

  @override
  State<WindDownSheet> createState() => _WindDownSheetState();
}

class _WindDownSheetState extends State<WindDownSheet> {
  int _bedMinutes = 23 * 60; // 23:00
  int _wakeMinutes = 7 * 60; // 07:00
  int _quality = 4;
  final _g1Ctrl = TextEditingController();
  final _g2Ctrl = TextEditingController();
  final _g3Ctrl = TextEditingController();

  @override
  void dispose() {
    _g1Ctrl.dispose();
    _g2Ctrl.dispose();
    _g3Ctrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isBed}) async {
    final initial = isBed ? _bedMinutes : _wakeMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final mins = picked.hour * 60 + picked.minute;
      if (isBed) {
        _bedMinutes = mins;
      } else {
        _wakeMinutes = mins;
      }
    });
  }

  Future<void> _save() async {
    final mood = context.read<MoodProvider>();
    final rpg = context.read<RpgProvider>();
    final res = await mood.logSleepWindDown(
      bedTimeMinutes: _bedMinutes,
      wakeTimeMinutes: _wakeMinutes,
      quality: _quality,
      gratitude: [_g1Ctrl.text, _g2Ctrl.text, _g3Ctrl.text],
    );
    var expMsg = '';
    if (res.isFirstToday) {
      await rpg.grantBonusExp(MoodProvider.windDownBonusExp);
      expMsg = ' · +${MoodProvider.windDownBonusExp} exp';
    }
    if (!mounted) return;
    Navigator.pop(context);
    DaeriToast.show(
      context,
      message: 'sleep log saved (${res.log.durationLabel})$expMsg',
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final durationMins = SleepLog.computeDurationMinutes(
      _bedMinutes,
      _wakeMinutes,
    );
    final h = durationMins ~/ 60;
    final m = durationMins % 60;
    final durationStr = m == 0 ? '${h}h' : '${h}h ${m}m';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'night wind-down',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                DaeriChip(
                  label: durationStr,
                  color: AppColors.lavender.withAlpha(110),
                  textColor: c.lavenderText,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'record last night\'s rest & up to 3 small things you are grateful for',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _TimeTile(
                    label: 'bedtime',
                    value: SleepLog.formatMinutes(_bedMinutes),
                    icon: CupertinoIcons.moon_fill,
                    onTap: () => _pickTime(isBed: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TimeTile(
                    label: 'wake time',
                    value: SleepLog.formatMinutes(_wakeMinutes),
                    icon: CupertinoIcons.sun_max_fill,
                    onTap: () => _pickTime(isBed: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'sleep quality ($_quality/5)',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: List.generate(5, (i) {
                final star = i + 1;
                final active = star <= _quality;
                return IconButton(
                  onPressed: () => setState(() => _quality = star),
                  icon: Icon(
                    active
                        ? CupertinoIcons.star_fill
                        : CupertinoIcons.star,
                    color: active ? AppColors.amberDark : c.textHint,
                    size: 24,
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            Text(
              'tiny gratitude log (1-3)',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _g1Ctrl,
              decoration: const InputDecoration(
                hintText: '1. something gentle today...',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _g2Ctrl,
              decoration: const InputDecoration(
                hintText: '2. optional...',
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _g3Ctrl,
              decoration: const InputDecoration(
                hintText: '3. optional...',
                isDense: true,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('save wind-down'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.lavenderDark),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                Text(
                  value,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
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

/// Sleep vs Energy correlation & gratitude summary shown in MoodScreen's Insights tab.
class SleepEnergyInsightCard extends StatelessWidget {
  const SleepEnergyInsightCard({super.key});

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();
    final c = context.daeriColors;
    final logs = mood.sleepLogs;
    final corr = mood.sleepEnergyCorrelation;

    return DaeriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.moon_stars_fill,
                size: 16,
                color: AppColors.lavenderDark,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'sleep & energy insights',
                  style: AppTextStyles.titleMedium,
                ),
              ),
              if (logs.isNotEmpty)
                Text(
                  'avg ${mood.avgSleepHoursLast7Days.toStringAsFixed(1)}h',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.lavenderText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'how rest duration connects with your daily energy check-ins',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            Text(
              'log a night wind-down in check-in to unlock sleep vs energy patterns',
              style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
            )
          else ...[
            if (corr.pairedDays > 0) ...[
              _EnergyBarRow(
                label: '7h+ sleep days',
                energy: corr.avgEnergyGoodSleep,
                color: AppColors.sageDark,
              ),
              const SizedBox(height: 8),
              _EnergyBarRow(
                label: '<7h sleep days',
                energy: corr.avgEnergyShortSleep,
                color: AppColors.roseDark,
              ),
            ] else
              Text(
                '${logs.length} sleep log${logs.length == 1 ? '' : 's'} recorded — add a mood check-in on the same day to compare energy',
                style: AppTextStyles.caption.copyWith(color: c.textSecondary),
              ),
            if (logs.first.gratitude.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'latest gratitude (${logs.first.date})',
                style: AppTextStyles.labelSmall.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              ...logs.first.gratitude.map(
                (g) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '- $g',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _EnergyBarRow extends StatelessWidget {
  const _EnergyBarRow({
    required this.label,
    required this.energy,
    required this.color,
  });

  final String label;
  final double? energy;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final val = energy == null ? 0.0 : (energy! / 100.0).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTextStyles.caption),
            Text(
              energy == null ? 'no data yet' : 'avg energy ${energy!.round()}%',
              style: AppTextStyles.caption.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: val,
            minHeight: 8,
            backgroundColor: c.surfaceAlt,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
