part of 'rpg_provider.dart';

extension RpgCombatActions on RpgProvider {
  ({
    bool victory,
    int heroMaxHp,
    int bossInitialHp,
    int heroRemainingHp,
    int bossRemainingHp,
    int totalDamageDealt,
    List<BattleTurnLog> turns,
  }) _simulateCombat(
    BossDefinition boss, {
    required int bossInitialHp,
    required bool applyWeeklyModifier,
  }) {
    final mod = applyWeeklyModifier ? activeWeeklyModifier.type : null;
    final companionSupport = activeCompanionSupport;
    final heroMaxHp = mod == WeeklyModifierType.honeyBreeze
        ? (totalHp * 1.15).round()
        : totalHp;
    var heroHp = heroMaxHp;
    final effectiveBossInitialHp =
        mod == WeeklyModifierType.eclipseTrial && !boss.isWeeklyRaid
            ? (bossInitialHp * 1.10).round()
            : bossInitialHp;
    var bossHp = effectiveBossInitialHp;
    final logs = <BattleTurnLog>[];

    final skillCadence = mod == WeeklyModifierType.arcaneWeek ? 2 : 3;
    const maxTurns = 24;
    for (int turn = 1; turn <= maxTurns && heroHp > 0 && bossHp > 0; turn++) {
      // Hero turn
      final job = _heroJob;
      final isSkillTurn = job != null && turn % skillCadence == 0;
      var critMultiplier = job == HeroJob.petalBlade ? 1.75 : 1.65;
      if (mod == WeeklyModifierType.blossomSurge) {
        critMultiplier += 0.20;
      }
      final variance = 0.9 + (_random.nextInt(21) / 100.0); // 0.90..1.10

      bool isCrit;
      int heroDmg;
      String heroMsg;
      var honeyShieldActive = false;

      if (isSkillTurn) {
        final branch = jobTier >= 2 ? _jobBranch : null;
        switch (job) {
          case HeroJob.petalBlade:
            isCrit = _random.nextInt(100) < (totalCrit + 25).clamp(0, 100);
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            var skillMult = 1.45;
            if (branch == HeroJobBranch.eclipseReaper) {
              skillMult *= switch (jobTier) {
                >= 4 => 1.60,
                3 => 1.40,
                _ => 1.25,
              };
            } else if (branch == HeroJobBranch.sakuraDancer) {
              skillMult = switch (jobTier) {
                >= 4 => 1.90,
                3 => 1.65,
                _ => 1.45,
              };
            }
            heroDmg = (baseHit * variance * skillMult).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            heroMsg = isCrit
                ? 'skill crit! petal flurry hits ${boss.name} for $heroDmg dmg!'
                : 'skill: petal flurry slices ${boss.name} for $heroDmg dmg!';
          case HeroJob.starlightMage:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(10, totalAtk); // ignores boss DEF
            final skillMult = branch == HeroJobBranch.astralSage
                ? switch (jobTier) {
                    >= 4 => 2.00,
                    3 => 1.75,
                    _ => 1.55,
                  }
                : 1.55;
            heroDmg = (baseHit * variance * skillMult).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            var healTag = '';
            if (branch == HeroJobBranch.teaAlchemist && heroHp < heroMaxHp) {
              final healPct = switch (jobTier) {
                >= 4 => 0.14,
                3 => 0.09,
                _ => 0.05,
              };
              final heal = math.max(6, (heroMaxHp * healPct).round());
              heroHp = math.min(heroMaxHp, heroHp + heal);
              healTag = ' (+$heal tea heal)';
            }
            heroMsg = isCrit
                ? 'skill crit! starlight burst blasts ${boss.name} for $heroDmg dmg!$healTag'
                : 'skill: starlight burst blasts ${boss.name} for $heroDmg dmg!$healTag';
          case HeroJob.honeyGuardian:
            isCrit = _random.nextInt(100) < totalCrit;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            heroDmg = (baseHit * variance).round();
            if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
            final shieldHealPct = branch == HeroJobBranch.royalPaladin
                ? switch (jobTier) {
                    >= 4 => 0.18,
                    3 => 0.14,
                    _ => 0.10,
                  }
                : 0.10;
            final heal = math.max(8, (heroMaxHp * shieldHealPct).round());
            heroHp = math.min(heroMaxHp, heroHp + heal);
            honeyShieldActive = true;
            heroMsg = 'skill: honey shield (+$heal hp) hits for $heroDmg dmg!';
          case HeroJob.cloverRanger:
            isCrit = true;
            final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
            final volleyMult = branch == HeroJobBranch.windScout
                ? switch (jobTier) {
                    >= 4 => 1.85,
                    3 => 1.60,
                    _ => 1.40,
                  }
                : 1.40;
            heroDmg = (baseHit * variance * volleyMult * critMultiplier).round();
            heroMsg =
                'skill crit! lucky volley strikes ${boss.name} for $heroDmg dmg!';
        }
      } else {
        isCrit = _random.nextInt(100) < totalCrit;
        final baseHit = math.max(8, totalAtk - (boss.def ~/ 2));
        heroDmg = (baseHit * variance).round();
        if (isCrit) heroDmg = (heroDmg * critMultiplier).round();
        var doubleSpark = false;
        final doubleSparkChance =
            jobTier >= 2 && _jobBranch == HeroJobBranch.astralSage
                ? switch (jobTier) {
                    >= 4 => 0.45,
                    3 => 0.35,
                    _ => 0.25,
                  }
                : 0.15;
        if (job == HeroJob.starlightMage &&
            _random.nextDouble() < doubleSparkChance) {
          heroDmg = (heroDmg * 1.35).round();
          doubleSpark = true;
        }
        heroMsg = doubleSpark
            ? 'double spark! you hit ${boss.name} for $heroDmg dmg!'
            : (isCrit
                ? 'crit! you hit ${boss.name} for $heroDmg dmg!'
                : 'you strike ${boss.name} for $heroDmg dmg.');
      }

      // Epic/Legendary Gear Perks: boss slayer, arcane echo, vampiric sip
      final bossDmgMult = 1.0 + equippedPerkBossDmgBonus;
      final skillPerkMult =
          isSkillTurn ? (1.0 + equippedPerkSkillDmgBonus) : 1.0;
      if (bossDmgMult > 1.0 || skillPerkMult > 1.0) {
        heroDmg = (heroDmg * bossDmgMult * skillPerkMult).round();
      }
      if (equippedPerkLifesteal > 0 && heroDmg > 0 && heroHp < heroMaxHp) {
        final drain = math.max(3, (heroDmg * equippedPerkLifesteal).round());
        heroHp = math.min(heroMaxHp, heroHp + drain);
        heroMsg = '$heroMsg (+$drain drain)';
      }

      // Bond Lv. 8 Companion Support: Mochi Heal (+6% HP every 2 turns)
      if (companionSupport == CompanionSupportType.heal &&
          turn.isEven &&
          heroHp < heroMaxHp) {
        final petHeal = math.max(6, (heroMaxHp * 0.06).round());
        heroHp = math.min(heroMaxHp, heroHp + petHeal);
        heroMsg = '$heroMsg (+$petHeal pet heal)';
      }

      bossHp = math.max(0, bossHp - heroDmg);

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: true,
          damage: heroDmg,
          isCrit: isCrit,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: heroMsg,
        ),
      );

      if (bossHp <= 0) break;

      // Boss turn
      final bossBaseHit = math.max(5, boss.atk - (totalDef ~/ 2));
      final bossVar = 0.9 + (_random.nextInt(21) / 100.0);
      var bossDmg = (bossBaseHit * bossVar).round();
      if (honeyShieldActive) {
        bossDmg = math.max(2, (bossDmg * 0.60).round());
      }
      if (companionSupport == CompanionSupportType.guard) {
        bossDmg = math.max(2, (bossDmg * 0.90).round());
      }
      heroHp = math.max(0, heroHp - bossDmg);

      // Honey Guardian passive 4% HP regen while still standing
      var regenNote = '';
      if (job == HeroJob.honeyGuardian && heroHp > 0 && heroHp < heroMaxHp) {
        final regen = math.max(4, (heroMaxHp * 0.04).round());
        heroHp = math.min(heroMaxHp, heroHp + regen);
        regenNote = ' (+$regen regen)';
      }

      // Amber Warden Tier 2/3/4 counter-thorns reflects % of boss damage
      var thornsNote = '';
      if (jobTier >= 2 &&
          _jobBranch == HeroJobBranch.amberWarden &&
          bossDmg > 0 &&
          bossHp > 0) {
        final thornsPct = switch (jobTier) {
          >= 4 => 0.35,
          3 => 0.25,
          _ => 0.15,
        };
        final reflected = math.max(2, (bossDmg * thornsPct).round());
        bossHp = math.max(0, bossHp - reflected);
        thornsNote = ' (thorns -$reflected)';
      }

      logs.add(
        BattleTurnLog(
          turn: turn,
          actorIsHero: false,
          damage: bossDmg,
          isCrit: false,
          heroHpAfter: heroHp,
          bossHpAfter: bossHp,
          message: '${boss.name} counters for $bossDmg dmg.$regenNote$thornsNote',
        ),
      );
    }

    return (
      victory: bossHp <= 0,
      heroMaxHp: heroMaxHp,
      bossInitialHp: effectiveBossInitialHp,
      heroRemainingHp: heroHp,
      bossRemainingHp: bossHp,
      totalDamageDealt: effectiveBossInitialHp - bossHp,
      turns: logs,
    );
  }

  Future<BossBattleResult?> fightBoss(BossDefinition boss) async {
    if (boss.isWeeklyRaid) {
      _syncWeeklyRaidCycle();
      if (_weeklyRaidAttempts >= RpgProvider.maxWeeklyRaidAttempts ||
          _raidKeys <= 0) {
        return null;
      }
      _raidKeys -= 1;
      _weeklyRaidAttempts += 1;
    } else {
      _syncWeeklyDungeonCycle();
      if (_weeklyDungeonAttempts >= RpgProvider.maxWeeklyDungeonAttempts ||
          _dungeonKeys <= 0) {
        return null;
      }
      _dungeonKeys -= 1;
      _weeklyDungeonAttempts += 1;
    }

    final sim = _simulateCombat(
      boss,
      bossInitialHp: boss.isWeeklyRaid
          ? math.min(_weeklyBossHp, boss.maxHp)
          : boss.maxHp,
      applyWeeklyModifier: !boss.isWeeklyRaid,
    );
    final victory = sim.victory;
    final heroMaxHp = sim.heroMaxHp;
    final bossInitialHp = sim.bossInitialHp;
    final heroHp = sim.heroRemainingHp;
    final bossHp = sim.bossRemainingHp;
    final totalDamageDealt = sim.totalDamageDealt;
    final logs = sim.turns;

    var expGained = 0;
    var shardsGained = 0;
    var fertilizerGained = 0;
    var starPrismsGained = 0;
    var jobScrollsGained = 0;
    var dungeonKeysGained = 0;
    var raidKeysGained = 0;
    var flowerTreatsGained = 0;
    var leveledUp = false;
    RpgGear? dropped;

    if (boss.isWeeklyRaid) {
      await incrementBountyProgress(BountyType.challengeRaid);
      if (victory) {
        expGained = boss.rewardExp;
        shardsGained = boss.rewardShards;
        fertilizerGained = 1;
        _weeklyBossDefeats += 1;
        _weeklyRaidClears += 1;
        _weeklyBossHp = boss.maxHp; // Reset HP for next raid challenge
        dropped = _generateRandomGear(
          minRarity: boss.dropMinRarity ?? GearRarity.rare,
          allowedSlots: boss.dropSlots,
        );
        await _insertGearItem(dropped);
        if (_random.nextDouble() < 0.35) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
        if (_random.nextDouble() < 0.20) {
          jobScrollsGained = 1;
          _jobScrolls += 1;
        }
      } else {
        _weeklyBossHp = bossHp;
        expGained = 16;
        shardsGained = 12;
      }
    } else if (victory) {
      _syncWeeklyDungeonCycle();
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      final isAllTimeFirstClear = boss.stage > _highestStage;
      final isWeeklyFirstClear = !_weeklyClearedStages.contains(boss.stage);
      if (isWeeklyFirstClear) {
        _weeklyClearedStages.add(boss.stage);
        _weeklyDungeonStage = _weeklyClearedStages.length;
      }

      // Unique boss key drops (e.g. Slime/Goblin -> dungeon key, Dragon/Seraph -> raid key)
      if (boss.dungeonKeyDropChance > 0 &&
          _dungeonKeys < RpgProvider.maxDungeonKeys &&
          _random.nextDouble() < boss.dungeonKeyDropChance) {
        _dungeonKeys += 1;
        dungeonKeysGained = 1;
      }
      if (boss.raidKeyDropChance > 0 &&
          _raidKeys < RpgProvider.maxRaidKeys &&
          _random.nextDouble() < boss.raidKeyDropChance) {
        _raidKeys += 1;
        raidKeysGained = 1;
      }

      final minDropRarity = boss.dropMinRarity ??
          (isAllTimeFirstClear ? GearRarity.uncommon : null);

      if (isAllTimeFirstClear) {
        _highestStage = boss.stage;
        fertilizerGained = 1;
        dropped = _generateRandomGear(
          minRarity: minDropRarity ?? GearRarity.uncommon,
          allowedSlots: boss.dropSlots,
        );
        await _insertGearItem(dropped);
        if (boss.stage >= 5) {
          starPrismsGained = 1;
          _starPrisms += 1;
        }
      } else {
        final baseGearChance = isWeeklyFirstClear
            ? RpgProvider.weeklyFirstClearGearDropChance
            : RpgProvider.repeatBossGearDropChance;
        final rangerLuckMult =
            jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
                ? switch (jobTier) {
                    >= 4 => 1.50,
                    3 => 1.35,
                    _ => 1.20,
                  }
                : 1.10;
        final gearChance = _heroJob == HeroJob.cloverRanger
            ? (baseGearChance * rangerLuckMult).clamp(0.0, 0.90)
            : baseGearChance;
        if (_random.nextDouble() < gearChance) {
          dropped = _generateRandomGear(
            minRarity: boss.dropMinRarity,
            allowedSlots: boss.dropSlots,
          );
          await _insertGearItem(dropped);
        }

        // Boss-specific specialty bonus loot
        final basePrismChance = switch (boss.stage) {
          >= 5 => 0.24,
          3 => 0.16,
          _ => RpgProvider.bossStarPrismDropChance,
        };
        final prismChance =
            activeWeeklyModifier.type == WeeklyModifierType.eclipseTrial
                ? (basePrismChance * 2.0).clamp(0.0, 0.85)
                : basePrismChance;
        if (_random.nextDouble() < prismChance) {
          starPrismsGained = 1;
          _starPrisms += 1;
        } else if (_random.nextDouble() < RpgProvider.repeatBossBonusItemChance) {
          if (boss.stage == 4) {
            flowerTreatsGained = 1;
            _flowerTreats += 1;
          } else {
            fertilizerGained = 1;
          }
        }
      }
    } else {
      expGained = 10;
      shardsGained = 6;
    }

    if (_heroJob == HeroJob.cloverRanger && shardsGained > 0) {
      final rangerMult =
          jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
              ? switch (jobTier) {
                  >= 4 => 1.50,
                  3 => 1.35,
                  _ => 1.20,
                }
              : 1.10;
      shardsGained =
          math.max(shardsGained + 1, (shardsGained * rangerMult).round());
    }
    if (!boss.isWeeklyRaid &&
        activeWeeklyModifier.type == WeeklyModifierType.honeyBreeze &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.20).round();
    }
    if (activeCompanionSupport == CompanionSupportType.shards &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.15).round();
    }
    if (equippedPerkShardBonus > 0 && shardsGained > 0) {
      shardsGained = (shardsGained * (1.0 + equippedPerkShardBonus)).round();
    }
    leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
    if (victory && equippedCompanion != null) {
      _grantCompanionBondExp(equippedCompanion!.templateId, 10);
    }
    if (victory && !boss.isWeeklyRaid) {
      await incrementBountyProgress(BountyType.winBattle);
    }

    await _savePrefs();
    _notify();

    return BossBattleResult(
      boss: boss,
      victory: victory,
      heroMaxHp: heroMaxHp,
      bossInitialHp: bossInitialHp,
      heroRemainingHp: heroHp,
      bossRemainingHp: bossHp,
      totalDamageDealt: totalDamageDealt,
      turns: logs,
      expGained: expGained,
      shardsGained: shardsGained,
      fertilizerTicketsGained: fertilizerGained,
      starPrismsGained: starPrismsGained,
      jobScrollsGained: jobScrollsGained,
      dungeonKeysGained: dungeonKeysGained,
      raidKeysGained: raidKeysGained,
      flowerTreatsGained: flowerTreatsGained,
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }

  /// Challenges the next floor of the Endless Starlight Tower using 1 daily
  /// and 1 weekly attempt. Resets floor monthly; milestone rewards every 5 floors!
  Future<BossBattleResult?> fightTowerFloor() async {
    _syncTowerCycles();
    if (_towerAttemptsUsed >= RpgProvider.maxDailyTowerAttempts ||
        _towerWeeklyAttemptsUsed >= RpgProvider.maxWeeklyTowerAttempts) {
      return null;
    }
    _towerAttemptsUsed += 1;
    _towerWeeklyAttemptsUsed += 1;

    final floor = _towerFloor + 1;
    final boss = towerBossForFloor(floor);
    final sim = _simulateCombat(
      boss,
      bossInitialHp: boss.maxHp,
      applyWeeklyModifier: true,
    );

    var expGained = 0;
    var shardsGained = 0;
    var starPrismsGained = 0;
    var jobScrollsGained = 0;
    var floorCleared = 0;
    RpgGear? dropped;

    if (sim.victory) {
      _towerFloor = floor;
      floorCleared = floor;
      if (_towerFloor > _towerBestFloor) {
        _towerBestFloor = _towerFloor;
      }
      expGained = boss.rewardExp;
      shardsGained = boss.rewardShards;
      if (floor % 10 == 0) {
        starPrismsGained = 1;
        _starPrisms += 1;
        jobScrollsGained = 1;
        _jobScrolls += 1;
        dropped = _generateRandomGear(minRarity: GearRarity.epic);
        await _insertGearItem(dropped);
      } else if (floor % 5 == 0) {
        starPrismsGained = 1;
        _starPrisms += 1;
        dropped = _generateRandomGear(minRarity: GearRarity.rare);
        await _insertGearItem(dropped);
      }
      if (equippedCompanion != null) {
        _grantCompanionBondExp(equippedCompanion!.templateId, 12);
      }
    } else {
      expGained = 10;
      shardsGained = 6;
    }

    if (_heroJob == HeroJob.cloverRanger && shardsGained > 0) {
      final rangerMult =
          jobTier >= 2 && _jobBranch == HeroJobBranch.treasureHunter
              ? switch (jobTier) {
                  >= 4 => 1.50,
                  3 => 1.35,
                  _ => 1.20,
                }
              : 1.10;
      shardsGained =
          math.max(shardsGained + 1, (shardsGained * rangerMult).round());
    }
    if (activeWeeklyModifier.type == WeeklyModifierType.honeyBreeze &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.20).round();
    }
    if (activeCompanionSupport == CompanionSupportType.shards &&
        shardsGained > 0) {
      shardsGained = (shardsGained * 1.15).round();
    }
    if (equippedPerkShardBonus > 0 && shardsGained > 0) {
      shardsGained = (shardsGained * (1.0 + equippedPerkShardBonus)).round();
    }

    final leveledUp = _grantExp(expGained);
    _starShards += shardsGained;
    await _savePrefs();
    _notify();

    return BossBattleResult(
      boss: boss,
      victory: sim.victory,
      heroMaxHp: sim.heroMaxHp,
      bossInitialHp: sim.bossInitialHp,
      heroRemainingHp: sim.heroRemainingHp,
      bossRemainingHp: sim.bossRemainingHp,
      totalDamageDealt: sim.totalDamageDealt,
      turns: sim.turns,
      expGained: expGained,
      shardsGained: shardsGained,
      fertilizerTicketsGained: 0,
      starPrismsGained: starPrismsGained,
      jobScrollsGained: jobScrollsGained,
      isTowerBattle: true,
      towerFloorCleared: floorCleared,
      droppedGear: dropped,
      leveledUp: leveledUp,
    );
  }
}
