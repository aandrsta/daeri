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
  // Common (50% pool)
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
  // Rare (30% pool)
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
  // Epic (15% pool)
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
  // Secret (5% pool)
  FlowerSpecies(
    id: 'moonlight_orchid',
    name: 'moonlight orchid',
    rarity: FlowerRarity.secret,
    svgAsset: 'assets/images/plants/moonlight_orchid.svg',
    description: 'rare nocturnal orchid shimmering under crescent light.',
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
