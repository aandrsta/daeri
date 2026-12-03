import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';

class BossBattleSheet extends StatefulWidget {
  const BossBattleSheet({super.key, required this.result});

  final BossBattleResult result;

  @override
  State<BossBattleSheet> createState() => _BossBattleSheetState();
}

class _BossBattleSheetState extends State<BossBattleSheet> {
  int _revealedTurns = 0;
  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final total = widget.result.turns.length;
    if (total == 0) {
      _finished = true;
    } else {
      _timer = Timer.periodic(const Duration(milliseconds: 240), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _revealedTurns += 1;
          if (_revealedTurns >= total) {
            _finished = true;
            t.cancel();
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _skipAnimation() {
    _timer?.cancel();
    setState(() {
      _revealedTurns = widget.result.turns.length;
      _finished = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final visibleLogs = res.turns.take(_revealedTurns).toList();
    final lastLog = visibleLogs.isNotEmpty ? visibleLogs.last : null;

    final currentHeroHp =
        lastLog?.heroHpAfter ?? res.heroMaxHp;
    final currentBossHp =
        lastLog?.bossHpAfter ?? res.bossInitialHp;

    final heroRatio = res.heroMaxHp == 0
        ? 0.0
        : (currentHeroHp / res.heroMaxHp).clamp(0.0, 1.0);
    final bossRatio = res.boss.maxHp == 0
        ? 0.0
        : (currentBossHp / res.boss.maxHp).clamp(0.0, 1.0);

    final recentLogs = visibleLogs.length > 4
        ? visibleLogs.sublist(visibleLogs.length - 4)
        : visibleLogs;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              res.boss.isWeeklyRaid
                  ? 'weekly raid · ${res.boss.name}'
                  : 'stage ${res.boss.stage} · ${res.boss.name}',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),

            // Fighters & HP Bars
            Row(
              children: [
                Expanded(
                  child: _FighterBox(
                    emoji: '🌸',
                    name: 'you',
                    hp: currentHeroHp,
                    maxHp: res.heroMaxHp,
                    ratio: heroRatio,
                    barColor: AppColors.sageDark,
                    highlight: lastLog?.actorIsHero == true,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'vs',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Expanded(
                  child: _FighterBox(
                    emoji: res.boss.emoji,
                    name: res.boss.name,
                    hp: currentBossHp,
                    maxHp: res.boss.maxHp,
                    ratio: bossRatio,
                    barColor: AppColors.error,
                    highlight: lastLog?.actorIsHero == false,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Short Battle Log (last 4 turns)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 96),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider),
              ),
              child: recentLogs.isEmpty
                  ? Center(
                      child: Text(
                        'entering battle...',
                        style: AppTextStyles.caption,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: recentLogs.map((l) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            't${l.turn}: ${l.message}',
                            style: AppTextStyles.caption.copyWith(
                              fontWeight: l.isCrit
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: l.isCrit
                                  ? AppColors.roseDark
                                  : (l.actorIsHero
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),

            const SizedBox(height: 14),

            if (_finished) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: res.victory
                      ? AppColors.sage.withAlpha(80)
                      : AppColors.study.withAlpha(110),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Text(
                      res.victory
                          ? 'victory! 🎉'
                          : (res.boss.isWeeklyRaid
                              ? 'raid damage saved! (${res.totalDamageDealt} dmg)'
                              : 'defeated... upgrade gear & try again!'),
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '+${res.expGained} exp · +${res.shardsGained} star shards'
                      '${res.fertilizerTicketsGained > 0 ? ' · +${res.fertilizerTicketsGained} fertilizer 🎟️' : ''}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (res.leveledUp)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'level up! hero stats increased ✨',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.sageDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    if (res.droppedGear != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'loot: [${res.droppedGear!.rarity.label}] ${res.droppedGear!.emoji} ${res.droppedGear!.name} (${res.droppedGear!.summaryBonus})',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.roseDark,
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.roseDark,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('collect & close'),
                ),
              ),
            ] else
              TextButton(
                onPressed: _skipAnimation,
                child: const Text('skip animation'),
              ),
          ],
        ),
      ),
    );
  }
}

class _FighterBox extends StatelessWidget {
  const _FighterBox({
    required this.emoji,
    required this.name,
    required this.hp,
    required this.maxHp,
    required this.ratio,
    required this.barColor,
    required this.highlight,
  });

  final String emoji;
  final String name;
  final int hp;
  final int maxHp;
  final double ratio;
  final Color barColor;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? barColor.withAlpha(25) : AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight ? barColor : AppColors.divider,
        ),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 4),
          Text(
            name,
            style: AppTextStyles.labelLarge.copyWith(fontSize: 12.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$hp / $maxHp',
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
