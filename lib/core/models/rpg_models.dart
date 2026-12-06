enum GearSlot {
  weapon,
  armor,
  charm,
  companion;

  String get label => name;

  String get emoji => switch (this) {
        GearSlot.weapon => '⚔️',
        GearSlot.armor => '🛡️',
        GearSlot.charm => '🔮',
        GearSlot.companion => '🐾',
      };

  static GearSlot fromString(String value) => GearSlot.values.firstWhere(
        (s) => s.name == value,
        orElse: () => GearSlot.weapon,
      );
}

enum GearRarity {
  common,
  uncommon,
  rare,
  epic,
  legendary;

  String get label => name;

  double get statMultiplier => switch (this) {
        GearRarity.common => 1.0,
        GearRarity.uncommon => 1.35,
        GearRarity.rare => 1.8,
        GearRarity.epic => 2.4,
        GearRarity.legendary => 3.2,
      };

  int get dismantleBaseShards => switch (this) {
        GearRarity.common => 12,
        GearRarity.uncommon => 24,
        GearRarity.rare => 45,
        GearRarity.epic => 85,
        GearRarity.legendary => 160,
      };

  static GearRarity fromString(String value) => GearRarity.values.firstWhere(
        (r) => r.name == value,
        orElse: () => GearRarity.common,
      );
}

class GearTemplate {
  const GearTemplate({
    required this.templateId,
    required this.name,
    required this.slot,
    required this.emoji,
    required this.baseAtk,
    required this.baseHp,
    required this.baseDef,
    required this.baseCrit,
    this.setId,
  });

  final String templateId;
  final String name;
  final GearSlot slot;
  final String emoji;
  final int baseAtk;
  final int baseHp;
  final int baseDef;
  final int baseCrit;
  final String? setId;
}

const List<GearTemplate> kGearTemplates = [
  // Weapons (dominant ATK & CRIT%)
  GearTemplate(
    templateId: 'matcha_wand',
    name: 'matcha wand',
    slot: GearSlot.weapon,
    emoji: '🪄',
    baseAtk: 10,
    baseHp: 6,
    baseDef: 1,
    baseCrit: 3,
    setId: 'matcha',
  ),
  GearTemplate(
    templateId: 'pastel_parasol',
    name: 'pastel parasol',
    slot: GearSlot.weapon,
    emoji: '☂️',
    baseAtk: 9,
    baseHp: 10,
    baseDef: 2,
    baseCrit: 2,
    setId: 'cloud',
  ),
  GearTemplate(
    templateId: 'starlight_staff',
    name: 'starlight staff',
    slot: GearSlot.weapon,
    emoji: '🌟',
    baseAtk: 12,
    baseHp: 4,
    baseDef: 1,
    baseCrit: 4,
    setId: 'starlight',
  ),
  GearTemplate(
    templateId: 'sakura_katana',
    name: 'sakura katana',
    slot: GearSlot.weapon,
    emoji: '⚔️',
    baseAtk: 13,
    baseHp: 4,
    baseDef: 1,
    baseCrit: 5,
    setId: 'sakura',
  ),
  GearTemplate(
    templateId: 'honeycomb_bow',
    name: 'honeycomb bow',
    slot: GearSlot.weapon,
    emoji: '🏹',
    baseAtk: 11,
    baseHp: 6,
    baseDef: 1,
    baseCrit: 5,
  ),
  GearTemplate(
    templateId: 'lavender_lantern',
    name: 'lavender lantern',
    slot: GearSlot.weapon,
    emoji: '🏮',
    baseAtk: 10,
    baseHp: 12,
    baseDef: 3,
    baseCrit: 2,
  ),
  GearTemplate(
    templateId: 'crystal_dagger',
    name: 'crystal dagger',
    slot: GearSlot.weapon,
    emoji: '🗡️',
    baseAtk: 11,
    baseHp: 5,
    baseDef: 1,
    baseCrit: 6,
  ),

  // Armor (dominant HP & DEF)
  GearTemplate(
    templateId: 'cozy_cardigan',
    name: 'cozy cardigan',
    slot: GearSlot.armor,
    emoji: '🧶',
    baseAtk: 1,
    baseHp: 32,
    baseDef: 7,
    baseCrit: 0,
  ),
  GearTemplate(
    templateId: 'cloud_cloak',
    name: 'cloud cloak',
    slot: GearSlot.armor,
    emoji: '☁️',
    baseAtk: 2,
    baseHp: 28,
    baseDef: 8,
    baseCrit: 1,
    setId: 'cloud',
  ),
  GearTemplate(
    templateId: 'ribbon_robe',
    name: 'ribbon robe',
    slot: GearSlot.armor,
    emoji: '🎀',
    baseAtk: 2,
    baseHp: 35,
    baseDef: 6,
    baseCrit: 1,
    setId: 'sakura',
  ),
  GearTemplate(
    templateId: 'starlight_hoodie',
    name: 'starlight hoodie',
    slot: GearSlot.armor,
    emoji: '🧥',
    baseAtk: 3,
    baseHp: 30,
    baseDef: 7,
    baseCrit: 2,
    setId: 'starlight',
  ),
  GearTemplate(
    templateId: 'matcha_kimono',
    name: 'matcha kimono',
    slot: GearSlot.armor,
    emoji: '👘',
    baseAtk: 2,
    baseHp: 36,
    baseDef: 7,
    baseCrit: 1,
    setId: 'matcha',
  ),
  GearTemplate(
    templateId: 'petal_mantle',
    name: 'petal mantle',
    slot: GearSlot.armor,
    emoji: '🌷',
    baseAtk: 3,
    baseHp: 29,
    baseDef: 8,
    baseCrit: 2,
    setId: 'sakura',
  ),
  GearTemplate(
    templateId: 'velvet_cape',
    name: 'velvet cape',
    slot: GearSlot.armor,
    emoji: '🧣',
    baseAtk: 4,
    baseHp: 31,
    baseDef: 6,
    baseCrit: 2,
  ),

  // Charms (balanced ATK / HP / CRIT%)
  GearTemplate(
    templateId: 'boba_charm',
    name: 'boba charm',
    slot: GearSlot.charm,
    emoji: '🧋',
    baseAtk: 6,
    baseHp: 18,
    baseDef: 3,
    baseCrit: 2,
    setId: 'matcha',
  ),
  GearTemplate(
    templateId: 'sakura_pendant',
    name: 'sakura pendant',
    slot: GearSlot.charm,
    emoji: '🌸',
    baseAtk: 5,
    baseHp: 16,
    baseDef: 4,
    baseCrit: 3,
    setId: 'sakura',
  ),
  GearTemplate(
    templateId: 'moon_crystal',
    name: 'moon crystal',
    slot: GearSlot.charm,
    emoji: '🔮',
    baseAtk: 7,
    baseHp: 14,
    baseDef: 3,
    baseCrit: 3,
    setId: 'starlight',
  ),
  GearTemplate(
    templateId: 'lucky_clover',
    name: 'lucky clover',
    slot: GearSlot.charm,
    emoji: '🍀',
    baseAtk: 5,
    baseHp: 16,
    baseDef: 3,
    baseCrit: 5,
    setId: 'matcha',
  ),
  GearTemplate(
    templateId: 'starlight_bell',
    name: 'starlight bell',
    slot: GearSlot.charm,
    emoji: '🔔',
    baseAtk: 6,
    baseHp: 19,
    baseDef: 4,
    baseCrit: 2,
    setId: 'starlight',
  ),
  GearTemplate(
    templateId: 'aurora_brooch',
    name: 'aurora brooch',
    slot: GearSlot.charm,
    emoji: '💎',
    baseAtk: 7,
    baseHp: 15,
    baseDef: 4,
    baseCrit: 3,
  ),
  GearTemplate(
    templateId: 'paper_crane',
    name: 'paper crane',
    slot: GearSlot.charm,
    emoji: '🕊️',
    baseAtk: 6,
    baseHp: 20,
    baseDef: 3,
    baseCrit: 3,
  ),

  // Companions (flower/animal themed stat bonus)
  GearTemplate(
    templateId: 'mochi_bunny',
    name: 'mochi bunny',
    slot: GearSlot.companion,
    emoji: '🐰',
    baseAtk: 5,
    baseHp: 20,
    baseDef: 4,
    baseCrit: 2,
  ),
  GearTemplate(
    templateId: 'sleepy_kitten',
    name: 'sleepy kitten',
    slot: GearSlot.companion,
    emoji: '🐱',
    baseAtk: 6,
    baseHp: 16,
    baseDef: 3,
    baseCrit: 3,
  ),
  GearTemplate(
    templateId: 'sprout_spirit',
    name: 'sprout spirit',
    slot: GearSlot.companion,
    emoji: '🌱',
    baseAtk: 4,
    baseHp: 24,
    baseDef: 5,
    baseCrit: 2,
    setId: 'matcha',
  ),
  GearTemplate(
    templateId: 'cloud_puppy',
    name: 'cloud puppy',
    slot: GearSlot.companion,
    emoji: '🐶',
    baseAtk: 6,
    baseHp: 22,
    baseDef: 4,
    baseCrit: 2,
    setId: 'cloud',
  ),
  GearTemplate(
    templateId: 'teacup_fox',
    name: 'teacup fox',
    slot: GearSlot.companion,
    emoji: '🦊',
    baseAtk: 7,
    baseHp: 17,
    baseDef: 3,
    baseCrit: 4,
    setId: 'sakura',
  ),
  GearTemplate(
    templateId: 'star_owl',
    name: 'star owl',
    slot: GearSlot.companion,
    emoji: '🦉',
    baseAtk: 6,
    baseHp: 18,
    baseDef: 5,
    baseCrit: 3,
    setId: 'starlight',
  ),
  GearTemplate(
    templateId: 'strawberry_frog',
    name: 'strawberry frog',
    slot: GearSlot.companion,
    emoji: '🐸',
    baseAtk: 5,
    baseHp: 25,
    baseDef: 5,
    baseCrit: 2,
  ),
];

GearTemplate? findGearTemplate(String templateId) {
  for (final t in kGearTemplates) {
    if (t.templateId == templateId) return t;
  }
  return null;
}

class RpgGear {
  const RpgGear({
    required this.id,
    required this.templateId,
    required this.name,
    required this.slot,
    required this.rarity,
    this.level = 1,
    required this.atk,
    required this.hp,
    required this.def,
    required this.crit,
    this.isEquipped = false,
    required this.obtainedAt,
  });

  static const int maxLevel = 10;

  final String id;
  final String templateId;
  final String name;
  final GearSlot slot;
  final GearRarity rarity;
  final int level;
  final int atk;
  final int hp;
  final int def;
  final int crit;
  final bool isEquipped;
  final DateTime obtainedAt;

  String get emoji => findGearTemplate(templateId)?.emoji ?? slot.emoji;

  String? get setId => findGearTemplate(templateId)?.setId;

  int get upgradeCostShards => 15 * level;

  int get dismantleRewardShards =>
      rarity.dismantleBaseShards + ((level - 1) * 6);

  int get powerScore =>
      ((atk * 2.5) + (hp * 0.35) + (def * 2.0) + (crit * 2.5)).round();

  String get summaryBonus {
    final parts = <String>[];
    if (atk > 0) parts.add('+$atk atk');
    if (hp > 0) parts.add('+$hp hp');
    if (def > 0) parts.add('+$def def');
    if (crit > 0) parts.add('+$crit% crit');
    return parts.join(' · ');
  }

  RpgGear copyWith({
    int? level,
    int? atk,
    int? hp,
    int? def,
    int? crit,
    bool? isEquipped,
  }) =>
      RpgGear(
        id: id,
        templateId: templateId,
        name: name,
        slot: slot,
        rarity: rarity,
        level: level ?? this.level,
        atk: atk ?? this.atk,
        hp: hp ?? this.hp,
        def: def ?? this.def,
        crit: crit ?? this.crit,
        isEquipped: isEquipped ?? this.isEquipped,
        obtainedAt: obtainedAt,
      );

  factory RpgGear.fromMap(Map<String, dynamic> map) => RpgGear(
        id: map['id'] as String,
        templateId: map['template_id'] as String,
        name: map['name'] as String,
        slot: GearSlot.fromString(map['slot'] as String),
        rarity: GearRarity.fromString(map['rarity'] as String),
        level: map['level'] as int? ?? 1,
        atk: map['atk'] as int? ?? 0,
        hp: map['hp'] as int? ?? 0,
        def: map['def'] as int? ?? 0,
        crit: map['crit'] as int? ?? 0,
        isEquipped: (map['is_equipped'] as int? ?? 0) == 1,
        obtainedAt: DateTime.fromMillisecondsSinceEpoch(
          map['obtained_at'] as int,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'template_id': templateId,
        'name': name,
        'slot': slot.name,
        'rarity': rarity.name,
        'level': level,
        'atk': atk,
        'hp': hp,
        'def': def,
        'crit': crit,
        'is_equipped': isEquipped ? 1 : 0,
        'obtained_at': obtainedAt.millisecondsSinceEpoch,
      };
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
}

const List<BossDefinition> kDungeonBosses = [
  BossDefinition(
    id: 'sleepy_slime',
    stage: 1,
    name: 'sleepy slime',
    emoji: '😴',
    recommendedPower: 120,
    maxHp: 155,
    atk: 11,
    def: 2,
    rewardExp: 35,
    rewardShards: 25,
  ),
  BossDefinition(
    id: 'deadline_goblin',
    stage: 2,
    name: 'deadline goblin',
    emoji: '👺',
    recommendedPower: 260,
    maxHp: 340,
    atk: 24,
    def: 6,
    rewardExp: 65,
    rewardShards: 45,
  ),
  BossDefinition(
    id: 'midnight_overthinker',
    stage: 3,
    name: 'midnight overthinker',
    emoji: '🌀',
    recommendedPower: 480,
    maxHp: 650,
    atk: 42,
    def: 12,
    rewardExp: 110,
    rewardShards: 80,
  ),
  BossDefinition(
    id: 'burnout_dragon',
    stage: 4,
    name: 'burnout dragon',
    emoji: '🐉',
    recommendedPower: 800,
    maxHp: 1150,
    atk: 68,
    def: 20,
    rewardExp: 180,
    rewardShards: 140,
  ),
];

const BossDefinition kWeeklyRaidBoss = BossDefinition(
  id: 'weekly_chaos_insomnia',
  stage: 5,
  name: 'chaos insomnia lord',
  emoji: '🌙',
  recommendedPower: 600,
  maxHp: 2200,
  atk: 52,
  def: 14,
  rewardExp: 220,
  rewardShards: 180,
  isWeeklyRaid: true,
);

enum ShopItemType {
  mysteryGearBox,
  royalStarChest,
  weaponCrate,
  armorCrate,
  dungeonKey,
  raidKey,
  fertilizerTicket,
  expPotion,
}

class ShopItemDefinition {
  const ShopItemDefinition({
    required this.type,
    required this.name,
    required this.description,
    required this.costShards,
    required this.emoji,
  });

  final ShopItemType type;
  final String name;
  final String description;
  final int costShards;
  final String emoji;
}

const List<ShopItemDefinition> kShopItems = [
  ShopItemDefinition(
    type: ShopItemType.mysteryGearBox,
    name: 'mystery gear box',
    description: '1 random gear (min. uncommon, higher rare/epic odds)',
    costShards: 40,
    emoji: '🎁',
  ),
  ShopItemDefinition(
    type: ShopItemType.royalStarChest,
    name: 'royal star chest',
    description: '1 random gear (min. rare, high epic/legendary odds)',
    costShards: 120,
    emoji: '👑',
  ),
  ShopItemDefinition(
    type: ShopItemType.weaponCrate,
    name: 'weapon crate',
    description: '1 guaranteed weapon (min. uncommon)',
    costShards: 55,
    emoji: '⚔️',
  ),
  ShopItemDefinition(
    type: ShopItemType.armorCrate,
    name: 'armor crate',
    description: '1 guaranteed armor (min. uncommon)',
    costShards: 55,
    emoji: '🛡️',
  ),
  ShopItemDefinition(
    type: ShopItemType.dungeonKey,
    name: 'dungeon key',
    description: '+1 dungeon key (max 20) to enter dungeon stages',
    costShards: 12,
    emoji: '🔑',
  ),
  ShopItemDefinition(
    type: ShopItemType.raidKey,
    name: 'raid key',
    description: '+1 raid key (max 10) to challenge weekly raid boss',
    costShards: 45,
    emoji: '🗝️',
  ),
  ShopItemDefinition(
    type: ShopItemType.fertilizerTicket,
    name: 'garden fertilizer',
    description: '+1 fertilizer ticket to boost plant growth in garden',
    costShards: 35,
    emoji: '🎟️',
  ),
  ShopItemDefinition(
    type: ShopItemType.expPotion,
    name: 'exp starlight potion',
    description: 'grants +60 exp immediately to your hero',
    costShards: 30,
    emoji: '🧪',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// Gear Set Bonuses
// ─────────────────────────────────────────────────────────────────────────────
class GearSetDefinition {
  const GearSetDefinition({
    required this.id,
    required this.name,
    required this.twoPieceAtk,
    required this.twoPieceHp,
    required this.twoPieceDef,
    required this.twoPieceCrit,
    required this.threePieceAtk,
    required this.threePieceHp,
    required this.threePieceDef,
    required this.threePieceCrit,
  });

  final String id;
  final String name;
  final int twoPieceAtk;
  final int twoPieceHp;
  final int twoPieceDef;
  final int twoPieceCrit;
  final int threePieceAtk;
  final int threePieceHp;
  final int threePieceDef;
  final int threePieceCrit;
}

const List<GearSetDefinition> kGearSets = [
  GearSetDefinition(
    id: 'sakura',
    name: 'sakura set',
    twoPieceAtk: 8,
    twoPieceHp: 0,
    twoPieceDef: 0,
    twoPieceCrit: 4,
    threePieceAtk: 16,
    threePieceHp: 20,
    threePieceDef: 0,
    threePieceCrit: 8,
  ),
  GearSetDefinition(
    id: 'matcha',
    name: 'matcha set',
    twoPieceAtk: 0,
    twoPieceHp: 45,
    twoPieceDef: 6,
    twoPieceCrit: 0,
    threePieceAtk: 6,
    threePieceHp: 95,
    threePieceDef: 14,
    threePieceCrit: 0,
  ),
  GearSetDefinition(
    id: 'starlight',
    name: 'starlight set',
    twoPieceAtk: 10,
    twoPieceHp: 0,
    twoPieceDef: 4,
    twoPieceCrit: 5,
    threePieceAtk: 20,
    threePieceHp: 25,
    threePieceDef: 8,
    threePieceCrit: 10,
  ),
  GearSetDefinition(
    id: 'cloud',
    name: 'cloud set',
    twoPieceAtk: 4,
    twoPieceHp: 35,
    twoPieceDef: 8,
    twoPieceCrit: 2,
    threePieceAtk: 10,
    threePieceHp: 80,
    threePieceDef: 16,
    threePieceCrit: 4,
  ),
];

GearSetDefinition? findGearSet(String? setId) {
  if (setId == null) return null;
  for (final s in kGearSets) {
    if (s.id == setId) return s;
  }
  return null;
}

class ActiveGearSetBonus {
  const ActiveGearSetBonus({
    required this.setDef,
    required this.equippedCount,
    required this.atkBonus,
    required this.hpBonus,
    required this.defBonus,
    required this.critBonus,
  });

  final GearSetDefinition setDef;
  final int equippedCount;
  final int atkBonus;
  final int hpBonus;
  final int defBonus;
  final int critBonus;

  String get summary {
    final parts = <String>[];
    if (atkBonus > 0) parts.add('+$atkBonus atk');
    if (hpBonus > 0) parts.add('+$hpBonus hp');
    if (defBonus > 0) parts.add('+$defBonus def');
    if (critBonus > 0) parts.add('+$critBonus% crit');
    return parts.join(' · ');
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Daily Bounty Board
// ─────────────────────────────────────────────────────────────────────────────
enum BountyType {
  journalEntry,
  completeTodo,
  completeHabit,
  logMood,
  waterPlant,
  winBattle,
  focusSession,
}

class DailyBounty {
  const DailyBounty({
    required this.id,
    required this.title,
    required this.type,
    required this.target,
    required this.progress,
    required this.rewardExp,
    required this.rewardShards,
    required this.claimed,
  });

  final String id;
  final String title;
  final BountyType type;
  final int target;
  final int progress;
  final int rewardExp;
  final int rewardShards;
  final bool claimed;

  bool get isCompleted => progress >= target;
  bool get canClaim => isCompleted && !claimed;

  DailyBounty copyWith({int? progress, bool? claimed}) => DailyBounty(
        id: id,
        title: title,
        type: type,
        target: target,
        progress: progress ?? this.progress,
        rewardExp: rewardExp,
        rewardShards: rewardShards,
        claimed: claimed ?? this.claimed,
      );
}
