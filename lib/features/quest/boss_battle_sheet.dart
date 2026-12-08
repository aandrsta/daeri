import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class BossBattleSheet extends StatefulWidget {
  const BossBattleSheet({
    super.key,
    required this.result,
    this.equippedBySlot = const {},
    this.heroJob,
    this.hasMaxBondAura = false,
  });

  final BossBattleResult result;
  final Map<GearSlot, RpgGear?> equippedBySlot;
  final HeroJob? heroJob;
  final bool hasMaxBondAura;

  @override
  State<BossBattleSheet> createState() => _BossBattleSheetState();
}

class _BossBattleSheetState extends State<BossBattleSheet>
    with TickerProviderStateMixin {
  int _revealedTurns = 0;
  Timer? _timer;
  bool _finished = false;
  late final AnimationController _idleCtrl;
  late final AnimationController _turnCtrl;
  late final AnimationController _victoryCtrl;

  @override
  void initState() {
    super.initState();
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..repeat(reverse: true);

    _turnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );

    _victoryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    final total = widget.result.turns.length;
    if (total == 0) {
      _finished = true;
      if (widget.result.victory) _victoryCtrl.repeat();
    } else {
      _timer = Timer.periodic(const Duration(milliseconds: 420), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() {
          _revealedTurns += 1;
          _turnCtrl.forward(from: 0);
          if (_revealedTurns >= total) {
            _finished = true;
            t.cancel();
            if (widget.result.victory) {
              _victoryCtrl.repeat();
            }
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _idleCtrl.dispose();
    _turnCtrl.dispose();
    _victoryCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _skipAnimation() {
    _timer?.cancel();
    setState(() {
      _revealedTurns = widget.result.turns.length;
      _finished = true;
      if (widget.result.victory) {
        _victoryCtrl.repeat();
      }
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

    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: c.pixelBorder, width: 2.5),
          left: BorderSide(color: c.pixelBorder, width: 2.5),
          right: BorderSide(color: c.pixelBorder, width: 2.5),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  color: c.pixelBorder.withAlpha(110),
                ),
                const SizedBox(height: 12),
                Text(
                  res.isTowerBattle
                      ? 'starlight tower · ${res.boss.name}'
                      : (res.boss.isWeeklyRaid
                            ? 'weekly raid · ${res.boss.name}'
                            : 'stage ${res.boss.stage} · ${res.boss.name}'),
                  style: PixelText.style(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),

                // Animated Battle Arena
                AnimatedBuilder(
                  animation: Listenable.merge([_idleCtrl, _turnCtrl]),
                  builder: (context, _) {
                    final idleBounce = (_idleCtrl.value * 4).roundToDouble();
                    final t = _turnCtrl.value;
                    final lungeCurve =
                        t < 0.45 ? math.sin((t / 0.45) * math.pi) : 0.0;
                    final impactT =
                        t >= 0.32 ? ((t - 0.32) / 0.68).clamp(0.0, 1.0) : 0.0;
                    final shake = impactT > 0 && impactT < 0.6
                        ? math.sin(impactT * math.pi * 8) * 5.0
                        : 0.0;
                    final isFlashing = impactT > 0.02 && impactT < 0.25;
                    final victoryJump = _finished && res.victory
                        ? -math.sin(_idleCtrl.value * math.pi) * 8.0
                        : 0.0;

                    return Row(
                      children: [
                        Expanded(
                          child: _AnimatedFighterCard(
                            name: 'you',
                            hp: currentHeroHp,
                            maxHp: res.heroMaxHp,
                            ratio: heroRatio,
                            barColor: AppColors.sageDark,
                            isAttacking: heroAttacking,
                            isHit: bossAttacking && impactT > 0,
                            isCritHit: false,
                            hitDamageText: bossAttacking && impactT > 0
                                ? '-${lastLog!.damage}'
                                : null,
                            impactProgress: bossAttacking ? impactT : 0.0,
                            offsetX: (heroAttacking ? lungeCurve * 16.0 : 0.0) +
                                (bossAttacking ? shake : 0.0),
                            offsetY: idleBounce + victoryJump,
                            sprite: DynamicHeroPixelSprite(
                              equippedBySlot: widget.equippedBySlot,
                              heroJob: widget.heroJob,
                              hasMaxBondAura: widget.hasMaxBondAura,
                              size: 46,
                              flashColor:
                                  bossAttacking && isFlashing
                                      ? Colors.white
                                      : null,
                            ),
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
                          child: _AnimatedFighterCard(
                            name: res.boss.name,
                            hp: currentBossHp,
                            maxHp: res.boss.maxHp,
                            ratio: bossRatio,
                            barColor: AppColors.error,
                            isAttacking: bossAttacking,
                            isHit: heroAttacking && impactT > 0,
                            isCritHit: heroAttacking && (lastLog?.isCrit ?? false),
                            hitDamageText: heroAttacking && impactT > 0
                                ? (lastLog!.isCrit
                                    ? 'crit! -${lastLog.damage}'
                                    : '-${lastLog.damage}')
                                : null,
                            impactProgress: heroAttacking ? impactT : 0.0,
                            offsetX: (bossAttacking ? -lungeCurve * 16.0 : 0.0) +
                                (heroAttacking ? shake : 0.0),
                            offsetY: 4 - idleBounce,
                            sprite: Opacity(
                              opacity: (_finished && res.victory) ? 0.35 : 1.0,
                              child: PixelSprite(
                                spriteId: res.boss.id,
                                size: 42,
                                flashColor:
                                    heroAttacking && isFlashing
                                        ? Colors.white
                                        : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 14),

                // Retro Battle Log Box
                PixelBox(
                  color: c.scaffoldBg,
                  borderColor: c.pixelBorder,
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
                                color: c.textSecondary,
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
                                        ? c.roseText
                                        : (l.actorIsHero
                                            ? c.textPrimary
                                            : c.textSecondary),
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
                        ? AppColors.sage.withAlpha(c.isDark ? 45 : 80)
                        : AppColors.study.withAlpha(c.isDark ? 45 : 110),
                    borderColor: res.victory
                        ? AppColors.sageDark
                        : c.pixelBorder,
                    shadowOffset: 2,
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          Text(
                            res.victory
                                ? (res.isTowerBattle
                                      ? 'floor ${res.towerFloorCleared} cleared!'
                                      : 'victory!')
                                : (res.boss.isWeeklyRaid
                                    ? 'raid damage saved (${res.totalDamageDealt} dmg)'
                                    : 'defeated — upgrade gear & try again'),
                            style: PixelText.style(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '+${res.expGained} exp · +${res.shardsGained} shards'
                            '${res.dungeonKeysGained > 0 ? ' · +${res.dungeonKeysGained} dungeon key' : ''}'
                            '${res.raidKeysGained > 0 ? ' · +${res.raidKeysGained} raid key' : ''}'
                            '${res.flowerTreatsGained > 0 ? ' · +${res.flowerTreatsGained} flower treat' : ''}'
                            '${res.fertilizerTicketsGained > 0 ? ' · +${res.fertilizerTicketsGained} fertilizer' : ''}'
                            '${res.morningMistGained > 0 ? ' · +${res.morningMistGained} morning mist' : ''}'
                            '${res.sunbeamBottlesGained > 0 ? ' · +${res.sunbeamBottlesGained} sunbeam bottle' : ''}'
                            '${res.starPrismsGained > 0 ? ' · +${res.starPrismsGained} star prism' : ''}'
                            '${res.jobScrollsGained > 0 ? ' · +${res.jobScrollsGained} job scroll' : ''}',
                            style: PixelText.style(
                              fontSize: 10.5,
                              color: c.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (res.leveledUp)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                'level up! hero stats increased',
                                style: PixelText.style(
                                  fontSize: 10.5,
                                  color: c.sageText,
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
                                  color: c.roseText,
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
            if (_finished && res.victory)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _victoryCtrl,
                    builder: (_, _) => CustomPaint(
                      painter: _PixelConfettiPainter(
                        progress: _victoryCtrl.value,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedFighterCard extends StatelessWidget {
  const _AnimatedFighterCard({
    required this.name,
    required this.hp,
    required this.maxHp,
    required this.ratio,
    required this.barColor,
    required this.isAttacking,
    required this.isHit,
    required this.isCritHit,
    required this.hitDamageText,
    required this.impactProgress,
    required this.offsetX,
    required this.offsetY,
    required this.sprite,
  });

  final String name;
  final int hp;
  final int maxHp;
  final double ratio;
  final Color barColor;
  final bool isAttacking;
  final bool isHit;
  final bool isCritHit;
  final String? hitDamageText;
  final double impactProgress;
  final double offsetX;
  final double offsetY;
  final Widget sprite;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return PixelBox(
      color: isHit ? AppColors.error.withAlpha(24) : c.scaffoldBg,
      borderColor: isAttacking
          ? AppColors.roseDark
          : (isHit ? AppColors.error : c.pixelBorder),
      shadowOffset: 2,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          SizedBox(
            height: 62,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Transform.translate(
                  offset: Offset(offsetX, offsetY),
                  child: sprite,
                ),
                if (isHit && impactProgress > 0 && impactProgress < 0.75)
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BattleVfxPainter(
                        progress: (impactProgress / 0.75).clamp(0.0, 1.0),
                        isCrit: isCritHit,
                      ),
                    ),
                  ),
                if (hitDamageText != null && impactProgress > 0)
                  Positioned(
                    top: -4 - (impactProgress * 18),
                    child: Opacity(
                      opacity: (1.0 - (impactProgress * 0.85)).clamp(0.0, 1.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isCritHit
                              ? AppColors.starGoldBg
                              : c.cardBg.withAlpha(235),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isCritHit
                                ? AppColors.amberDark
                                : AppColors.error,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          hitDamageText!,
                          style: PixelText.style(
                            fontSize: isCritHit ? 11 : 10,
                            color: isCritHit
                                ? const Color(0xFFB87A00)
                                : AppColors.error,
                            fontWeight: FontWeight.w800,
                          ),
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
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: ratio),
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            builder: (_, val, _) => PixelProgressBar(
              value: val,
              fillColor: barColor,
              height: 8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$hp / $maxHp',
            style: PixelText.style(
              fontSize: 9.5,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BattleVfxPainter extends CustomPainter {
  const _BattleVfxPainter({
    required this.progress,
    required this.isCrit,
  });

  final double progress;
  final bool isCrit;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final alpha = ((1.0 - progress) * 230).round().clamp(0, 255);
    final primary = isCrit
        ? Color.fromARGB(alpha, 246, 211, 101)
        : Color.fromARGB(alpha, 243, 181, 200);
    final accent = isCrit
        ? Color.fromARGB(alpha, 255, 255, 255)
        : Color.fromARGB(alpha, 217, 107, 141);

    // Diagonal slash arc
    final slashPaint = Paint()
      ..color = accent
      ..strokeWidth = isCrit ? 4.5 : 3.0
      ..strokeCap = StrokeCap.square;
    final span = 18.0 * (0.5 + progress * 0.8);
    canvas.drawLine(
      Offset(center.dx - span, center.dy - span * 0.7),
      Offset(center.dx + span, center.dy + span * 0.7),
      slashPaint,
    );

    // Pixel starburst sparks
    final sparkPaint = Paint()..color = primary;
    final rays = isCrit ? 8 : 5;
    final radius = 8.0 + (progress * (isCrit ? 24.0 : 16.0));
    for (var i = 0; i < rays; i++) {
      final angle = (i / rays) * math.pi * 2 + (progress * 0.6);
      final pt = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final sq = isCrit ? 4.5 : 3.2;
      canvas.drawRect(
        Rect.fromCenter(center: pt, width: sq, height: sq),
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BattleVfxPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isCrit != isCrit;
}

class _PixelConfettiPainter extends CustomPainter {
  const _PixelConfettiPainter({required this.progress});
  final double progress;

  static const _colors = [
    Color(0xFFF3B5C8),
    Color(0xFFCBB2E8),
    Color(0xFFA8D5BA),
    Color(0xFFF6D365),
    Color(0xFFA7D3F5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 16; i++) {
      final xFrac = ((i * 37) % 100) / 100.0;
      final startY = ((i * 19) % 40) / 100.0;
      final y = ((startY + progress * 1.1) % 1.0) * size.height * 0.65;
      final x = (xFrac * size.width) + math.sin(progress * math.pi * 4 + i) * 8;
      paint.color = _colors[i % _colors.length].withAlpha(200);
      canvas.drawRect(Rect.fromLTWH(x, y, 5, 5), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PixelConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
