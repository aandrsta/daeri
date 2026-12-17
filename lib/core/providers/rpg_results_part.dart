part of 'rpg_provider.dart';

class RpgRewardResult {
  const RpgRewardResult({
    required this.claimed,
    this.expGained = 0,
    this.shardsGained = 0,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.starPrismsGained = 0,
    this.leveledUp = false,
    this.droppedGear,
  });

  final bool claimed;
  final int expGained;
  final int shardsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int starPrismsGained;
  final bool leveledUp;
  final RpgGear? droppedGear;
}

class BattleTurnLog {
  const BattleTurnLog({
    required this.turn,
    required this.actorIsHero,
    required this.damage,
    required this.isCrit,
    required this.heroHpAfter,
    required this.bossHpAfter,
    required this.message,
  });

  final int turn;
  final bool actorIsHero;
  final int damage;
  final bool isCrit;
  final int heroHpAfter;
  final int bossHpAfter;
  final String message;
}

class BossBattleResult {
  const BossBattleResult({
    required this.boss,
    required this.victory,
    required this.heroMaxHp,
    required this.bossInitialHp,
    required this.heroRemainingHp,
    required this.bossRemainingHp,
    required this.totalDamageDealt,
    required this.turns,
    required this.expGained,
    required this.shardsGained,
    required this.fertilizerTicketsGained,
    this.starPrismsGained = 0,
    this.jobScrollsGained = 0,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.flowerTreatsGained = 0,
    this.isTowerBattle = false,
    this.towerFloorCleared = 0,
    this.droppedGear,
    this.leveledUp = false,
  });

  final BossDefinition boss;
  final bool victory;
  final int heroMaxHp;
  final int bossInitialHp;
  final int heroRemainingHp;
  final int bossRemainingHp;
  final int totalDamageDealt;
  final List<BattleTurnLog> turns;
  final int expGained;
  final int shardsGained;
  final int fertilizerTicketsGained;
  final int starPrismsGained;
  final int jobScrollsGained;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int flowerTreatsGained;
  final bool isTowerBattle;
  final int towerFloorCleared;
  final RpgGear? droppedGear;
  final bool leveledUp;
}

class ShopPurchaseResult {
  const ShopPurchaseResult({
    required this.success,
    required this.message,
    this.droppedGear,
    this.expGained = 0,
    this.leveledUp = false,
    this.dungeonKeysGained = 0,
    this.raidKeysGained = 0,
    this.fertilizerTicketsGained = 0,
    this.starPrismsGained = 0,
    this.jobScrollsGained = 0,
  });

  final bool success;
  final String message;
  final RpgGear? droppedGear;
  final int expGained;
  final bool leveledUp;
  final int dungeonKeysGained;
  final int raidKeysGained;
  final int fertilizerTicketsGained;
  final int starPrismsGained;
  final int jobScrollsGained;
}

class MergeResult {
  const MergeResult({
    required this.success,
    required this.message,
    this.mergedGear,
    this.shardsSpent = 0,
  });

  final bool success;
  final String message;
  final RpgGear? mergedGear;
  final int shardsSpent;
}

class FusionResult {
  const FusionResult({
    required this.success,
    required this.message,
    this.resultGear,
    this.shardsSpent = 0,
    this.prismsSpent = 0,
  });

  final bool success;
  final String message;
  final RpgGear? resultGear;
  final int shardsSpent;
  final int prismsSpent;
}

class JobRollResult {
  const JobRollResult({
    required this.success,
    required this.message,
    this.newJob,
    this.starterWeapon,
    this.unequippedCount = 0,
  });

  final bool success;
  final String message;
  final HeroJob? newJob;
  final RpgGear? starterWeapon;
  final int unequippedCount;
}

typedef LoadGearFn = Future<List<RpgGear>> Function();
typedef InsertGearFn = Future<void> Function(RpgGear gear);
typedef UpdateGearFn = Future<void> Function(RpgGear gear);
typedef DeleteGearFn = Future<void> Function(String id);
typedef HasClaimFn = Future<bool> Function(String claimKey);
typedef InsertClaimFn = Future<void> Function(String claimKey);
