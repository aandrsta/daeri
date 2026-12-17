part of 'rpg_models.dart';

enum BossThreatTier {
  easy,
  fair,
  hard,
  deadly,
  impossible;

  String get label => name;

  double get rewardMultiplier => switch (this) {
        BossThreatTier.easy => 0.90,
        BossThreatTier.fair => 1.05,
        BossThreatTier.hard => 1.30,
        BossThreatTier.deadly => 1.65,
        BossThreatTier.impossible => 2.25,
      };

  static BossThreatTier fromMultiplier(double mult) {
    if (mult < 0.88) return BossThreatTier.easy;
    if (mult < 1.15) return BossThreatTier.fair;
    if (mult < 1.52) return BossThreatTier.hard;
    if (mult < 2.05) return BossThreatTier.deadly;
    return BossThreatTier.impossible;
  }
}

class BossDefinition {
  const BossDefinition({
    required this.id,
    required this.stage,
    required this.name,
    required this.emoji,
    required this.recommendedPower,
    required this.maxHp,
    required this.atk,
    required this.def,
    required this.rewardExp,
    required this.rewardShards,
    this.isWeeklyRaid = false,
    this.isTowerBoss = false,
    this.codexId,
    this.dropSlots = const [],
    this.dropMinRarity,
    this.dungeonKeyDropChance = 0.0,
    this.raidKeyDropChance = 0.0,
    this.dropPreview = '',
    this.threatTier,
    this.powerMultiplier = 1.0,
  });

  final String id;
  final int stage;
  final String name;
  final String emoji;
  final int recommendedPower;
  final int maxHp;
  final int atk;
  final int def;
  final int rewardExp;
  final int rewardShards;
  final bool isWeeklyRaid;
  final bool isTowerBoss;
  final String? codexId;

  String get effectiveCodexId => codexId ?? id;

  /// Restricts gear drops from this boss to specific slots. Empty means any slot.
  final List<GearSlot> dropSlots;

  /// Optional minimum rarity floor for gear dropped by this boss.
  final GearRarity? dropMinRarity;

  /// Bonus chance to drop +1 dungeon key on victory.
  final double dungeonKeyDropChance;

  /// Bonus chance to drop +1 raid key on victory.
  final double raidKeyDropChance;

  /// Short lowercase loot summary shown on boss cards.
  final String dropPreview;

  /// Optional weekly dynamic threat tier relative to the weekly hero power snapshot.
  final BossThreatTier? threatTier;

  /// Multiplier rolled against the weekly hero power snapshot (`1.0` when static).
  final double powerMultiplier;

  /// Returns a dynamically scaled copy of this boss calibrated to [targetPower].
  BossDefinition scaleToPower({
    required int targetPower,
    required BossThreatTier tier,
    required double multiplier,
  }) {
    final safeTarget = math.max(isWeeklyRaid ? 220 : 75, targetPower);
    final baseRec = math.max(1, recommendedPower);

    final int scaledHp;
    final int scaledAtk;
    final int scaledDef;

    if (isWeeklyRaid) {
      scaledHp = math.max(800, (safeTarget * 3.45).round());
      scaledAtk = math.max(24, (safeTarget * 0.084).round());
      scaledDef = math.max(6, (safeTarget * 0.023).round());
    } else {
      final hpRatio = (maxHp / baseRec).clamp(1.22, 1.58);
      final atkRatio = (atk / baseRec).clamp(0.076, 0.098);
      final defRatio = (def / baseRec).clamp(0.017, 0.028);
      scaledHp = math.max(95, (safeTarget * hpRatio).round());
      scaledAtk = math.max(8, (safeTarget * atkRatio).round());
      scaledDef = math.max(2, (safeTarget * defRatio).round());
    }

    final powerScale =
        math.max(0.85, math.pow(safeTarget / baseRec, 0.45).toDouble());
    final scaledExp =
        math.max(25, (rewardExp * powerScale * tier.rewardMultiplier).round());
    final scaledShards = math.max(
      20,
      (rewardShards * powerScale * tier.rewardMultiplier).round(),
    );

    return BossDefinition(
      id: id,
      stage: stage,
      name: name,
      emoji: emoji,
      recommendedPower: safeTarget,
      maxHp: scaledHp,
      atk: scaledAtk,
      def: scaledDef,
      rewardExp: scaledExp,
      rewardShards: scaledShards,
      isWeeklyRaid: isWeeklyRaid,
      isTowerBoss: isTowerBoss,
      codexId: codexId,
      dropSlots: dropSlots,
      dropMinRarity: dropMinRarity,
      dungeonKeyDropChance: dungeonKeyDropChance,
      raidKeyDropChance: raidKeyDropChance,
      dropPreview: dropPreview,
      threatTier: tier,
      powerMultiplier: multiplier,
    );
  }
}

const List<BossDefinition> kDungeonBosses = [
  BossDefinition(
    id: 'sleepy_slime',
    stage: 1,
    name: 'sleepy slime',
    emoji: '😴',
    recommendedPower: 115,
    maxHp: 150,
    atk: 11,
    def: 2,
    rewardExp: 35,
    rewardShards: 28,
    dropSlots: [GearSlot.armor],
    dungeonKeyDropChance: 0.25,
    dropPreview: 'shards · key · armor',
  ),
  BossDefinition(
    id: 'deadline_goblin',
    stage: 2,
    name: 'deadline goblin',
    emoji: '👺',
    recommendedPower: 250,
    maxHp: 325,
    atk: 23,
    def: 6,
    rewardExp: 65,
    rewardShards: 48,
    dropSlots: [GearSlot.weapon],
    dungeonKeyDropChance: 0.22,
    dropPreview: 'shards · key · weapon',
  ),
  BossDefinition(
    id: 'midnight_overthinker',
    stage: 3,
    name: 'midnight overthinker',
    emoji: '🌀',
    recommendedPower: 450,
    maxHp: 610,
    atk: 39,
    def: 11,
    rewardExp: 115,
    rewardShards: 85,
    dropSlots: [GearSlot.charm],
    dropPreview: 'shards · prism · charm',
  ),
  BossDefinition(
    id: 'burnout_dragon',
    stage: 4,
    name: 'burnout dragon',
    emoji: '🐉',
    recommendedPower: 740,
    maxHp: 1050,
    atk: 62,
    def: 18,
    rewardExp: 185,
    rewardShards: 145,
    dropSlots: [GearSlot.companion],
    raidKeyDropChance: 0.16,
    dropPreview: 'shards · raid key · companion',
  ),
  BossDefinition(
    id: 'eclipse_seraph',
    stage: 5,
    name: 'eclipse seraph',
    emoji: '🪽',
    recommendedPower: 1120,
    maxHp: 1700,
    atk: 86,
    def: 28,
    rewardExp: 290,
    rewardShards: 230,
    dropSlots: [GearSlot.weapon, GearSlot.armor],
    dropMinRarity: GearRarity.uncommon,
    raidKeyDropChance: 0.22,
    dropPreview: 'shards · prism · raid key · rare+ gear',
  ),
];

const BossDefinition kWeeklyRaidBoss = BossDefinition(
  id: 'weekly_chaos_insomnia',
  stage: 6,
  name: 'chaos insomnia lord',
  emoji: '🌙',
  recommendedPower: 580,
  maxHp: 2000,
  atk: 48,
  def: 13,
  rewardExp: 240,
  rewardShards: 195,
  isWeeklyRaid: true,
  dropMinRarity: GearRarity.rare,
  dropPreview: 'shards · prism · scroll · rare+ gear',
);


enum WeeklyModifierType {
  blossomSurge,
  arcaneWeek,
  eclipseTrial,
  honeyBreeze,
}

class WeeklyModifierDefinition {
  const WeeklyModifierDefinition({
    required this.type,
    required this.name,
    required this.description,
  });

  final WeeklyModifierType type;
  final String name;
  final String description;
}

const List<WeeklyModifierDefinition> kWeeklyModifiers = [
  WeeklyModifierDefinition(
    type: WeeklyModifierType.blossomSurge,
    name: 'blossom surge',
    description: '+20% crit damage in dungeon & starlight tower',
  ),
  WeeklyModifierDefinition(
    type: WeeklyModifierType.arcaneWeek,
    name: 'arcane week',
    description: 'job signature skill triggers every 2 turns instead of 3',
  ),
  WeeklyModifierDefinition(
    type: WeeklyModifierType.eclipseTrial,
    name: 'eclipse trial',
    description: '+10% boss hp · 2x star prism drop chance',
  ),
  WeeklyModifierDefinition(
    type: WeeklyModifierType.honeyBreeze,
    name: 'honey breeze',
    description: '+15% hero max hp & +20% bonus shards in battle',
  ),
];

/// Deterministic weekly modifier rotating every Monday.
WeeklyModifierDefinition weeklyModifierForDate(DateTime date) {
  final utcDay = DateTime.utc(date.year, date.month, date.day);
  // Jan 1, 1970 was Thursday (+3 aligns Monday as week boundary)
  final weekIndex = (utcDay.millisecondsSinceEpoch ~/ 86400000 + 3) ~/ 7;
  return kWeeklyModifiers[weekIndex.abs() % kWeeklyModifiers.length];
}

/// Generates a scaling boss definition for Endless Starlight Tower floor `1..∞`.
/// Every 10th floor (10, 20, 30, ...) is a special Tower Boss Floor with
/// guaranteed minimum Epic gear drop and dedicated Codex tracking.
BossDefinition towerBossForFloor(int floor) {
  final safeFloor = floor < 1 ? 1 : floor;
  final isTowerBoss = safeFloor % 10 == 0;
  final isMilestone = safeFloor % 5 == 0;
  final tier = (safeFloor - 1) ~/ kDungeonBosses.length;
  final scale = 1.0 + ((safeFloor - 1) * 0.24) + (tier * 0.45);
  final bossBoost = isTowerBoss ? 1.28 : (isMilestone ? 1.15 : 1.0);

  if (isTowerBoss) {
    final cycle = ((safeFloor ~/ 10) - 1) % 3;
    final (spriteId, codexId, title, emoji) = switch (cycle) {
      0 => ('eclipse_seraph', 'tower_starlight_seraph', 'starlight seraph', '🪽'),
      1 => ('burnout_dragon', 'tower_astral_dragon', 'astral dragon', '🐉'),
      _ => (
          'weekly_chaos_insomnia',
          'tower_eclipse_sovereign',
          'eclipse sovereign',
          '🌙',
        ),
    };
    return BossDefinition(
      id: spriteId,
      codexId: codexId,
      stage: safeFloor,
      name: 'f$safeFloor boss $title',
      emoji: emoji,
      recommendedPower: (115 * scale * bossBoost).round(),
      maxHp: (160 * scale * bossBoost).round(),
      atk: (11 * (1.0 + (safeFloor - 1) * 0.20) * bossBoost).round(),
      def: (3 + (safeFloor * 1.9)).round(),
      rewardExp: 45 + (safeFloor * 12) + 55,
      rewardShards: 35 + (safeFloor * 9) + 50,
      isTowerBoss: true,
      dropMinRarity: GearRarity.epic,
      dropPreview: 'shards · prism · scroll · guaranteed epic+ gear',
    );
  }

  final base = kDungeonBosses[(safeFloor - 1) % kDungeonBosses.length];
  return BossDefinition(
    id: base.id,
    stage: safeFloor,
    name: isMilestone
        ? 'f$safeFloor warden ${base.name}'
        : 'f$safeFloor ${base.name}',
    emoji: base.emoji,
    recommendedPower: (110 * scale * bossBoost).round(),
    maxHp: (150 * scale * bossBoost).round(),
    atk: (11 * (1.0 + (safeFloor - 1) * 0.20) * bossBoost).round(),
    def: (2 + (safeFloor * 1.8)).round(),
    rewardExp: (30 + (safeFloor * 10) + (isMilestone ? 35 : 0)),
    rewardShards: (22 + (safeFloor * 7) + (isMilestone ? 30 : 0)),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Companion Expeditions (AFK Dispatch for Unequipped Companions)
// ─────────────────────────────────────────────────────────────────────────────
