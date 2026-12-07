enum HeroJob {
  petalBlade,
  starlightMage,
  honeyGuardian,
  cloverRanger;

  String get label => switch (this) {
        HeroJob.petalBlade => 'petal blade',
        HeroJob.starlightMage => 'starlight mage',
        HeroJob.honeyGuardian => 'honey guardian',
        HeroJob.cloverRanger => 'clover ranger',
      };

  String get role => switch (this) {
        HeroJob.petalBlade => 'swordsman',
        HeroJob.starlightMage => 'caster',
        HeroJob.honeyGuardian => 'paladin',
        HeroJob.cloverRanger => 'ranger',
      };

  String get passiveSummary => switch (this) {
        HeroJob.petalBlade => '+12% base atk · +10% crit dmg',
        HeroJob.starlightMage => '+15% base atk · 15% double spark',
        HeroJob.honeyGuardian => '+20% base hp · +18% def · 4% regen/turn',
        HeroJob.cloverRanger => '+8% crit chance · +10% shards & drop luck',
      };

  String get skillName => switch (this) {
        HeroJob.petalBlade => 'petal flurry',
        HeroJob.starlightMage => 'starlight burst',
        HeroJob.honeyGuardian => 'honey shield',
        HeroJob.cloverRanger => 'lucky volley',
      };

  String get skillDescription => switch (this) {
        HeroJob.petalBlade => 'turn 3: 1.45x slash with +25% crit chance',
        HeroJob.starlightMage => 'turn 3: 1.55x arcane blast ignoring boss def',
        HeroJob.honeyGuardian => 'turn 3: heal 10% hp & cut boss dmg by 40%',
        HeroJob.cloverRanger => 'turn 3: 1.40x guaranteed critical volley',
      };

  String get starterWeaponId => switch (this) {
        HeroJob.petalBlade => 'sakura_katana',
        HeroJob.starlightMage => 'starlight_staff',
        HeroJob.honeyGuardian => 'honey_dipper_mace',
        HeroJob.cloverRanger => 'honeycomb_bow',
      };

  static HeroJob? tryFromString(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final job in HeroJob.values) {
      if (job.name == value) return job;
    }
    return null;
  }
}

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
    this.allowedJobs = const [],
    this.isFusionExclusive = false,
    this.lore = '',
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

  /// Empty list means universal (equippable by all jobs, e.g. charms & companions).
  final List<HeroJob> allowedJobs;
  final bool isFusionExclusive;
  final String lore;

  bool isCompatibleWith(HeroJob? job) =>
      job == null || allowedJobs.isEmpty || allowedJobs.contains(job);

  String get allowedJobsLabel => allowedJobs.isEmpty
      ? 'all jobs'
      : allowedJobs.map((j) => j.label).join(' / ');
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
    allowedJobs: [HeroJob.starlightMage],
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
    allowedJobs: [HeroJob.honeyGuardian, HeroJob.cloverRanger],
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
    allowedJobs: [HeroJob.starlightMage],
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
    allowedJobs: [HeroJob.petalBlade],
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
    allowedJobs: [HeroJob.cloverRanger],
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
    allowedJobs: [HeroJob.starlightMage, HeroJob.honeyGuardian],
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
    allowedJobs: [HeroJob.petalBlade, HeroJob.cloverRanger],
  ),
  GearTemplate(
    templateId: 'crescent_scythe',
    name: 'crescent scythe',
    slot: GearSlot.weapon,
    emoji: '🌙',
    baseAtk: 14,
    baseHp: 5,
    baseDef: 1,
    baseCrit: 6,
    setId: 'lunar',
    allowedJobs: [HeroJob.petalBlade, HeroJob.starlightMage],
    lore: 'curved silver blade forged under a quiet eclipse.',
  ),
  GearTemplate(
    templateId: 'honey_dipper_mace',
    name: 'honey dipper mace',
    slot: GearSlot.weapon,
    emoji: '🍯',
    baseAtk: 10,
    baseHp: 16,
    baseDef: 4,
    baseCrit: 2,
    setId: 'honey',
    allowedJobs: [HeroJob.honeyGuardian],
    lore: 'sturdy golden dipper sweetening every heavy strike.',
  ),
  // Fusion-Exclusive Weapons
  GearTemplate(
    templateId: 'celestial_tea_scepter',
    name: 'celestial tea scepter',
    slot: GearSlot.weapon,
    emoji: '🪄',
    baseAtk: 17,
    baseHp: 14,
    baseDef: 3,
    baseCrit: 7,
    setId: 'starlight',
    allowedJobs: [HeroJob.starlightMage],
    isFusionExclusive: true,
    lore: 'fused from matcha wand & starlight staff; brews starlit magic.',
  ),
  GearTemplate(
    templateId: 'prism_petal_blade',
    name: 'prism petal blade',
    slot: GearSlot.weapon,
    emoji: '⚔️',
    baseAtk: 18,
    baseHp: 10,
    baseDef: 2,
    baseCrit: 9,
    setId: 'sakura',
    allowedJobs: [HeroJob.petalBlade, HeroJob.cloverRanger],
    isFusionExclusive: true,
    lore: 'fused from sakura katana & crystal dagger; cuts with prism petals.',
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
    allowedJobs: [HeroJob.honeyGuardian, HeroJob.starlightMage],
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
    allowedJobs: [HeroJob.honeyGuardian, HeroJob.cloverRanger],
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
    allowedJobs: [HeroJob.petalBlade, HeroJob.starlightMage],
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
    allowedJobs: [HeroJob.starlightMage, HeroJob.cloverRanger],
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
    allowedJobs: [HeroJob.starlightMage, HeroJob.petalBlade],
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
    allowedJobs: [HeroJob.petalBlade, HeroJob.cloverRanger],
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
    allowedJobs: [HeroJob.cloverRanger, HeroJob.petalBlade],
  ),
  GearTemplate(
    templateId: 'midnight_mantle',
    name: 'midnight mantle',
    slot: GearSlot.armor,
    emoji: '🧥',
    baseAtk: 5,
    baseHp: 30,
    baseDef: 7,
    baseCrit: 3,
    setId: 'lunar',
    allowedJobs: [HeroJob.petalBlade, HeroJob.starlightMage],
    lore: 'velvety night cloak woven with pale lunar thread.',
  ),
  GearTemplate(
    templateId: 'beeswax_vest',
    name: 'beeswax vest',
    slot: GearSlot.armor,
    emoji: '🐝',
    baseAtk: 2,
    baseHp: 40,
    baseDef: 9,
    baseCrit: 0,
    setId: 'honey',
    allowedJobs: [HeroJob.honeyGuardian],
    lore: 'warm quilted vest fortified with golden honeycomb.',
  ),
  // Fusion-Exclusive Armor
  GearTemplate(
    templateId: 'nebula_mantle',
    name: 'nebula mantle',
    slot: GearSlot.armor,
    emoji: '🌌',
    baseAtk: 6,
    baseHp: 44,
    baseDef: 11,
    baseCrit: 4,
    setId: 'starlight',
    allowedJobs: [
      HeroJob.starlightMage,
      HeroJob.honeyGuardian,
      HeroJob.cloverRanger,
    ],
    isFusionExclusive: true,
    lore: 'fused from cloud cloak & starlight hoodie; shields like soft starlight.',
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
  GearTemplate(
    templateId: 'eclipse_amulet',
    name: 'eclipse amulet',
    slot: GearSlot.charm,
    emoji: '🌘',
    baseAtk: 8,
    baseHp: 15,
    baseDef: 3,
    baseCrit: 5,
    setId: 'lunar',
    lore: 'crescent talisman pulsing with sharp lunar focus.',
  ),
  GearTemplate(
    templateId: 'amber_locket',
    name: 'amber locket',
    slot: GearSlot.charm,
    emoji: '🧡',
    baseAtk: 4,
    baseHp: 26,
    baseDef: 6,
    baseCrit: 1,
    setId: 'honey',
    lore: 'warm honey-amber keepsake that steadies the heart.',
  ),
  // Fusion-Exclusive Charm
  GearTemplate(
    templateId: 'eclipse_blossom_amulet',
    name: 'eclipse blossom amulet',
    slot: GearSlot.charm,
    emoji: '🌸',
    baseAtk: 11,
    baseHp: 24,
    baseDef: 6,
    baseCrit: 6,
    setId: 'lunar',
    isFusionExclusive: true,
    lore: 'fused from sakura pendant & moon crystal; blooms under eclipse light.',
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
  GearTemplate(
    templateId: 'lunar_moth',
    name: 'lunar moth',
    slot: GearSlot.companion,
    emoji: '🦋',
    baseAtk: 8,
    baseHp: 18,
    baseDef: 4,
    baseCrit: 5,
    setId: 'lunar',
    lore: 'pale lavender moth that dances around midnight lanterns.',
  ),
  GearTemplate(
    templateId: 'bumble_bee',
    name: 'bumble bee',
    slot: GearSlot.companion,
    emoji: '🐝',
    baseAtk: 5,
    baseHp: 28,
    baseDef: 6,
    baseCrit: 2,
    setId: 'honey',
    lore: 'plump golden bee humming cheerfully beside your pot.',
  ),
  // Fusion-Exclusive Companions
  GearTemplate(
    templateId: 'cloud_mochi_spirit',
    name: 'cloud mochi spirit',
    slot: GearSlot.companion,
    emoji: '☁️',
    baseAtk: 10,
    baseHp: 34,
    baseDef: 7,
    baseCrit: 4,
    setId: 'cloud',
    isFusionExclusive: true,
    lore: 'fluffy sky-spirit companion with balanced high hp and atk.',
  ),
  GearTemplate(
    templateId: 'astral_lynx',
    name: 'astral lynx',
    slot: GearSlot.companion,
    emoji: '🐈',
    baseAtk: 13,
    baseHp: 24,
    baseDef: 5,
    baseCrit: 7,
    setId: 'starlight',
    isFusionExclusive: true,
    lore: 'nocturnal starlight guardian blessed with swift critical strikes.',
  ),
  GearTemplate(
    templateId: 'berry_dryad',
    name: 'berry dryad',
    slot: GearSlot.companion,
    emoji: '🍓',
    baseAtk: 8,
    baseHp: 38,
    baseDef: 9,
    baseCrit: 3,
    setId: 'matcha',
    isFusionExclusive: true,
    lore: 'lush berry-forest guardian radiating calm vitality and defense.',
  ),
  GearTemplate(
    templateId: 'sakura_kitsune',
    name: 'sakura kitsune',
    slot: GearSlot.companion,
    emoji: '🦊',
    baseAtk: 14,
    baseHp: 26,
    baseDef: 6,
    baseCrit: 8,
    setId: 'sakura',
    isFusionExclusive: true,
    lore: 'mythic blossom-moon fox carrying drifting petals and starlight.',
  ),
];

List<GearTemplate> get kNormalGearTemplates =>
    kGearTemplates.where((t) => !t.isFusionExclusive).toList(growable: false);

List<GearTemplate> get kFusionExclusiveTemplates =>
    kGearTemplates.where((t) => t.isFusionExclusive).toList(growable: false);

class FusionRecipe {
  const FusionRecipe({
    required this.id,
    required this.ingredientAId,
    required this.ingredientBId,
    required this.resultTemplateId,
    this.shardCost = 40,
    this.prismCost = 1,
  });

  final String id;
  final String ingredientAId;
  final String ingredientBId;
  final String resultTemplateId;
  final int shardCost;
  final int prismCost;

  GearTemplate get ingredientA => findGearTemplate(ingredientAId)!;
  GearTemplate get ingredientB => findGearTemplate(ingredientBId)!;
  GearTemplate get resultTemplate => findGearTemplate(resultTemplateId)!;
}

const List<FusionRecipe> kFusionRecipes = [
  // Companion Fusions
  FusionRecipe(
    id: 'fuse_cloud_mochi_spirit',
    ingredientAId: 'mochi_bunny',
    ingredientBId: 'cloud_puppy',
    resultTemplateId: 'cloud_mochi_spirit',
  ),
  FusionRecipe(
    id: 'fuse_astral_lynx',
    ingredientAId: 'sleepy_kitten',
    ingredientBId: 'star_owl',
    resultTemplateId: 'astral_lynx',
  ),
  FusionRecipe(
    id: 'fuse_berry_dryad',
    ingredientAId: 'sprout_spirit',
    ingredientBId: 'strawberry_frog',
    resultTemplateId: 'berry_dryad',
  ),
  FusionRecipe(
    id: 'fuse_sakura_kitsune',
    ingredientAId: 'teacup_fox',
    ingredientBId: 'lunar_moth',
    resultTemplateId: 'sakura_kitsune',
  ),
  // Gear Fusions
  FusionRecipe(
    id: 'fuse_celestial_tea_scepter',
    ingredientAId: 'matcha_wand',
    ingredientBId: 'starlight_staff',
    resultTemplateId: 'celestial_tea_scepter',
  ),
  FusionRecipe(
    id: 'fuse_prism_petal_blade',
    ingredientAId: 'sakura_katana',
    ingredientBId: 'crystal_dagger',
    resultTemplateId: 'prism_petal_blade',
  ),
  FusionRecipe(
    id: 'fuse_nebula_mantle',
    ingredientAId: 'cloud_cloak',
    ingredientBId: 'starlight_hoodie',
    resultTemplateId: 'nebula_mantle',
  ),
  FusionRecipe(
    id: 'fuse_eclipse_blossom_amulet',
    ingredientAId: 'sakura_pendant',
    ingredientBId: 'moon_crystal',
    resultTemplateId: 'eclipse_blossom_amulet',
  ),
];

FusionRecipe? findFusionRecipeForResult(String resultTemplateId) {
  for (final r in kFusionRecipes) {
    if (r.resultTemplateId == resultTemplateId) return r;
  }
  return null;
}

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
    this.rating = 1,
    required this.atk,
    required this.hp,
    required this.def,
    required this.crit,
    this.isEquipped = false,
    required this.obtainedAt,
  });

  static const int maxLevel = 10;
  static const int maxRating = 5;

  final String id;
  final String templateId;
  final String name;
  final GearSlot slot;
  final GearRarity rarity;
  final int level;
  final int rating;
  final int atk;
  final int hp;
  final int def;
  final int crit;
  final bool isEquipped;
  final DateTime obtainedAt;

  String get emoji => findGearTemplate(templateId)?.emoji ?? slot.emoji;

  String? get setId => findGearTemplate(templateId)?.setId;

  List<HeroJob> get allowedJobs =>
      findGearTemplate(templateId)?.allowedJobs ?? const [];

  bool isCompatibleWith(HeroJob? job) =>
      job == null || allowedJobs.isEmpty || allowedJobs.contains(job);

  String get allowedJobsLabel => allowedJobs.isEmpty
      ? 'all jobs'
      : allowedJobs.map((j) => j.label).join(' / ');

  bool get isFusionExclusive =>
      findGearTemplate(templateId)?.isFusionExclusive ?? false;

  int get upgradeCostShards => 15 * level;

  int get mergeCostShards => 25 * rating;

  String get ratingLabel => '★$rating';

  int get dismantleRewardShards =>
      rarity.dismantleBaseShards + ((level - 1) * 6) + ((rating - 1) * 10);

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
    GearRarity? rarity,
    int? level,
    int? rating,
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
        rarity: rarity ?? this.rarity,
        level: level ?? this.level,
        rating: rating ?? this.rating,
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
        rating: (map['rating'] as int? ?? 1).clamp(1, maxRating),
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
        'rating': rating,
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
  BossDefinition(
    id: 'eclipse_seraph',
    stage: 5,
    name: 'eclipse seraph',
    emoji: '🪽',
    recommendedPower: 1250,
    maxHp: 1900,
    atk: 95,
    def: 32,
    rewardExp: 280,
    rewardShards: 220,
  ),
];

const BossDefinition kWeeklyRaidBoss = BossDefinition(
  id: 'weekly_chaos_insomnia',
  stage: 6,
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
  charmCrate,
  companionCrate,
  starPrism,
  morningMist,
  sunbeamBottle,
  fertilizerTicket,
  dungeonKey,
  raidKey,
  expPotion,
  jobScroll,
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
    description: '1 random gear (min. uncommon, rare/epic/legendary chance)',
    costShards: 55,
    emoji: '🎁',
  ),
  ShopItemDefinition(
    type: ShopItemType.royalStarChest,
    name: 'royal star chest',
    description: '1 random gear (min. rare, higher epic/legendary odds)',
    costShards: 160,
    emoji: '👑',
  ),
  ShopItemDefinition(
    type: ShopItemType.weaponCrate,
    name: 'weapon crate',
    description: '1 guaranteed weapon (min. uncommon)',
    costShards: 65,
    emoji: '⚔️',
  ),
  ShopItemDefinition(
    type: ShopItemType.armorCrate,
    name: 'armor crate',
    description: '1 guaranteed armor (min. uncommon)',
    costShards: 65,
    emoji: '🛡️',
  ),
  ShopItemDefinition(
    type: ShopItemType.charmCrate,
    name: 'charm crate',
    description: '1 guaranteed charm (min. uncommon)',
    costShards: 65,
    emoji: '🔮',
  ),
  ShopItemDefinition(
    type: ShopItemType.companionCrate,
    name: 'companion crate',
    description: '1 guaranteed companion (min. uncommon)',
    costShards: 65,
    emoji: '🐾',
  ),
  ShopItemDefinition(
    type: ShopItemType.starPrism,
    name: 'star prism',
    description: 'catalyst required for named gear & companion fusion',
    costShards: 50,
    emoji: '💎',
  ),
  ShopItemDefinition(
    type: ShopItemType.morningMist,
    name: 'morning mist',
    description: '+1 plant growth & revives wilted plant without losing streak',
    costShards: 20,
    emoji: '💧',
  ),
  ShopItemDefinition(
    type: ShopItemType.sunbeamBottle,
    name: 'sunbeam bottle',
    description: '+2 plant growth & +10 hero exp in garden',
    costShards: 35,
    emoji: '☀️',
  ),
  ShopItemDefinition(
    type: ShopItemType.fertilizerTicket,
    name: 'garden fertilizer',
    description: '+1 fertilizer ticket (+3 growth or reroll seed)',
    costShards: 55,
    emoji: '🎟️',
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
    type: ShopItemType.expPotion,
    name: 'exp starlight potion',
    description: 'grants +60 exp immediately to your hero',
    costShards: 30,
    emoji: '🧪',
  ),
  ShopItemDefinition(
    type: ShopItemType.jobScroll,
    name: 'job awakening scroll',
    description: 'reroll your hero job (lv. 5+ required, guaranteed different)',
    costShards: 120,
    emoji: '📜',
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
  GearSetDefinition(
    id: 'lunar',
    name: 'lunar set',
    twoPieceAtk: 11,
    twoPieceHp: 0,
    twoPieceDef: 2,
    twoPieceCrit: 5,
    threePieceAtk: 22,
    threePieceHp: 15,
    threePieceDef: 4,
    threePieceCrit: 10,
  ),
  GearSetDefinition(
    id: 'honey',
    name: 'honey set',
    twoPieceAtk: 2,
    twoPieceHp: 50,
    twoPieceDef: 8,
    twoPieceCrit: 0,
    threePieceAtk: 6,
    threePieceHp: 110,
    threePieceDef: 18,
    threePieceCrit: 2,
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
  mediaDaet,
  completeTodo,
  completeHabit,
  logMood,
  waterPlant,
  useGardenItem,
  winBattle,
  challengeRaid,
  focusSession,
  focusDouble,
  logExpense,
  logMediaReview,
  upgradeOrMergeGear,
  clearHighPriorityTodo,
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
