import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class BossBattleSheet extends StatefulWidget {
  const BossBattleSheet({super.key, required this.result});

  final BossBattleResult result;

  @override
  State<BossBattleSheet> createState() => _BossBattleSheetState();
}

class _BossBattleSheetState extends State<BossBattleSheet>
    with SingleTickerProviderStateMixin {
  int _revealedTurns = 0;
  Timer? _timer;
  bool _finished = false;
  late final AnimationController _idleCtrl;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..repeat(reverse: true);

    final total = widget.result.turns.length;
    if (total == 0) {
      _finished = true;
    } else {
      _timer = Timer.periodic(const Duration(milliseconds: 280), (t) {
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
    _idleCtrl.dispose();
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

    final currentHeroHp = lastLog?.heroHpAfter ?? res.heroMaxHp;
    final currentBossHp = lastLog?.bossHpAfter ?? res.bossInitialHp;

    final heroRatio = res.heroMaxHp == 0
        ? 0.0
        : (currentHeroHp / res.heroMaxHp).clamp(0.0, 1.0);
    final bossRatio = res.boss.maxHp == 0
        ? 0.0
        : (currentBossHp / res.boss.maxHp).clamp(0.0, 1.0);

    final recentLogs = visibleLogs.length > 4
        ? visibleLogs.sublist(visibleLogs.length - 4)
        : visibleLogs;

    final heroAttacking = !_finished && lastLog?.actorIsHero == true;
    final bossAttacking = !_finished && lastLog?.actorIsHero == false;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(
          top: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
          left: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
          right: BorderSide(color: Color(0xFF5D4C5C), width: 2.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              color: const Color(0xFF5D4C5C).withAlpha(110),
            ),
            const SizedBox(height: 12),
            Text(
              res.boss.isWeeklyRaid
                  ? 'weekly raid · ${res.boss.name}'
                  : 'stage ${res.boss.stage} · ${res.boss.name}',
              style: PixelText.style(fontSize: 13.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),

            // Pixel Fighters & HP Bars
            AnimatedBuilder(
              animation: _idleCtrl,
              builder: (context, _) {
                final bounce = (_idleCtrl.value * 4).roundToDouble();
                return Row(
                  children: [
                    Expanded(
                      child: _PixelFighterBox(
                        spriteId: 'hero',
                        name: 'you',
                        hp: currentHeroHp,
                        maxHp: res.heroMaxHp,
                        ratio: heroRatio,
                        barColor: AppColors.sageDark,
                        isAttacking: heroAttacking,
                        isHit: bossAttacking,
                        hitDamageText:
                            bossAttacking ? '-${lastLog!.damage}' : null,
                        idleOffsetY: bounce,
                        lungeDirection: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'vs',
                        style: PixelText.style(
                          fontSize: 13,
                          color: AppColors.roseDark,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _PixelFighterBox(
                        spriteId: res.boss.id,
                        name: res.boss.name,
                        hp: currentBossHp,
                        maxHp: res.boss.maxHp,
                        ratio: bossRatio,
                        barColor: AppColors.error,
                        isAttacking: bossAttacking,
                        isHit: heroAttacking,
                        hitDamageText: heroAttacking
                            ? (lastLog!.isCrit
                                ? 'crit! -${lastLog.damage}'
                                : '-${lastLog.damage}')
                            : null,
                        idleOffsetY: 4 - bounce,
                        lungeDirection: -1,
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 14),

            // Retro Battle Log Box
            PixelBox(
              color: AppColors.scaffoldBg,
              borderColor: const Color(0xFF5D4C5C),
              shadowOffset: 2,
              padding: const EdgeInsets.all(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 84,
                ),
                child: recentLogs.isEmpty
                    ? Center(
                        child: Text(
                          'entering battle...',
                          style: PixelText.style(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: recentLogs.map((l) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              't${l.turn}: ${l.message}',
                              style: PixelText.style(
                                fontSize: 10.5,
                                fontWeight: l.isCrit
                                    ? FontWeight.w800
                                    : FontWeight.w600,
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
            ),

            const SizedBox(height: 14),

            if (_finished) ...[
              PixelBox(
                color: res.victory
                    ? AppColors.sage.withAlpha(80)
                    : AppColors.study.withAlpha(110),
                borderColor: res.victory
                    ? AppColors.sageDark
                    : const Color(0xFF5D4C5C),
                shadowOffset: 2,
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Text(
                        res.victory
                            ? 'victory! 🎉'
                            : (res.boss.isWeeklyRaid
                                ? 'raid damage saved! (${res.totalDamageDealt} dmg)'
                                : 'defeated... upgrade gear & try again!'),
                        style: PixelText.style(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '+${res.expGained} exp · +${res.shardsGained} star shards'
                        '${res.fertilizerTicketsGained > 0 ? ' · +${res.fertilizerTicketsGained} fertilizer 🎟️' : ''}',
                        style: PixelText.style(
                          fontSize: 10.5,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (res.leveledUp)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'level up! hero stats increased ✨',
                            style: PixelText.style(
                              fontSize: 10.5,
                              color: AppColors.sageDark,
                            ),
                          ),
                        ),
                      if (res.droppedGear != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'loot: [${res.droppedGear!.rarity.label}] ${res.droppedGear!.name} (${res.droppedGear!.summaryBonus})',
                            style: PixelText.style(
                              fontSize: 10.5,
                              color: AppColors.roseDark,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: PixelButton(
                  label: 'collect & close',
                  backgroundColor: AppColors.roseDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ] else
              TextButton(
                onPressed: _skipAnimation,
                child: Text(
                  'skip animation >>',
                  style: PixelText.style(
                    fontSize: 11,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PixelFighterBox extends StatelessWidget {
  const _PixelFighterBox({
    required this.spriteId,
    required this.name,
    required this.hp,
    required this.maxHp,
    required this.ratio,
    required this.barColor,
    required this.isAttacking,
    required this.isHit,
    required this.hitDamageText,
    required this.idleOffsetY,
    required this.lungeDirection,
  });

  final String spriteId;
  final String name;
  final int hp;
  final int maxHp;
  final double ratio;
  final Color barColor;
  final bool isAttacking;
  final bool isHit;
  final String? hitDamageText;
  final double idleOffsetY;
  final double lungeDirection;

  @override
  Widget build(BuildContext context) {
    final lungeX = isAttacking ? lungeDirection * 8.0 : 0.0;
    return PixelBox(
      color: isHit ? AppColors.error.withAlpha(28) : AppColors.scaffoldBg,
      borderColor: isAttacking
          ? AppColors.roseDark
          : (isHit ? AppColors.error : const Color(0xFF5D4C5C)),
      shadowOffset: 2,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          SizedBox(
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(lungeX, idleOffsetY),
                  child: PixelSprite(
                    spriteId: spriteId,
                    size: 40,
                    flashColor: isHit ? Colors.white : null,
                  ),
                ),
                if (hitDamageText != null)
                  Positioned(
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      color: AppColors.cardBg.withAlpha(220),
                      child: Text(
                        hitDamageText!,
                        style: PixelText.style(
                          fontSize: 10,
                          color: AppColors.error,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            style: PixelText.style(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          PixelProgressBar(
            value: ratio,
            fillColor: barColor,
            height: 8,
          ),
          const SizedBox(height: 4),
          Text(
            '$hp / $maxHp',
            style: PixelText.style(
              fontSize: 9.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
