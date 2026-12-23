import 'plant_models.dart';
import 'rpg_models.dart';

enum CodexEntryType {
  plant,
  gear,
  companion,
  item,
  boss;

  String get label => name;

  static CodexEntryType fromString(String value) =>
      CodexEntryType.values.firstWhere(
        (t) => t.name == value,
        orElse: () => CodexEntryType.item,
      );
}

class CodexDiscovery {
  const CodexDiscovery({
    required this.entryType,
    required this.entryId,
    required this.firstUnlockedAt,
    this.timesObtained = 1,
    this.bestRarity,
    this.bestRating = 1,
  });

  final CodexEntryType entryType;
  final String entryId;
  final DateTime firstUnlockedAt;
  final int timesObtained;
  final String? bestRarity;
  final int bestRating;

  String get key => '${entryType.name}::$entryId';

  CodexDiscovery copyWith({
    DateTime? firstUnlockedAt,
    int? timesObtained,
    String? bestRarity,
    int? bestRating,
  }) =>
      CodexDiscovery(
        entryType: entryType,
        entryId: entryId,
        firstUnlockedAt: firstUnlockedAt ?? this.firstUnlockedAt,
        timesObtained: timesObtained ?? this.timesObtained,
        bestRarity: bestRarity ?? this.bestRarity,
        bestRating: bestRating ?? this.bestRating,
      );

  factory CodexDiscovery.fromMap(Map<String, dynamic> map) => CodexDiscovery(
        entryType: CodexEntryType.fromString(map['entry_type'] as String),
        entryId: map['entry_id'] as String,
        firstUnlockedAt: DateTime.fromMillisecondsSinceEpoch(
          map['first_unlocked_at'] as int? ?? 0,
        ),
        timesObtained: map['times_obtained'] as int? ?? 1,
        bestRarity: map['best_rarity'] as String?,
        bestRating: map['best_rating'] as int? ?? 1,
      );

  Map<String, dynamic> toMap() => {
        'entry_type': entryType.name,
        'entry_id': entryId,
        'first_unlocked_at': firstUnlockedAt.millisecondsSinceEpoch,
        'times_obtained': timesObtained,
        'best_rarity': bestRarity,
        'best_rating': bestRating,
      };
}

class CodexItemDefinition {
  const CodexItemDefinition({
    required this.id,
    required this.name,
    required this.spriteId,
    required this.description,
    required this.obtainHint,
  });

  final String id;
  final String name;
  final String spriteId;
  final String description;
  final String obtainHint;
}

const List<CodexItemDefinition> kCodexItems = [
  CodexItemDefinition(
    id: 'star_shard',
    name: 'star shard',
    spriteId: 'star_shard',
    description: 'shimmering currency used for shop chests, upgrades, & fusion.',
    obtainHint: 'earn from to-dos, habits, bounties, bosses, & salvaging',
  ),
  CodexItemDefinition(
    id: 'dungeon_key',
    name: 'dungeon key',
    spriteId: 'dungeon_key',
    description: 'unlocks 1 dungeon boss battle (5 keys craft 1 raid key).',
    obtainHint: 'drop: to-dos & habits (35%) or star shard shop',
  ),
  CodexItemDefinition(
    id: 'raid_key',
    name: 'raid key',
    spriteId: 'raid_key',
    description: 'grants entry to challenge the weekly raid boss.',
    obtainHint: 'rare drop (5%), craft from 5 dungeon keys, or shop',
  ),
  CodexItemDefinition(
    id: 'star_prism',
    name: 'star prism',
    spriteId: 'star_prism',
    description: 'radiant catalyst needed to perform named gear & companion fusion.',
    obtainHint: 'drop: dungeon/raid bosses, bounties, or star shard shop',
  ),
  CodexItemDefinition(
    id: 'fertilizer',
    name: 'fertilizer ticket',
    spriteId: 'fertilizer',
    description: '+3 plant growth or reroll your active flower seed.',
    obtainHint: 'every 15th water, first boss clears, raid wins, or shop',
  ),
  CodexItemDefinition(
    id: 'mystery_box',
    name: 'mystery gear box',
    spriteId: 'mystery_box',
    description: 'contains 1 random gear (min. uncommon).',
    obtainHint: 'star shard shop (55 shards)',
  ),
  CodexItemDefinition(
    id: 'royal_chest',
    name: 'royal star chest',
    spriteId: 'royal_chest',
    description: 'contains 1 random gear (min. rare) with higher epic/legendary odds.',
    obtainHint: 'star shard shop (160 shards)',
  ),
  CodexItemDefinition(
    id: 'weapon_crate',
    name: 'weapon crate',
    spriteId: 'weapon_crate',
    description: 'contains 1 guaranteed weapon (min. uncommon).',
    obtainHint: 'star shard shop (65 shards)',
  ),
  CodexItemDefinition(
    id: 'armor_crate',
    name: 'armor crate',
    spriteId: 'armor_crate',
    description: 'contains 1 guaranteed armor (min. uncommon).',
    obtainHint: 'star shard shop (65 shards)',
  ),
  CodexItemDefinition(
    id: 'charm_crate',
    name: 'charm crate',
    spriteId: 'charm_crate',
    description: 'contains 1 guaranteed charm (min. uncommon).',
    obtainHint: 'star shard shop (65 shards)',
  ),
  CodexItemDefinition(
    id: 'companion_crate',
    name: 'companion crate',
    spriteId: 'companion_crate',
    description: 'contains 1 guaranteed companion (min. uncommon).',
    obtainHint: 'star shard shop (65 shards)',
  ),
  CodexItemDefinition(
    id: 'exp_potion',
    name: 'exp starlight potion',
    spriteId: 'exp_potion',
    description: 'immediately grants +60 exp to your hero.',
    obtainHint: 'star shard shop (30 shards)',
  ),
  CodexItemDefinition(
    id: 'grand_exp_elixir',
    name: 'grand starlight elixir',
    spriteId: 'grand_exp_elixir',
    description: 'immediately grants +150 exp to your hero.',
    obtainHint: 'star shard shop (70 shards)',
  ),
  CodexItemDefinition(
    id: 'job_scroll',
    name: 'job awakening scroll',
    spriteId: 'job_scroll',
    description: 'rerolls your lv. 5+ hero into a different cozy rpg job.',
    obtainHint: 'star shard shop (120 shards)',
  ),
  CodexItemDefinition(
    id: 'flower_treat',
    name: 'flower petal treat',
    spriteId: 'flower_treat',
    description: 'cozy snack from your garden that boosts companion bond (+35 exp).',
    obtainHint: 'harvest thriving flowers in garden (+2 per harvest) or bounties',
  ),
];

String obtainHintForPlant(FlowerSpecies species) =>
    'plant gacha: ${species.rarity.label} seed pool';

String obtainHintForGear(GearTemplate template) {
  final recipe = findFusionRecipeForResult(template.templateId);
  if (recipe != null) {
    return 'fusion recipe: ${recipe.ingredientA.name} + ${recipe.ingredientB.name}';
  }
  final setPart = template.setId != null ? ' · ${template.setId} set' : '';
  final rarity = template.dropRarity;
  if (rarity != null) {
    final sources = rarity == GearRarity.common
        ? 'tasks or dungeon'
        : 'tasks, battles or shop crates';
    return '${rarity.label} drop · $sources$setPart';
  }
  return 'drop: tasks, dungeon, raid, or shop crates$setPart';
}

class CodexBossDefinition {
  const CodexBossDefinition({
    required this.id,
    required this.name,
    required this.spriteId,
    required this.modeLabel,
    required this.description,
    required this.dropsSummary,
  });

  final String id;
  final String name;
  final String spriteId;
  final String modeLabel;
  final String description;
  final String dropsSummary;
}

const List<CodexBossDefinition> kCodexBosses = [
  CodexBossDefinition(
    id: 'sleepy_slime',
    name: 'sleepy slime',
    spriteId: 'sleepy_slime',
    modeLabel: 'dungeon stage 1',
    description: 'drowsy jelly guardian guarding the first dungeon gate.',
    dropsSummary: 'shards · dungeon key · armor · fertilizer',
  ),
  CodexBossDefinition(
    id: 'deadline_goblin',
    name: 'deadline goblin',
    spriteId: 'deadline_goblin',
    modeLabel: 'dungeon stage 2',
    description: 'frantic clock-chasing trickster hoarding sharp blades.',
    dropsSummary: 'shards · dungeon key · weapon · fertilizer',
  ),
  CodexBossDefinition(
    id: 'midnight_overthinker',
    name: 'midnight overthinker',
    spriteId: 'midnight_overthinker',
    modeLabel: 'dungeon stage 3',
    description: 'swirling 2am phantom woven from tangled thoughts.',
    dropsSummary: 'shards · star prism · charm · fertilizer',
  ),
  CodexBossDefinition(
    id: 'burnout_dragon',
    name: 'burnout dragon',
    spriteId: 'burnout_dragon',
    modeLabel: 'dungeon stage 4',
    description: 'fiery drake awakened by long streaks without rest.',
    dropsSummary: 'shards · raid key · companion · fertilizer',
  ),
  CodexBossDefinition(
    id: 'eclipse_seraph',
    name: 'eclipse seraph',
    spriteId: 'eclipse_seraph',
    modeLabel: 'dungeon stage 5',
    description: 'radiant celestial warden at the summit of the weekly dungeon.',
    dropsSummary: 'shards · star prism · raid key · rare+ weapon/armor',
  ),
  CodexBossDefinition(
    id: 'weekly_chaos_insomnia',
    name: 'chaos insomnia lord',
    spriteId: 'weekly_chaos_insomnia',
    modeLabel: 'weekly raid boss',
    description: 'persistent moonlit titan whose hp carries across raids each week.',
    dropsSummary: 'shards · prism · job scroll · rare+ gear · fertilizer',
  ),
  CodexBossDefinition(
    id: 'tower_starlight_seraph',
    name: 'starlight seraph',
    spriteId: 'eclipse_seraph',
    modeLabel: 'tower boss · f10 / f40+',
    description: 'crowned guardian of the starlight tower tenth-floor sanctum.',
    dropsSummary: 'guaranteed epic+ gear · star prism · job scroll · shards',
  ),
  CodexBossDefinition(
    id: 'tower_astral_dragon',
    name: 'astral dragon',
    spriteId: 'burnout_dragon',
    modeLabel: 'tower boss · f20 / f50+',
    description: 'constellation wyrm roaring across the upper tower clouds.',
    dropsSummary: 'guaranteed epic+ gear · star prism · job scroll · shards',
  ),
  CodexBossDefinition(
    id: 'tower_eclipse_sovereign',
    name: 'eclipse sovereign',
    spriteId: 'weekly_chaos_insomnia',
    modeLabel: 'tower boss · f30 / f60+',
    description: 'ancient ruler of the endless starlight pinnacle.',
    dropsSummary: 'guaranteed epic+ gear · star prism · job scroll · shards',
  ),
];
