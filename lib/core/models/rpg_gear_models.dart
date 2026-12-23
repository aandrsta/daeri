part of 'rpg_models.dart';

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
    this.dropRarity,
    this.shape,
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

  /// Original templates can drop at any rarity. Existing gear keeps its roll.
  final GearRarity? dropRarity;
  final GearShape? shape;

  bool canRollAt(GearRarity rarity) =>
      dropRarity == null || dropRarity == rarity;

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
    setId: 'honey',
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
    setId: 'lunar',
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
    setId: 'starlight',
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
  GearTemplate(
    templateId: 'clover_crossbow',
    name: 'clover crossbow',
    slot: GearSlot.weapon,
    emoji: '🏹',
    baseAtk: 13,
    baseHp: 7,
    baseDef: 1,
    baseCrit: 6,
    setId: 'matcha',
    allowedJobs: [HeroJob.cloverRanger],
    lore: 'compact emerald crossbow carved from lucky four-leaf wood.',
  ),
  GearTemplate(
    templateId: 'cloud_halberd',
    name: 'cloud halberd',
    slot: GearSlot.weapon,
    emoji: '🔱',
    baseAtk: 12,
    baseHp: 13,
    baseDef: 3,
    baseCrit: 3,
    setId: 'cloud',
    allowedJobs: [HeroJob.honeyGuardian, HeroJob.petalBlade],
    lore: 'feathery sky-metal polearm that parts storm clouds cleanly.',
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
  GearTemplate(
    templateId: 'lunar_eclipse_glaive',
    name: 'lunar eclipse glaive',
    slot: GearSlot.weapon,
    emoji: '🌙',
    baseAtk: 19,
    baseHp: 12,
    baseDef: 3,
    baseCrit: 8,
    setId: 'lunar',
    allowedJobs: [
      HeroJob.petalBlade,
      HeroJob.cloverRanger,
      HeroJob.starlightMage,
    ],
    isFusionExclusive: true,
    lore: 'fused from crescent scythe & lavender lantern; sweeps with eclipse light.',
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
    setId: 'honey',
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
    setId: 'lunar',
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
  GearTemplate(
    templateId: 'matcha_haori',
    name: 'matcha haori',
    slot: GearSlot.armor,
    emoji: '🍵',
    baseAtk: 3,
    baseHp: 33,
    baseDef: 7,
    baseCrit: 2,
    setId: 'matcha',
    allowedJobs: [HeroJob.cloverRanger, HeroJob.starlightMage],
    lore: 'breezy sage-green haori steeped in calm forest tea.',
  ),
  GearTemplate(
    templateId: 'sunlit_cuirass',
    name: 'sunlit cuirass',
    slot: GearSlot.armor,
    emoji: '🛡️',
    baseAtk: 3,
    baseHp: 38,
    baseDef: 9,
    baseCrit: 1,
    setId: 'honey',
    allowedJobs: [HeroJob.honeyGuardian, HeroJob.petalBlade],
    lore: 'burnished amber breastplate forged for steady frontline focus.',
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
  GearTemplate(
    templateId: 'sakura_empress_robe',
    name: 'sakura empress robe',
    slot: GearSlot.armor,
    emoji: '🌸',
    baseAtk: 7,
    baseHp: 42,
    baseDef: 10,
    baseCrit: 5,
    setId: 'sakura',
    allowedJobs: [
      HeroJob.petalBlade,
      HeroJob.starlightMage,
      HeroJob.cloverRanger,
    ],
    isFusionExclusive: true,
    lore: 'fused from ribbon robe & petal mantle; weaves drifting blossom armor.',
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
    setId: 'starlight',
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
    setId: 'cloud',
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
  GearTemplate(
    templateId: 'honey_compass',
    name: 'honey compass',
    slot: GearSlot.charm,
    emoji: '🧭',
    baseAtk: 6,
    baseHp: 21,
    baseDef: 4,
    baseCrit: 3,
    setId: 'honey',
    lore: 'golden pocket compass pointing toward sweet daily wins.',
  ),
  GearTemplate(
    templateId: 'cloud_pinwheel',
    name: 'cloud pinwheel',
    slot: GearSlot.charm,
    emoji: '🎐',
    baseAtk: 7,
    baseHp: 17,
    baseDef: 4,
    baseCrit: 4,
    setId: 'cloud',
    lore: 'delicate sky-glass pinwheel spinning in gentle afternoon breeze.',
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
  GearTemplate(
    templateId: 'matcha_jade_seal',
    name: 'matcha jade seal',
    slot: GearSlot.charm,
    emoji: '🍵',
    baseAtk: 10,
    baseHp: 28,
    baseDef: 7,
    baseCrit: 5,
    setId: 'matcha',
    isFusionExclusive: true,
    lore: 'fused from boba charm & lucky clover; seals serene fortune.',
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
    setId: 'cloud',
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
    setId: 'lunar',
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
    setId: 'matcha',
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
  GearTemplate(
    templateId: 'peach_shiba',
    name: 'peach shiba',
    slot: GearSlot.companion,
    emoji: '🐕',
    baseAtk: 7,
    baseHp: 21,
    baseDef: 4,
    baseCrit: 3,
    setId: 'sakura',
    lore: 'cheerful peach-furred shiba carrying a tiny sakura scarf.',
  ),
  GearTemplate(
    templateId: 'star_jellyfish',
    name: 'star jellyfish',
    slot: GearSlot.companion,
    emoji: '🪼',
    baseAtk: 6,
    baseHp: 23,
    baseDef: 5,
    baseCrit: 3,
    setId: 'starlight',
    lore: 'translucent pastel jellyfish glowing with tiny constellations.',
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
  GearTemplate(
    templateId: 'honey_cloud_bear',
    name: 'honey cloud bear',
    slot: GearSlot.companion,
    emoji: '🧸',
    baseAtk: 11,
    baseHp: 36,
    baseDef: 9,
    baseCrit: 4,
    setId: 'honey',
    isFusionExclusive: true,
    lore: 'fused from bumble bee & cloud puppy; cozy guardian of the meadow.',
  ),
  ...kCollectionGear,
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
  FusionRecipe(
    id: 'fuse_honey_cloud_bear',
    ingredientAId: 'bumble_bee',
    ingredientBId: 'cloud_puppy',
    resultTemplateId: 'honey_cloud_bear',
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
  FusionRecipe(
    id: 'fuse_lunar_eclipse_glaive',
    ingredientAId: 'crescent_scythe',
    ingredientBId: 'lavender_lantern',
    resultTemplateId: 'lunar_eclipse_glaive',
  ),
  FusionRecipe(
    id: 'fuse_sakura_empress_robe',
    ingredientAId: 'ribbon_robe',
    ingredientBId: 'petal_mantle',
    resultTemplateId: 'sakura_empress_robe',
  ),
  FusionRecipe(
    id: 'fuse_matcha_jade_seal',
    ingredientAId: 'boba_charm',
    ingredientBId: 'lucky_clover',
    resultTemplateId: 'matcha_jade_seal',
  ),
];

FusionRecipe? findFusionRecipeForResult(String resultTemplateId) {
  for (final r in kFusionRecipes) {
    if (r.resultTemplateId == resultTemplateId) return r;
  }
  return null;
}

final _gearById = {for (final t in kGearTemplates) t.templateId: t};

GearTemplate? findGearTemplate(String templateId) => _gearById[templateId];

/// Bonus perk rolled on Epic & Legendary gear (rerollable in Forge).
enum GearPerk {
  keenEdge,
  bossSlayer,
  vampiricSip,
  shardMagnet,
  ironPetal,
  arcaneEcho;

  String get label => switch (this) {
        GearPerk.keenEdge => 'keen edge',
        GearPerk.bossSlayer => 'boss slayer',
        GearPerk.vampiricSip => 'vampiric sip',
        GearPerk.shardMagnet => 'shard magnet',
        GearPerk.ironPetal => 'iron petal',
        GearPerk.arcaneEcho => 'arcane echo',
      };

  int critBonusFor(GearRarity rarity) =>
      this == GearPerk.keenEdge
          ? (rarity == GearRarity.legendary ? 7 : 5)
          : 0;

  double bossDmgBonusFor(GearRarity rarity) =>
      this == GearPerk.bossSlayer
          ? (rarity == GearRarity.legendary ? 0.12 : 0.08)
          : 0.0;

  double lifestealFor(GearRarity rarity) =>
      this == GearPerk.vampiricSip
          ? (rarity == GearRarity.legendary ? 0.05 : 0.03)
          : 0.0;

  double shardBonusFor(GearRarity rarity) =>
      this == GearPerk.shardMagnet
          ? (rarity == GearRarity.legendary ? 0.18 : 0.12)
          : 0.0;

  double defPctFor(GearRarity rarity) =>
      this == GearPerk.ironPetal
          ? (rarity == GearRarity.legendary ? 0.12 : 0.08)
          : 0.0;

  double skillDmgBonusFor(GearRarity rarity) =>
      this == GearPerk.arcaneEcho
          ? (rarity == GearRarity.legendary ? 0.15 : 0.10)
          : 0.0;

  String effectLabelFor(GearRarity rarity) => switch (this) {
        GearPerk.keenEdge => '+${critBonusFor(rarity)}% crit',
        GearPerk.bossSlayer =>
          '+${(bossDmgBonusFor(rarity) * 100).round()}% boss dmg',
        GearPerk.vampiricSip =>
          '${(lifestealFor(rarity) * 100).round()}% lifesteal',
        GearPerk.shardMagnet =>
          '+${(shardBonusFor(rarity) * 100).round()}% shards',
        GearPerk.ironPetal => '+${(defPctFor(rarity) * 100).round()}% def',
        GearPerk.arcaneEcho =>
          '+${(skillDmgBonusFor(rarity) * 100).round()}% skill dmg',
      };

  static GearPerk? tryFromString(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final p in GearPerk.values) {
      if (p.name == value) return p;
    }
    return null;
  }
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
    this.perkId,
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
  final String? perkId;
  final bool isEquipped;
  final DateTime obtainedAt;

  GearPerk? get perk => GearPerk.tryFromString(perkId);

  bool get canHavePerk =>
      rarity == GearRarity.epic || rarity == GearRarity.legendary;

  int get perkRerollCostShards =>
      rarity == GearRarity.legendary ? 55 : 35;

  String? get perkSummary {
    final p = perk;
    if (p == null) return null;
    return '${p.label} (${p.effectLabelFor(rarity)})';
  }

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
    String? perkId,
    bool clearPerk = false,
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
        perkId: clearPerk ? null : (perkId ?? this.perkId),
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
        perkId: map['perk_id'] as String?,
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
        'perk_id': perkId,
        'is_equipped': isEquipped ? 1 : 0,
        'obtained_at': obtainedAt.millisecondsSinceEpoch,
      };
}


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
