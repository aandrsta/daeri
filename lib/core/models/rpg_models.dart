import 'dart:math' as math;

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

/// Multi-tier Hero Job Awakening branches unlocked at:
/// - Tier 2 (Lv. 30): choose 1 of 2 prestige branches for your active HeroJob
/// - Tier 3 (Lv. 60): ascended class evolution
/// - Tier 4 (Lv. 99): transcendent mastery class + radiant pixel aura
enum HeroJobBranch {
  sakuraDancer(HeroJob.petalBlade),
  eclipseReaper(HeroJob.petalBlade),
  astralSage(HeroJob.starlightMage),
  teaAlchemist(HeroJob.starlightMage),
  royalPaladin(HeroJob.honeyGuardian),
  amberWarden(HeroJob.honeyGuardian),
  windScout(HeroJob.cloverRanger),
  treasureHunter(HeroJob.cloverRanger);

  const HeroJobBranch(this.parentJob);

  final HeroJob parentJob;

  String get tier2Label => switch (this) {
        HeroJobBranch.sakuraDancer => 'sakura dancer',
        HeroJobBranch.eclipseReaper => 'eclipse reaper',
        HeroJobBranch.astralSage => 'astral sage',
        HeroJobBranch.teaAlchemist => 'tea alchemist',
        HeroJobBranch.royalPaladin => 'royal paladin',
        HeroJobBranch.amberWarden => 'amber warden',
        HeroJobBranch.windScout => 'wind scout',
        HeroJobBranch.treasureHunter => 'treasure hunter',
      };

  String get tier3Label => switch (this) {
        HeroJobBranch.sakuraDancer => 'crimson dancer',
        HeroJobBranch.eclipseReaper => 'lunar reaper',
        HeroJobBranch.astralSage => 'celestial archmage',
        HeroJobBranch.teaAlchemist => 'elixir alchemist',
        HeroJobBranch.royalPaladin => 'seraph paladin',
        HeroJobBranch.amberWarden => 'sunstone warden',
        HeroJobBranch.windScout => 'tempest strider',
        HeroJobBranch.treasureHunter => 'starlight corsair',
      };

  String get tier4Label => switch (this) {
        HeroJobBranch.sakuraDancer => 'eternal blossom sovereign',
        HeroJobBranch.eclipseReaper => 'astral eclipse empress',
        HeroJobBranch.astralSage => 'cosmic starweaver',
        HeroJobBranch.teaAlchemist => 'grand starlight brewer',
        HeroJobBranch.royalPaladin => 'immortal honey monarch',
        HeroJobBranch.amberWarden => 'radiant amber titan',
        HeroJobBranch.windScout => 'gale horizon phantom',
        HeroJobBranch.treasureHunter => 'mythic fortune sovereign',
      };

  String titleForTier(int tier) {
    if (tier >= 4) return tier4Label;
    if (tier >= 3) return tier3Label;
    return tier2Label;
  }

  String bonusSummaryForTier(int tier) => switch (this) {
        HeroJobBranch.sakuraDancer => switch (tier) {
            >= 4 => '+25% crit chance · +22% atk/hp · skill 1.90x',
            3 => '+20% crit chance · +10% atk/hp · skill 1.65x',
            _ => '+15% crit chance',
          },
        HeroJobBranch.eclipseReaper => switch (tier) {
            >= 4 => '+60% skill dmg · +22% atk/hp',
            3 => '+40% skill dmg · +10% atk/hp',
            _ => '+25% skill dmg',
          },
        HeroJobBranch.astralSage => switch (tier) {
            >= 4 => 'double spark 45% · +22% atk/hp · skill 2.00x',
            3 => 'double spark 35% · +10% atk/hp · skill 1.75x',
            _ => 'double spark 25%',
          },
        HeroJobBranch.teaAlchemist => switch (tier) {
            >= 4 => 'heal 14% hp per skill · +22% atk/hp',
            3 => 'heal 9% hp per skill · +10% atk/hp',
            _ => 'heal 5% hp per skill',
          },
        HeroJobBranch.royalPaladin => switch (tier) {
            >= 4 => '+60% def · +22% atk/hp · shield 18% heal',
            3 => '+40% def · +10% atk/hp · shield 14% heal',
            _ => '+25% def',
          },
        HeroJobBranch.amberWarden => switch (tier) {
            >= 4 => 'counter-thorns 35% boss dmg · +22% atk/hp',
            3 => 'counter-thorns 25% boss dmg · +10% atk/hp',
            _ => 'counter-thorns 15% boss dmg',
          },
        HeroJobBranch.windScout => switch (tier) {
            >= 4 => '+38% atk · +22% hp · skill 1.85x',
            3 => '+25% atk · +10% hp · skill 1.60x',
            _ => '+15% atk',
          },
        HeroJobBranch.treasureHunter => switch (tier) {
            >= 4 => '+50% shards & drop luck · +22% atk/hp',
            3 => '+35% shards & drop luck · +10% atk/hp',
            _ => '+20% shards & drop luck',
          },
      };

  static List<HeroJobBranch> branchesFor(HeroJob job) =>
      HeroJobBranch.values.where((b) => b.parentJob == job).toList();

  static HeroJobBranch? tryFromString(String? value) {
    if (value == null || value.isEmpty) return null;
    for (final b in HeroJobBranch.values) {
      if (b.name == value) return b;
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

enum ShopItemType {
  mysteryGearBox,
  royalStarChest,
  weaponCrate,
  armorCrate,
  charmCrate,
  companionCrate,
  starPrism,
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
  waterPlant,
  useGardenItem,
  winBattle,
  challengeRaid,
  logExpense,
  logMediaReview,
  upgradeOrMergeGear,
  clearHighPriorityTodo,
}

/// Real-time snapshot of the user's daily context used to gate and scale
/// Daily Bounties so uncompletable bounties (like clearing a high-priority
/// to-do when none exist) are never assigned.
class BountyContextSnapshot {
  const BountyContextSnapshot({
    this.pendingHighPriorityTodosCount = 0,
    this.pendingTodosCount = 0,
    this.scheduledHabitsTodayCount = 0,
    this.fertilizerTicketsCount = 0,
  });

  final int pendingHighPriorityTodosCount;
  final int pendingTodosCount;
  final int scheduledHabitsTodayCount;
  final int fertilizerTicketsCount;

  @override
  bool operator ==(Object other) =>
      other is BountyContextSnapshot &&
      other.pendingHighPriorityTodosCount == pendingHighPriorityTodosCount &&
      other.pendingTodosCount == pendingTodosCount &&
      other.scheduledHabitsTodayCount == scheduledHabitsTodayCount &&
      other.fertilizerTicketsCount == fertilizerTicketsCount;

  @override
  int get hashCode => Object.hash(
    pendingHighPriorityTodosCount,
    pendingTodosCount,
    scheduledHabitsTodayCount,
    fertilizerTicketsCount,
  );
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

// ─────────────────────────────────────────────────────────────────────────────
// Companion Bond / Affinity System (Lv. 1..10)
// ─────────────────────────────────────────────────────────────────────────────
enum CompanionSupportType {
  heal,
  crit,
  guard,
  shards;

  String get label => switch (this) {
        CompanionSupportType.heal => 'mochi heal (+6% hp every 2t)',
        CompanionSupportType.crit => 'starlight eye (+5% crit)',
        CompanionSupportType.guard => 'fluffy guard (-10% boss dmg)',
        CompanionSupportType.shards => 'lucky paws (+15% shards)',
      };
}

const int kMaxCompanionBondLevel = 10;

int bondExpNeededForLevel(int level) => 40 * level.clamp(1, kMaxCompanionBondLevel);

CompanionSupportType companionSupportFor(String templateId) => switch (templateId) {
      'mochi_bunny' ||
      'sprout_spirit' ||
      'strawberry_frog' ||
      'berry_dryad' =>
        CompanionSupportType.heal,
      'sleepy_kitten' ||
      'teacup_fox' ||
      'astral_lynx' ||
      'sakura_kitsune' =>
        CompanionSupportType.crit,
      'cloud_puppy' ||
      'bumble_bee' ||
      'cloud_mochi_spirit' =>
        CompanionSupportType.guard,
      'star_owl' || 'lunar_moth' => CompanionSupportType.shards,
      _ => CompanionSupportType.heal,
    };

String companionQuoteFor(String templateId) => switch (templateId) {
      'mochi_bunny' => 'hop hop~ let\'s take today softly!',
      'sleepy_kitten' => 'purr... one tiny task, then a cozy nap.',
      'sprout_spirit' => 'every small step helps us bloom!',
      'cloud_puppy' => 'woof! i\'ll guard your focus today.',
      'teacup_fox' => 'warm tea is ready, hero~',
      'star_owl' => 'shiny star shards ahead, hoot!',
      'strawberry_frog' => 'ribbit! sweet wins only today.',
      'lunar_moth' => 'drifting softly under the moonlight...',
      'bumble_bee' => 'bzz~ steady work makes golden honey!',
      'cloud_mochi_spirit' => 'floating right beside you, always!',
      'astral_lynx' => 'stars align for our next crit!',
      'berry_dryad' => 'the forest cheers for your streak!',
      'sakura_kitsune' => 'petals dance wherever you walk~',
      _ => 'cheering for you every day!',
    };

// ─────────────────────────────────────────────────────────────────────────────
// Weekly Dungeon Modifiers & Endless Starlight Tower
// ─────────────────────────────────────────────────────────────────────────────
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
class ExpeditionRoute {
  const ExpeditionRoute({
    required this.id,
    required this.name,
    required this.durationHours,
    required this.minShards,
    required this.maxShards,
    required this.flowerTreats,
    required this.starPrismChance,
    required this.bondExp,
    required this.description,
  });

  final String id;
  final String name;
  final int durationHours;
  final int minShards;
  final int maxShards;
  final int flowerTreats;
  final double starPrismChance;
  final int bondExp;
  final String description;
}

const List<ExpeditionRoute> kExpeditionRoutes = [
  ExpeditionRoute(
    id: 'sakura_woods',
    name: 'sakura woods',
    durationHours: 4,
    minShards: 18,
    maxShards: 28,
    flowerTreats: 1,
    starPrismChance: 0.08,
    bondExp: 20,
    description: 'short petal stroll · shards & flower treats',
  ),
  ExpeditionRoute(
    id: 'honey_meadow',
    name: 'honey meadow',
    durationHours: 6,
    minShards: 30,
    maxShards: 44,
    flowerTreats: 2,
    starPrismChance: 0.16,
    bondExp: 30,
    description: 'golden trail · rich shards & higher bond exp',
  ),
  ExpeditionRoute(
    id: 'starlight_peak',
    name: 'starlight peak',
    durationHours: 8,
    minShards: 46,
    maxShards: 66,
    flowerTreats: 3,
    starPrismChance: 0.28,
    bondExp: 42,
    description: 'highland trek · best star prism chance & loot',
  ),
];

ExpeditionRoute findExpeditionRoute(String id) =>
    kExpeditionRoutes.firstWhere(
      (r) => r.id == id,
      orElse: () => kExpeditionRoutes.first,
    );

class ActiveExpedition {
  const ActiveExpedition({
    required this.id,
    required this.routeId,
    required this.companionGearId,
    required this.companionTemplateId,
    required this.companionName,
    required this.startedAt,
    required this.durationHours,
  });

  final String id;
  final String routeId;
  final String companionGearId;
  final String companionTemplateId;
  final String companionName;
  final DateTime startedAt;
  final int durationHours;

  ExpeditionRoute get route => findExpeditionRoute(routeId);

  DateTime get endsAt => startedAt.add(Duration(hours: durationHours));

  bool isReadyAt(DateTime now) => !now.isBefore(endsAt);

  Duration remainingAt(DateTime now) {
    final diff = endsAt.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  double progressAt(DateTime now) {
    final totalSecs = durationHours * 3600;
    if (totalSecs <= 0) return 1.0;
    final elapsed = now.difference(startedAt).inSeconds;
    return (elapsed / totalSecs).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'routeId': routeId,
        'companionGearId': companionGearId,
        'companionTemplateId': companionTemplateId,
        'companionName': companionName,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'durationHours': durationHours,
      };

  factory ActiveExpedition.fromJson(Map<String, dynamic> map) =>
      ActiveExpedition(
        id: map['id'] as String? ?? '',
        routeId: map['routeId'] as String? ?? kExpeditionRoutes.first.id,
        companionGearId: map['companionGearId'] as String? ?? '',
        companionTemplateId: map['companionTemplateId'] as String? ?? '',
        companionName: map['companionName'] as String? ?? 'companion',
        startedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['startedAt'] as num?)?.toInt() ?? 0,
        ),
        durationHours: (map['durationHours'] as num?)?.toInt() ?? 4,
      );
}

class ExpeditionClaimResult {
  const ExpeditionClaimResult({
    required this.success,
    required this.message,
    this.shardsGained = 0,
    this.flowerTreatsGained = 0,
    this.starPrismsGained = 0,
    this.bondExpGained = 0,
    this.bondLeveledUp = false,
    this.newBondLevel = 1,
  });

  final bool success;
  final String message;
  final int shardsGained;
  final int flowerTreatsGained;
  final int starPrismsGained;
  final int bondExpGained;
  final bool bondLeveledUp;
  final int newBondLevel;
}

// ─────────────────────────────────────────────────────────────────────────────
// Full Hero Stat Breakdown Models (for "show full" modal)
// ─────────────────────────────────────────────────────────────────────────────
class StatContributionRow {
  const StatContributionRow({
    required this.label,
    this.subtitle,
    this.atk = 0,
    this.hp = 0,
    this.def = 0,
    this.crit = 0,
    this.note,
    this.spriteId,
    this.rarity,
    this.slot,
  });

  final String label;
  final String? subtitle;
  final int atk;
  final int hp;
  final int def;
  final int crit;
  final String? note;
  final String? spriteId;
  final GearRarity? rarity;
  final GearSlot? slot;

  bool get hasNumericStats => atk != 0 || hp != 0 || def != 0 || crit != 0;
}

class HeroStatBreakdown {
  const HeroStatBreakdown({
    required this.baseRow,
    required this.jobRow,
    required this.gearRows,
    required this.setBonusRows,
    required this.passiveRows,
    required this.totalAtk,
    required this.totalHp,
    required this.totalDef,
    required this.totalCrit,
    required this.rawCritBeforeCap,
    required this.totalPower,
  });

  final StatContributionRow baseRow;
  final StatContributionRow? jobRow;
  final List<StatContributionRow> gearRows;
  final List<StatContributionRow> setBonusRows;
  final List<StatContributionRow> passiveRows;
  final int totalAtk;
  final int totalHp;
  final int totalDef;
  final int totalCrit;
  final int rawCritBeforeCap;
  final int totalPower;

  bool get isCritCapped => rawCritBeforeCap > totalCrit;
}
