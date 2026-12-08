enum FlowerRarity {
  common,
  rare,
  epic,
  secret;

  String get label => name;

  static FlowerRarity fromString(String value) {
    return FlowerRarity.values.firstWhere(
      (r) => r.name == value,
      orElse: () => FlowerRarity.common,
    );
  }
}

class FlowerSpecies {
  const FlowerSpecies({
    required this.id,
    required this.name,
    required this.rarity,
    required this.svgAsset,
    required this.description,
  });

  final String id;
  final String name;
  final FlowerRarity rarity;
  final String svgAsset;
  final String description;
}

const String kPotSeedlingSvg = 'assets/images/plants/pot_seedling.svg';
const String kPotSproutSvg = 'assets/images/plants/pot_sprout.svg';
const String kPotGrowingSvg = 'assets/images/plants/pot_growing.svg';
const String kPotWiltedSvg = 'assets/images/plants/pot_wilted.svg';

const List<FlowerSpecies> kFlowerCatalog = [
  // Common (58% pool)
  FlowerSpecies(
    id: 'sakura_blossom',
    name: 'sakura blossom',
    rarity: FlowerRarity.common,
    svgAsset: 'assets/images/plants/sakura_blossom.svg',
    description: 'soft pink petals that drift like spring wishes.',
  ),
  FlowerSpecies(
    id: 'sunny_daisy',
    name: 'sunny daisy',
    rarity: FlowerRarity.common,
    svgAsset: 'assets/images/plants/sunny_daisy.svg',
    description: 'a cheerful cream daisy with a warm honey smile.',
  ),
  FlowerSpecies(
    id: 'peach_tulip',
    name: 'peach tulip',
    rarity: FlowerRarity.common,
    svgAsset: 'assets/images/plants/peach_tulip.svg',
    description: 'plump pastel tulip cup glowing at dawn.',
  ),
  FlowerSpecies(
    id: 'buttercup_bloom',
    name: 'buttercup bloom',
    rarity: FlowerRarity.common,
    svgAsset: 'assets/images/plants/buttercup_bloom.svg',
    description: 'warm pastel yellow petals shining like morning tea.',
  ),
  // Rare (27% pool)
  FlowerSpecies(
    id: 'lavender_mist',
    name: 'lavender mist',
    rarity: FlowerRarity.rare,
    svgAsset: 'assets/images/plants/lavender_mist.svg',
    description: 'calming violet spikes scented like quiet evenings.',
  ),
  FlowerSpecies(
    id: 'sky_forget_me_not',
    name: 'sky forget-me-not',
    rarity: FlowerRarity.rare,
    svgAsset: 'assets/images/plants/sky_forget_me_not.svg',
    description: 'dainty sky-blue clusters holding sweet memories.',
  ),
  FlowerSpecies(
    id: 'mint_clover',
    name: 'mint clover',
    rarity: FlowerRarity.rare,
    svgAsset: 'assets/images/plants/mint_clover.svg',
    description: 'a lucky four-leaf clover kissed by morning dew.',
  ),
  FlowerSpecies(
    id: 'blue_hydrangea',
    name: 'blue hydrangea',
    rarity: FlowerRarity.rare,
    svgAsset: 'assets/images/plants/blue_hydrangea.svg',
    description: 'lush rain-kissed pastel blue cluster after soft showers.',
  ),
  FlowerSpecies(
    id: 'wisteria_vine',
    name: 'wisteria vine',
    rarity: FlowerRarity.rare,
    svgAsset: 'assets/images/plants/wisteria_vine.svg',
    description: 'cascading lavender twilight blooms swaying gently.',
  ),
  // Epic (12% pool)
  FlowerSpecies(
    id: 'golden_sunflower',
    name: 'golden sunflower',
    rarity: FlowerRarity.epic,
    svgAsset: 'assets/images/plants/golden_sunflower.svg',
    description: 'radiant golden bloom that follows every bright day.',
  ),
  FlowerSpecies(
    id: 'velvet_rose',
    name: 'velvet rose',
    rarity: FlowerRarity.epic,
    svgAsset: 'assets/images/plants/velvet_rose.svg',
    description: 'lush velvety rose petals of gentle courage.',
  ),
  FlowerSpecies(
    id: 'camellia_ruby',
    name: 'camellia ruby',
    rarity: FlowerRarity.epic,
    svgAsset: 'assets/images/plants/camellia_ruby.svg',
    description: 'velvet crimson-rose winter bloom full of quiet warmth.',
  ),
  FlowerSpecies(
    id: 'crystal_lotus',
    name: 'crystal lotus',
    rarity: FlowerRarity.epic,
    svgAsset: 'assets/images/plants/crystal_lotus.svg',
    description: 'translucent pastel lotus floating softly on dew.',
  ),
  // Secret (3% pool)
  FlowerSpecies(
    id: 'moonlight_orchid',
    name: 'moonlight orchid',
    rarity: FlowerRarity.secret,
    svgAsset: 'assets/images/plants/moonlight_orchid.svg',
    description: 'rare nocturnal orchid shimmering under crescent light.',
  ),
  FlowerSpecies(
    id: 'starlight_lily',
    name: 'starlight lily',
    rarity: FlowerRarity.secret,
    svgAsset: 'assets/images/plants/starlight_lily.svg',
    description: 'iridescent nocturnal lily dusted with quiet stardust.',
  ),
];

FlowerSpecies findFlowerSpecies(String? speciesId) {
  if (speciesId != null) {
    for (final s in kFlowerCatalog) {
      if (s.id == speciesId) return s;
    }
  }
  return kFlowerCatalog.first;
}

class HarvestedPlant {
  const HarvestedPlant({
    required this.id,
    required this.speciesId,
    required this.rarity,
    required this.watersUsed,
    required this.streakAtHarvest,
    required this.harvestedAt,
  });

  final String id;
  final String speciesId;
  final FlowerRarity rarity;
  final int watersUsed;
  final int streakAtHarvest;
  final DateTime harvestedAt;

  FlowerSpecies get species => findFlowerSpecies(speciesId);

  factory HarvestedPlant.fromMap(Map<String, dynamic> map) => HarvestedPlant(
        id: map['id'] as String,
        speciesId: map['species_id'] as String,
        rarity: FlowerRarity.fromString(map['rarity'] as String),
        watersUsed: map['waters_used'] as int,
        streakAtHarvest: map['streak_at_harvest'] as int,
        harvestedAt: DateTime.fromMillisecondsSinceEpoch(
          map['harvested_at'] as int,
        ),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'species_id': speciesId,
        'rarity': rarity.name,
        'waters_used': watersUsed,
        'streak_at_harvest': streakAtHarvest,
        'harvested_at': harvestedAt.millisecondsSinceEpoch,
      };
}

class PotSkin {
  const PotSkin({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.rimColorValue,
    required this.requiredHarvests,
  });

  final String id;
  final String name;
  final int colorValue;
  final int rimColorValue;
  final int requiredHarvests;
}

const List<PotSkin> kPotSkins = [
  PotSkin(
    id: 'terracotta',
    name: 'terracotta',
    colorValue: 0xFFE5A48B,
    rimColorValue: 0xFFC97B63,
    requiredHarvests: 0,
  ),
  PotSkin(
    id: 'blush_ceramic',
    name: 'blush ceramic',
    colorValue: 0xFFF2C4CE,
    rimColorValue: 0xFFD98FA0,
    requiredHarvests: 0,
  ),
  PotSkin(
    id: 'lavender_glaze',
    name: 'lavender glaze',
    colorValue: 0xFFC9B8E8,
    rimColorValue: 0xFF9B85CC,
    requiredHarvests: 1,
  ),
  PotSkin(
    id: 'matcha_porcelain',
    name: 'matcha porcelain',
    colorValue: 0xFFB5C9B7,
    rimColorValue: 0xFF7FAF83,
    requiredHarvests: 2,
  ),
  PotSkin(
    id: 'honey_wood',
    name: 'honey wood',
    colorValue: 0xFFFFE5A0,
    rimColorValue: 0xFFD69A1F,
    requiredHarvests: 3,
  ),
  PotSkin(
    id: 'starry_night',
    name: 'starry night',
    colorValue: 0xFF3D2648,
    rimColorValue: 0xFFF6B73C,
    requiredHarvests: 5,
  ),
];

PotSkin findPotSkin(String? id) {
  if (id != null) {
    for (final p in kPotSkins) {
      if (p.id == id) return p;
    }
  }
  return kPotSkins.first;
}

class ShelfStyle {
  const ShelfStyle({
    required this.id,
    required this.name,
    required this.bgColorValue,
    required this.plankColorValue,
    required this.requiredHarvests,
  });

  final String id;
  final String name;
  final int bgColorValue;
  final int plankColorValue;
  final int requiredHarvests;
}

const List<ShelfStyle> kShelfStyles = [
  ShelfStyle(
    id: 'cream_wood',
    name: 'cream wood',
    bgColorValue: 0xFFFAF3E0,
    plankColorValue: 0xFFDCC3A1,
    requiredHarvests: 0,
  ),
  ShelfStyle(
    id: 'pastel_rose',
    name: 'pastel rose',
    bgColorValue: 0xFFFDF0F4,
    plankColorValue: 0xFFF2C4CE,
    requiredHarvests: 0,
  ),
  ShelfStyle(
    id: 'sage_garden',
    name: 'sage garden',
    bgColorValue: 0xFFEEF5EE,
    plankColorValue: 0xFFB5C9B7,
    requiredHarvests: 1,
  ),
  ShelfStyle(
    id: 'sky_window',
    name: 'sky window',
    bgColorValue: 0xFFEEF6FC,
    plankColorValue: 0xFFC2DCF0,
    requiredHarvests: 2,
  ),
  ShelfStyle(
    id: 'midnight_study',
    name: 'midnight study',
    bgColorValue: 0xFF2A1A2E,
    plankColorValue: 0xFF5D4C5C,
    requiredHarvests: 4,
  ),
];

ShelfStyle findShelfStyle(String? id) {
  if (id != null) {
    for (final s in kShelfStyles) {
      if (s.id == id) return s;
    }
  }
  return kShelfStyles.first;
}

/// Tiny cozy passive buff granted by displaying a complete 3-flower bouquet.
enum BouquetBuffType {
  crit,
  exp;

  String get label => switch (this) {
        BouquetBuffType.crit => '+2% crit chance',
        BouquetBuffType.exp => '+5% bonus exp',
      };

  String get shortLabel => switch (this) {
        BouquetBuffType.crit => '+2% crit',
        BouquetBuffType.exp => '+5% exp',
      };

  static BouquetBuffType fromString(String? value) {
    if (value == 'exp') return BouquetBuffType.exp;
    return BouquetBuffType.crit;
  }
}

class FlowerBouquet {
  const FlowerBouquet({
    this.speciesIds = const [],
    this.buff = BouquetBuffType.crit,
  });

  final List<String> speciesIds;
  final BouquetBuffType buff;

  bool get isComplete => speciesIds.length == 3;

  List<FlowerSpecies> get flowers =>
      speciesIds.map(findFlowerSpecies).toList(growable: false);
}
