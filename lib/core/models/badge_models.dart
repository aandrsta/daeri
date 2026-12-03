enum BadgeCategory {
  garden,
  journal,
  health,
  quest;

  String get label => name;
}

class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.category,
    required this.target,
    this.points = 10,
    this.rewardShards = 15,
  });

  final String id;
  final String name;
  final String description;
  final String emoji;
  final BadgeCategory category;
  final int target;
  final int points;
  final int rewardShards;
}

class UnlockedBadge {
  const UnlockedBadge({
    required this.badgeId,
    required this.unlockedAt,
    this.isPinned = false,
  });

  final String badgeId;
  final DateTime unlockedAt;
  final bool isPinned;

  UnlockedBadge copyWith({bool? isPinned}) => UnlockedBadge(
        badgeId: badgeId,
        unlockedAt: unlockedAt,
        isPinned: isPinned ?? this.isPinned,
      );

  factory UnlockedBadge.fromMap(Map<String, dynamic> map) => UnlockedBadge(
        badgeId: map['badge_id'] as String,
        unlockedAt: DateTime.fromMillisecondsSinceEpoch(
          map['unlocked_at'] as int,
        ),
        isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      );

  Map<String, dynamic> toMap() => {
        'badge_id': badgeId,
        'unlocked_at': unlockedAt.millisecondsSinceEpoch,
        'is_pinned': isPinned ? 1 : 0,
      };
}

class BadgeProgressInput {
  const BadgeProgressInput({
    this.plantTotalWaters = 0,
    this.plantBestStreak = 0,
    this.plantTotalHarvests = 0,
    this.unlockedFlowerSpeciesCount = 0,
    this.hasRareOrHigherHarvest = false,
    this.journalCount = 0,
    this.journalWithSongCount = 0,
    this.journalWithVoiceCount = 0,
    this.journalWithPhotoCount = 0,
    this.completedTodosCount = 0,
    this.bestHabitStreak = 0,
    this.activeHabitsCount = 0,
    this.rpgTotalGearCount = 0,
    this.rpgEquippedSlotsCount = 0,
    this.rpgHighestStage = 0,
    this.rpgWeeklyBossDefeats = 0,
    this.rpgHasLegendaryGear = false,
  });

  final int plantTotalWaters;
  final int plantBestStreak;
  final int plantTotalHarvests;
  final int unlockedFlowerSpeciesCount;
  final bool hasRareOrHigherHarvest;

  final int journalCount;
  final int journalWithSongCount;
  final int journalWithVoiceCount;
  final int journalWithPhotoCount;

  final int completedTodosCount;
  final int bestHabitStreak;
  final int activeHabitsCount;

  final int rpgTotalGearCount;
  final int rpgEquippedSlotsCount;
  final int rpgHighestStage;
  final int rpgWeeklyBossDefeats;
  final bool rpgHasLegendaryGear;
}

const List<BadgeDefinition> kBadgeCatalog = [
  // Garden (5)
  BadgeDefinition(
    id: 'first_sprout',
    name: 'first sprout',
    description: 'water your little plant 3 times to grow a sprout.',
    emoji: '🌱',
    category: BadgeCategory.garden,
    target: 3,
    points: 10,
    rewardShards: 10,
  ),
  BadgeDefinition(
    id: 'green_thumb',
    name: 'green thumb',
    description: 'reach a 7-day plant watering streak.',
    emoji: '💧',
    category: BadgeCategory.garden,
    target: 7,
    points: 20,
    rewardShards: 20,
  ),
  BadgeDefinition(
    id: 'first_harvest',
    name: 'first harvest',
    description: 'harvest your very first blooming flower.',
    emoji: '🌸',
    category: BadgeCategory.garden,
    target: 1,
    points: 20,
    rewardShards: 20,
  ),
  BadgeDefinition(
    id: 'rare_bloom',
    name: 'rare bloom',
    description: 'harvest a rare, epic, or secret flower.',
    emoji: '🪻',
    category: BadgeCategory.garden,
    target: 1,
    points: 30,
    rewardShards: 30,
  ),
  BadgeDefinition(
    id: 'flower_collector',
    name: 'flower collector',
    description: 'unlock all 9 flower species in your herbarium.',
    emoji: '🌺',
    category: BadgeCategory.garden,
    target: 9,
    points: 50,
    rewardShards: 60,
  ),

  // Journal (5)
  BadgeDefinition(
    id: 'dear_diary',
    name: 'dear diary',
    description: 'post your very first daet.',
    emoji: '✍️',
    category: BadgeCategory.journal,
    target: 1,
    points: 10,
    rewardShards: 10,
  ),
  BadgeDefinition(
    id: 'storyteller',
    name: 'storyteller',
    description: 'write 25 daets in your journal.',
    emoji: '📖',
    category: BadgeCategory.journal,
    target: 25,
    points: 30,
    rewardShards: 35,
  ),
  BadgeDefinition(
    id: 'music_soul',
    name: 'music soul',
    description: 'attach songs to 5 different daets.',
    emoji: '🎵',
    category: BadgeCategory.journal,
    target: 5,
    points: 20,
    rewardShards: 20,
  ),
  BadgeDefinition(
    id: 'voice_keeper',
    name: 'voice keeper',
    description: 'record 5 daets with voice notes.',
    emoji: '🎙️',
    category: BadgeCategory.journal,
    target: 5,
    points: 20,
    rewardShards: 20,
  ),
  BadgeDefinition(
    id: 'memory_keeper',
    name: 'memory keeper',
    description: 'share 5 daets with photos attached.',
    emoji: '📸',
    category: BadgeCategory.journal,
    target: 5,
    points: 20,
    rewardShards: 20,
  ),

  // Health & Habits (5)
  BadgeDefinition(
    id: 'task_starter',
    name: 'task starter',
    description: 'complete 10 to-dos on your list.',
    emoji: '📝',
    category: BadgeCategory.health,
    target: 10,
    points: 15,
    rewardShards: 15,
  ),
  BadgeDefinition(
    id: 'productivity_queen',
    name: 'productivity queen',
    description: 'complete 50 to-dos on your list.',
    emoji: '👑',
    category: BadgeCategory.health,
    target: 50,
    points: 40,
    rewardShards: 50,
  ),
  BadgeDefinition(
    id: 'habit_builder',
    name: 'habit builder',
    description: 'keep a 7-day streak on any habit.',
    emoji: '🔥',
    category: BadgeCategory.health,
    target: 7,
    points: 20,
    rewardShards: 25,
  ),
  BadgeDefinition(
    id: 'unstoppable',
    name: 'unstoppable',
    description: 'keep a 30-day streak on any habit.',
    emoji: '⚡',
    category: BadgeCategory.health,
    target: 30,
    points: 50,
    rewardShards: 60,
  ),
  BadgeDefinition(
    id: 'well_rounded',
    name: 'well rounded',
    description: 'track at least 3 active daily habits.',
    emoji: '🌷',
    category: BadgeCategory.health,
    target: 3,
    points: 15,
    rewardShards: 15,
  ),

  // Daeri Quest (5)
  BadgeDefinition(
    id: 'lucky_drop',
    name: 'lucky drop',
    description: 'find your very first piece of rpg gear.',
    emoji: '✨',
    category: BadgeCategory.quest,
    target: 1,
    points: 15,
    rewardShards: 15,
  ),
  BadgeDefinition(
    id: 'geared_up',
    name: 'geared up',
    description: 'equip all 4 equipment slots at once.',
    emoji: '🛡️',
    category: BadgeCategory.quest,
    target: 4,
    points: 25,
    rewardShards: 30,
  ),
  BadgeDefinition(
    id: 'boss_slayer',
    name: 'boss slayer',
    description: 'defeat your first dungeon boss.',
    emoji: '⚔️',
    category: BadgeCategory.quest,
    target: 1,
    points: 25,
    rewardShards: 30,
  ),
  BadgeDefinition(
    id: 'dragon_tamer',
    name: 'dragon tamer',
    description: 'clear stage 4: burnout dragon.',
    emoji: '🐉',
    category: BadgeCategory.quest,
    target: 4,
    points: 40,
    rewardShards: 50,
  ),
  BadgeDefinition(
    id: 'legendary_hero',
    name: 'legendary hero',
    description: 'defeat the weekly raid boss or obtain legendary gear.',
    emoji: '🏆',
    category: BadgeCategory.quest,
    target: 1,
    points: 50,
    rewardShards: 75,
  ),
];

BadgeDefinition? findBadgeById(String id) {
  for (final b in kBadgeCatalog) {
    if (b.id == id) return b;
  }
  return null;
}
