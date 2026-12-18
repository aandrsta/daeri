part of 'quest_screen.dart';

extension _QuestBattleTab on _QuestScreenState {
  List<Widget> _buildBattleTab(BuildContext context, RpgProvider rpg) {
    return [
            // ── Daily Bounty Board (3 Context-Aware Daily Quests) ──────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    'daily bounties',
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                if (rpg.canRerollDailyBounties)
                  PixelButton(
                    label: 'reroll',
                    backgroundColor: context.daeriColors.surfaceAlt,
                    foregroundColor: context.daeriColors.textSecondary,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    onTap: () async {
                      final ok = await rpg.rerollDailyBounties();
                      if (ok && context.mounted) {
                        DaeriToast.show(
                          context,
                          message: 'bounties rerolled',
                        );
                      }
                    },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            PixelBox(
              color: context.daeriColors.cardBg,
              shadowOffset: 2,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: rpg.dailyBounties.asMap().entries.map((entry) {
                  final i = entry.key;
                  final b = entry.value;
                  final c = context.daeriColors;
                  return Padding(
                    padding: EdgeInsets.only(bottom: i < 2 ? 10 : 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      b.title,
                                      style: PixelText.style(
                                        fontSize: 11,
                                        color: b.claimed
                                            ? c.textHint
                                            : c.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${b.progress}/${b.target}',
                                    style: PixelText.style(
                                      fontSize: 10,
                                      color: b.isCompleted
                                          ? c.sageText
                                          : c.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              PixelProgressBar(
                                value: b.target == 0
                                    ? 0
                                    : (b.progress / b.target).clamp(0.0, 1.0),
                                fillColor: b.claimed
                                    ? c.textHint
                                    : b.isCompleted
                                    ? AppColors.sageDark
                                    : AppColors.lavenderDark,
                                height: 6,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '+${b.rewardExp} exp · +${b.rewardShards} shards',
                                style: PixelText.style(
                                  fontSize: 9.5,
                                  color: c.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        PixelButton(
                          label: b.claimed
                              ? 'claimed'
                              : (b.canClaim ? 'claim' : 'active'),
                          backgroundColor: b.canClaim
                              ? AppColors.sageDark
                              : c.divider,
                          foregroundColor: b.canClaim
                              ? Colors.white
                              : c.textSecondary,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          enabled: b.canClaim,
                          onTap: b.canClaim
                              ? () async {
                                  final res = await rpg.claimBounty(b.id);
                                  if (res.claimed && context.mounted) {
                                    if (res.starPrismsGained > 0 &&
                                        context.mounted) {
                                      await recordCodexItem(
                                        context,
                                        'star_prism',
                                        amount: res.starPrismsGained,
                                      );
                                    }
                                    if (!context.mounted) return;
                                    final bonusParts = <String>[
                                      '+${res.expGained} exp',
                                      '+${res.shardsGained} shards',
                                      if (res.dungeonKeysGained > 0)
                                        '+${res.dungeonKeysGained} dungeon key',
                                      if (res.starPrismsGained > 0)
                                        '+1 star prism',
                                      if (res.leveledUp) 'level up!',
                                    ];
                                    DaeriToast.show(
                                      context,
                                      message:
                                          'bounty claimed! ${bonusParts.join(' · ')}',
                                    );
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 16),

            // ── Weekly Raid Boss ───────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    'weekly raid',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${rpg.weeklyRaidAttemptsRemaining}/${RpgProvider.maxWeeklyRaidAttempts} tries left',
                  style: PixelText.style(
                    fontSize: 9.5,
                    color: context.daeriColors.textSecondary,
                  ),
                ),
                if (rpg.canCraftRaidKey) ...[
                  const SizedBox(width: 8),
                  PixelButton(
                    label: 'craft key',
                    backgroundColor: AppColors.lavenderDark,
                    fontSize: 10,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    onTap: () async {
                      final ok = await rpg.craftRaidKeyFromDungeonKeys();
                      if (ok && context.mounted) {
                        DaeriToast.show(
                          context,
                          message: 'crafted +1 raid key from 5 dungeon keys',
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (_) {
                final raidBoss = rpg.weeklyRaidBoss;
                final raidLimitReached = !rpg.canEnterWeeklyRaid;
                final raidLabel = raidLimitReached ? 'weekly cap' : 'raid';
                return _BossCard(
                  boss: raidBoss,
                  heroPower: rpg.totalPower,
                  currentHp: rpg.weeklyBossHp,
                  isLocked: false,
                  buttonLabel: raidLabel,
                  weeklyRaidAttempts: rpg.weeklyRaidAttempts,
                  weeklyRaidClears: rpg.weeklyRaidClears,
                  onFight: raidLimitReached
                      ? null
                      : () => _startBossBattle(context, rpg, raidBoss),
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    BossDetailSheet.show(
                      context,
                      boss: raidBoss,
                      kind: BossEncounterKind.weeklyRaid,
                      heroPower: rpg.totalPower,
                      currentHp: rpg.weeklyBossHp,
                      isLocked: false,
                      buttonLabel: raidLabel,
                      weeklyRaidAttempts: rpg.weeklyRaidAttempts,
                      weeklyRaidClears: rpg.weeklyRaidClears,
                      weeklyRaidAttemptsRemaining:
                          rpg.weeklyRaidAttemptsRemaining,
                      onFight: raidLimitReached
                          ? null
                          : () => _startBossBattle(context, rpg, raidBoss),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Weekly Modifier & Endless Starlight Tower ─────────────────
            PixelBox(
              color: AppColors.study.withAlpha(context.isDark ? 35 : 95),
              borderColor: AppColors.amberDark,
              shadowOffset: 2,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              child: Row(
                children: [
                  const PixelSprite(spriteId: 'star_prism', size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'weekly mod: ${rpg.activeWeeklyModifier.name} · ${rpg.activeWeeklyModifier.description}',
                      style: PixelText.style(
                        fontSize: 9.5,
                        color: context.daeriColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'starlight tower',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'best f.${rpg.towerBestFloor} · ${rpg.towerDailyAttemptsRemaining}/${RpgProvider.maxDailyTowerAttempts} today · ${rpg.towerWeeklyAttemptsRemaining}/${RpgProvider.maxWeeklyTowerAttempts} wk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Builder(
              builder: (_) {
                final towerLabel = rpg.isTowerWeeklyLimitReached
                    ? 'weekly cap'
                    : (rpg.towerAttemptsRemaining > 0
                          ? 'climb f.${rpg.nextTowerFloor}'
                          : 'done today');
                return _BossCard(
                  boss: rpg.nextTowerBoss,
                  heroPower: rpg.totalPower,
                  currentHp: rpg.nextTowerBoss.maxHp,
                  isLocked: false,
                  buttonLabel: towerLabel,
                  onFight: rpg.towerAttemptsRemaining > 0
                      ? () => _startTowerBattle(context, rpg)
                      : null,
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    BossDetailSheet.show(
                      context,
                      boss: rpg.nextTowerBoss,
                      kind: BossEncounterKind.starlightTower,
                      heroPower: rpg.totalPower,
                      currentHp: rpg.nextTowerBoss.maxHp,
                      isLocked: false,
                      buttonLabel: towerLabel,
                      towerBestFloor: rpg.towerBestFloor,
                      towerAttemptsRemaining: rpg.towerDailyAttemptsRemaining,
                      towerWeeklyAttemptsRemaining:
                          rpg.towerWeeklyAttemptsRemaining,
                      onFight: rpg.towerAttemptsRemaining > 0
                          ? () => _startTowerBattle(context, rpg)
                          : null,
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 16),

            // ── Companion Expeditions (4-8h AFK Dispatch) ──────────────────
            const CompanionExpeditionsSection(),

            const SizedBox(height: 16),

            // ── Dungeon Stages (Resets Weekly) ─────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'dungeon stages',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PixelText.style(fontSize: 13),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${rpg.weeklyDungeonAttemptsRemaining}/${RpgProvider.maxWeeklyDungeonAttempts} runs left · ${rpg.weeklyDungeonStage}/${kDungeonBosses.length}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: PixelText.style(
                      fontSize: 9.5,
                      color: context.daeriColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...rpg.weeklyDungeonBosses.map((boss) {
              final isClearedThisWeek = rpg.isWeeklyStageCleared(boss.stage);
              final isLocked = boss.stage > 1 &&
                  !rpg.isWeeklyStageCleared(boss.stage - 1);
              final dungeonLimitReached = !rpg.canEnterWeeklyDungeon;
              final label = isLocked
                  ? 'locked'
                  : (dungeonLimitReached
                        ? 'limit reached'
                        : (isClearedThisWeek ? 'rematch' : 'fight'));
              final canFightStage = !isLocked && !dungeonLimitReached;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BossCard(
                  boss: boss,
                  heroPower: rpg.totalPower,
                  currentHp: boss.maxHp,
                  isLocked: isLocked,
                  buttonLabel: label,
                  onFight: canFightStage
                      ? () => _startBossBattle(context, rpg, boss)
                      : null,
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    BossDetailSheet.show(
                      context,
                      boss: boss,
                      kind: BossEncounterKind.dungeonStage,
                      heroPower: rpg.totalPower,
                      currentHp: boss.maxHp,
                      isLocked: isLocked,
                      isClearedThisWeek: isClearedThisWeek,
                      weeklyDungeonAttemptsRemaining:
                          rpg.weeklyDungeonAttemptsRemaining,
                      buttonLabel: label,
                      onFight: canFightStage
                          ? () => _startBossBattle(context, rpg, boss)
                          : null,
                    );
                  },
                ),
              );
            }),
    ];
  }
}
