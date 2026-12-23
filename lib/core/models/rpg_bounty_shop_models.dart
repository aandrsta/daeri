part of 'rpg_models.dart';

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
  grandExpElixir,
  flowerTreatPack,
  jobScroll,
}

class ShopItemDefinition {
  const ShopItemDefinition({
    required this.type,
    required this.name,
    required this.description,
    required this.costShards,
    required this.emoji,
    required this.dailyLimit,
  });

  final ShopItemType type;
  final String name;
  final String description;
  final int costShards;
  final String emoji;
  final int dailyLimit;
}

const List<ShopItemDefinition> kShopItems = [
  ShopItemDefinition(
    type: ShopItemType.mysteryGearBox,
    name: 'mystery gear box',
    description: '1 random gear (min. uncommon, rare/epic/legendary chance)',
    costShards: 55,
    emoji: '🎁',
    dailyLimit: 3,
  ),
  ShopItemDefinition(
    type: ShopItemType.royalStarChest,
    name: 'royal star chest',
    description: '1 random gear (min. rare, higher epic/legendary odds)',
    costShards: 160,
    emoji: '👑',
    dailyLimit: 1,
  ),
  ShopItemDefinition(
    type: ShopItemType.weaponCrate,
    name: 'weapon crate',
    description: '1 guaranteed weapon (min. uncommon)',
    costShards: 65,
    emoji: '⚔️',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.armorCrate,
    name: 'armor crate',
    description: '1 guaranteed armor (min. uncommon)',
    costShards: 65,
    emoji: '🛡️',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.charmCrate,
    name: 'charm crate',
    description: '1 guaranteed charm (min. uncommon)',
    costShards: 65,
    emoji: '🔮',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.companionCrate,
    name: 'companion crate',
    description: '1 guaranteed companion (min. uncommon)',
    costShards: 65,
    emoji: '🐾',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.starPrism,
    name: 'star prism',
    description: 'catalyst required for named gear & companion fusion',
    costShards: 50,
    emoji: '💎',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.fertilizerTicket,
    name: 'garden fertilizer',
    description: '+1 fertilizer ticket (+3 growth or reroll seed)',
    costShards: 55,
    emoji: '🎟️',
    dailyLimit: 3,
  ),
  ShopItemDefinition(
    type: ShopItemType.dungeonKey,
    name: 'dungeon key',
    description: '+1 dungeon key (max 20) to enter dungeon stages',
    costShards: 12,
    emoji: '🔑',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.raidKey,
    name: 'raid key',
    description: '+1 raid key (max 10) to challenge weekly raid boss',
    costShards: 45,
    emoji: '🗝️',
    dailyLimit: 1,
  ),
  ShopItemDefinition(
    type: ShopItemType.expPotion,
    name: 'exp starlight potion',
    description: 'grants +60 exp immediately to your hero',
    costShards: 30,
    emoji: '🧪',
    dailyLimit: 3,
  ),
  ShopItemDefinition(
    type: ShopItemType.grandExpElixir,
    name: 'grand starlight elixir',
    description: 'grants +150 exp immediately to your hero',
    costShards: 70,
    emoji: '⚗️',
    dailyLimit: 2,
  ),
  ShopItemDefinition(
    type: ShopItemType.flowerTreatPack,
    name: 'flower petal treat',
    description: '+1 flower treat (+35 bond exp for equipped companion)',
    costShards: 35,
    emoji: '🍡',
    dailyLimit: 3,
  ),
  ShopItemDefinition(
    type: ShopItemType.jobScroll,
    name: 'job awakening scroll',
    description: 'reroll your hero job (lv. 5+ required, guaranteed different)',
    costShards: 120,
    emoji: '📜',
    dailyLimit: 1,
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// Gear Set Bonuses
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
      'mint_kitten' ||
      'drizzle_hare' ||
      'azalea_fox' ||
      'cherry_robin' ||
      'jade_kingfisher' ||
      'vernal_moon_hare' =>
        CompanionSupportType.heal,
      'oat_bunny' ||
      'spark_fox' ||
      'comet_chick' ||
      'crater_rabbit' ||
      'nebula_hare' ||
      'marigold_fox' =>
        CompanionSupportType.shards,
      'fog_cub' ||
      'toffee_tabby' ||
      'cosmic_panda' ||
      'orchard_guardian' =>
        CompanionSupportType.guard,
      'dusk_finch' ||
      'plum_bear' ||
      'cirrus_lynx' ||
      'bamboo_vixen' ||
      'eclipse_cat' ||
      'celestial_lynx' =>
        CompanionSupportType.crit,
      'mochi_bunny' ||
      'sprout_spirit' ||
      'strawberry_frog' ||
      'berry_dryad' =>
        CompanionSupportType.heal,
      'sleepy_kitten' ||
      'teacup_fox' ||
      'astral_lynx' ||
      'sakura_kitsune' ||
      'peach_shiba' =>
        CompanionSupportType.crit,
      'cloud_puppy' ||
      'bumble_bee' ||
      'cloud_mochi_spirit' ||
      'honey_cloud_bear' =>
        CompanionSupportType.guard,
      'star_owl' || 'lunar_moth' || 'star_jellyfish' =>
        CompanionSupportType.shards,
      _ => CompanionSupportType.heal,
    };

String companionQuoteFor(String templateId) => switch (templateId) {
      'mint_kitten' => 'i kept a warm leaf for you.',
      'oat_bunny' => 'look under the crumbs!',
      'fog_cub' => 'stay close. i know the way.',
      'dusk_finch' => 'a little to the left!',
      'spark_fox' => 'one more spark for our jar.',
      'toffee_tabby' => 'no paws past this line.',
      'drizzle_hare' => 'a warm towel for you!',
      'plum_bear' => 'wait for it to drop.',
      'comet_chick' => 'my pockets are glowing!',
      'azalea_fox' => 'smell the flowers with me.',
      'cirrus_lynx' => 'i see a gap in their armor.',
      'crater_rabbit' => 'try digging over here!',
      'cosmic_panda' => 'behind me, little star.',
      'cherry_robin' => 'breathe in with the sunrise.',
      'bamboo_vixen' => 'quiet feet, quick paws!',
      'eclipse_cat' => 'i can see in the dark.',
      'nebula_hare' => 'we found a whole galaxy.',
      'orchard_guardian' => 'rest here under my paws.',
      'jade_kingfisher' => 'one sip and we fly again.',
      'marigold_fox' => 'follow the golden trail.',
      'celestial_lynx' => 'the stars say strike now!',
      'vernal_moon_hare' => 'the first bloom is yours.',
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
      'peach_shiba' => 'arf! i saved a warm spot beside your desk~',
      'star_jellyfish' => 'floating softly through midnight starlight...',
      'honey_cloud_bear' => 'warm honey hugs keep every boss away!',
      _ => 'cheering for you every day!',
    };

// ─────────────────────────────────────────────────────────────────────────────
// Weekly Dungeon Modifiers & Endless Starlight Tower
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
