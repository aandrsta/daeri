import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

/// Pixel roulette modal for unlocking a Hero Job at Lv. 5+ and rerolling via
/// free reroll or `job awakening scroll`.
class JobRollSheet extends StatefulWidget {
  const JobRollSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const JobRollSheet(),
    );
  }

  @override
  State<JobRollSheet> createState() => _JobRollSheetState();
}

class _JobRollSheetState extends State<JobRollSheet> {
  bool _rolling = false;
  int _rouletteIndex = 0;
  Timer? _rouletteTimer;
  JobRollResult? _lastResult;

  @override
  void dispose() {
    _rouletteTimer?.cancel();
    super.dispose();
  }

  Color _jobAccent(HeroJob job) => switch (job) {
        HeroJob.petalBlade => AppColors.roseDark,
        HeroJob.starlightMage => AppColors.lavenderDark,
        HeroJob.honeyGuardian => AppColors.amberDark,
        HeroJob.cloverRanger => AppColors.sageDark,
      };

  Future<void> _performRoll(
    BuildContext context, {
    bool isFreeReroll = false,
    bool useScroll = false,
  }) async {
    if (_rolling) return;
    final rpg = context.read<RpgProvider>();
    if (!rpg.isJobUnlocked) {
      DaeriToast.show(
        context,
        message: 'reach lv. ${RpgProvider.jobUnlockLevel} to unlock hero jobs',
        type: DaeriToastType.info,
      );
      return;
    }

    setState(() {
      _rolling = true;
      _lastResult = null;
    });

    // Short pixel roulette cycling across the 4 jobs
    final completer = Completer<void>();
    var ticks = 0;
    const totalTicks = 10;
    _rouletteTimer?.cancel();
    _rouletteTimer = Timer.periodic(const Duration(milliseconds: 75), (t) {
      if (!mounted) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
        return;
      }
      setState(() {
        _rouletteIndex = (_rouletteIndex + 1) % HeroJob.values.length;
      });
      ticks++;
      if (ticks >= totalTicks) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });

    await completer.future;
    if (!context.mounted) return;

    final result = await rpg.rollJob(
      isFreeReroll: isFreeReroll,
      useScroll: useScroll,
    );
    if (!context.mounted) return;

    if (result.success && result.starterWeapon != null) {
      await recordCodexGear(context, result.starterWeapon!);
    }
    if (!context.mounted) return;

    setState(() {
      _rolling = false;
      _lastResult = result;
      if (result.newJob != null) {
        _rouletteIndex = HeroJob.values.indexOf(result.newJob!);
      }
    });

    DaeriToast.show(
      context,
      message: result.message,
      type: result.success ? DaeriToastType.success : DaeriToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rpg = context.watch<RpgProvider>();
    final c = context.daeriColors;
    final displayedJob = _rolling
        ? HeroJob.values[_rouletteIndex]
        : (rpg.heroJob ?? HeroJob.values[_rouletteIndex]);
    final accent = _jobAccent(displayedJob);

    return Container(
      decoration: BoxDecoration(
        color: c.scaffoldBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: c.pixelBorder, width: 2.5),
          left: BorderSide(color: c.pixelBorder, width: 2.5),
          right: BorderSide(color: c.pixelBorder, width: 2.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  color: c.pixelBorder.withAlpha(110),
                ),
              ),
              const SizedBox(height: 12),

              // Header
              Row(
                children: [
                  const PixelSprite(spriteId: 'job_scroll', size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'hero job awakening',
                      style: PixelText.style(fontSize: 13.5),
                    ),
                  ),
                  PixelBox(
                    color: c.cardBg,
                    shadowOffset: 2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      'scrolls: ${rpg.jobScrolls}',
                      style: PixelText.style(
                        fontSize: 10,
                        color: c.lavenderText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Spotlight Hero + Job Preview Card
              PixelBox(
                color: accent.withAlpha(c.isDark ? 40 : 45),
                borderColor: accent,
                shadowOffset: 3,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    PixelBox(
                      color: c.cardBg,
                      borderColor: accent,
                      shadowOffset: 2,
                      padding: const EdgeInsets.all(6),
                      child: DynamicHeroPixelSprite(
                        equippedBySlot: rpg.equippedBySlot,
                        heroJob: _rolling ? displayedJob : rpg.heroJob,
                        size: 48,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _rolling
                                ? 'rolling... ${displayedJob.label}'
                                : (rpg.heroJob != null
                                      ? '${rpg.heroJob!.label} (${rpg.heroJob!.role})'
                                      : 'novice · preview: ${displayedJob.label}'),
                            style: PixelText.style(
                              fontSize: 11.5,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayedJob.passiveSummary,
                            style: PixelText.style(
                              fontSize: 9.5,
                              color: c.textSecondary,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${displayedJob.skillName}: ${displayedJob.skillDescription}',
                            style: PixelText.style(
                              fontSize: 9,
                              color: accent,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_lastResult != null && _lastResult!.success) ...[
                const SizedBox(height: 10),
                PixelBox(
                  color: AppColors.sage.withAlpha(c.isDark ? 45 : 80),
                  borderColor: AppColors.sageDark,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _lastResult!.message,
                        style: PixelText.style(
                          fontSize: 10.5,
                          color: c.sageText,
                        ),
                      ),
                      if (_lastResult!.starterWeapon != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'starter gear: [rare] ${_lastResult!.starterWeapon!.name}',
                          style: PixelText.style(
                            fontSize: 9.5,
                            color: c.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (_lastResult!.unequippedCount > 0) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${_lastResult!.unequippedCount} off-class gear moved safely to bag',
                          style: PixelText.style(
                            fontSize: 9,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // 2x2 Job Roster Grid
              Text(
                '4 cozy jobs (weapon & armor job-locked, charm/pet universal)',
                style: PixelText.style(
                  fontSize: 9.5,
                  color: c.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.15,
                children: HeroJob.values.map((job) {
                  final idx = HeroJob.values.indexOf(job);
                  final isActive = rpg.heroJob == job;
                  final isHighlighted =
                      _rolling ? _rouletteIndex == idx : displayedJob == job;
                  final color = _jobAccent(job);

                  return PixelBox(
                    onTap: _rolling
                        ? null
                        : () => setState(() => _rouletteIndex = idx),
                    color: isHighlighted
                        ? color.withAlpha(c.isDark ? 55 : 45)
                        : c.cardBg,
                    borderColor: isActive || isHighlighted ? color : c.divider,
                    shadowOffset: isActive || isHighlighted ? 2 : 1,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                job.label,
                                style: PixelText.style(
                                  fontSize: 10,
                                  color: c.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isActive)
                              Text(
                                'active',
                                style: PixelText.style(
                                  fontSize: 8.5,
                                  color: color,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          job.role,
                          style: PixelText.style(
                            fontSize: 9,
                            color: c.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 14),

              // Primary Roll / Reroll Actions
              if (!rpg.isJobUnlocked)
                PixelBox(
                  color: c.surfaceAlt,
                  shadowOffset: 2,
                  padding: const EdgeInsets.all(10),
                  child: Center(
                    child: Text(
                      'reach lv. ${RpgProvider.jobUnlockLevel} to roll your job (currently lv. ${rpg.level})',
                      style: PixelText.style(
                        fontSize: 10,
                        color: c.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (rpg.canAwakenJob)
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    label: _rolling ? 'rolling...' : 'roll hero job (free)',
                    backgroundColor: AppColors.roseDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    enabled: !_rolling,
                    onTap: _rolling ? null : () => _performRoll(context),
                  ),
                )
              else
                Column(
                  children: [
                    if (rpg.canFreeRerollJob) ...[
                      SizedBox(
                        width: double.infinity,
                        child: PixelButton(
                          label: _rolling
                              ? 'rolling...'
                              : 'free reroll (1 left)',
                          backgroundColor: AppColors.lavenderDark,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          enabled: !_rolling,
                          onTap: _rolling
                              ? null
                              : () => _performRoll(
                                    context,
                                    isFreeReroll: true,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: PixelButton(
                        label: _rolling
                            ? 'rolling...'
                            : (rpg.jobScrolls > 0
                                  ? 'use job scroll (x${rpg.jobScrolls})'
                                  : 'need job scroll (120 shards in shop)'),
                        backgroundColor: rpg.jobScrolls > 0
                            ? AppColors.roseDark
                            : c.divider,
                        foregroundColor: rpg.jobScrolls > 0
                            ? Colors.white
                            : c.textSecondary,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        enabled: !_rolling && rpg.jobScrolls > 0,
                        onTap: !_rolling && rpg.jobScrolls > 0
                            ? () => _performRoll(context, useScroll: true)
                            : null,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
