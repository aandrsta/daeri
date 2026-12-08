import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/providers.dart';
import '../widgets/daeri_toast.dart';
import '../widgets/raid_key_popup.dart';

T? _maybeRead<T>(BuildContext context) {
  try {
    return Provider.of<T>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

BadgeProgressInput buildBadgeSnapshot(BuildContext context) {
  final plant = _maybeRead<PlantProvider>(context);
  final journal = _maybeRead<JournalProvider>(context);
  final todos = _maybeRead<TodoProvider>(context);
  final habits = _maybeRead<HabitProvider>(context);
  final rpg = _maybeRead<RpgProvider>(context);

  final entries = journal?.entries ?? const [];
  final withSong = entries
      .where((e) => e.songTitle != null && e.songTitle!.isNotEmpty)
      .length;
  final withVoice = entries
      .where((e) => e.voiceNotePath != null && e.voiceNotePath!.isNotEmpty)
      .length;
  final withPhoto = entries.where((e) => e.imagePaths.isNotEmpty).length;

  final completedTodos =
      todos?.todos.where((t) => t.isDone).length ?? 0;

  var bestHabitStreak = 0;
  if (habits != null) {
    for (final h in habits.habits) {
      final streak = habits.longestStreak(h.id);
      if (streak > bestHabitStreak) bestHabitStreak = streak;
    }
  }

  final hasRarePlusHarvest = (plant?.harvests ?? const []).any(
    (h) => h.rarity != FlowerRarity.common,
  );

  return BadgeProgressInput(
    plantTotalWaters: plant?.totalWatersAllTime ?? 0,
    plantBestStreak: plant?.bestStreak ?? 0,
    plantTotalHarvests: plant?.totalHarvests ?? 0,
    unlockedFlowerSpeciesCount: plant?.unlockedSpeciesCount ?? 0,
    hasRareOrHigherHarvest: hasRarePlusHarvest,
    journalCount: entries.length,
    journalWithSongCount: withSong,
    journalWithVoiceCount: withVoice,
    journalWithPhotoCount: withPhoto,
    completedTodosCount: completedTodos,
    bestHabitStreak: bestHabitStreak,
    activeHabitsCount: habits?.habits.length ?? 0,
    rpgTotalGearCount: rpg?.gear.length ?? 0,
    rpgEquippedSlotsCount: rpg?.equippedSlotsCount ?? 0,
    rpgHighestStage: rpg?.highestStage ?? 0,
    rpgWeeklyBossDefeats: rpg?.weeklyBossDefeats ?? 0,
    rpgHasLegendaryGear: rpg?.hasLegendaryGear ?? false,
  );
}

Future<void> syncAndEvaluateBadges(
  BuildContext context, {
  bool showToast = true,
}) async {
  final badges = _maybeRead<BadgeProvider>(context);
  final rpg = _maybeRead<RpgProvider>(context);
  final plant = _maybeRead<PlantProvider>(context);

  if (badges == null) return;
  final snapshot = buildBadgeSnapshot(context);
  final newlyUnlocked = await badges.checkAndUnlock(snapshot);

  if (rpg != null) {
    if (newlyUnlocked.isNotEmpty) {
      final bonusShards = newlyUnlocked.fold<int>(
        0,
        (sum, b) => sum + b.rewardShards,
      );
      await rpg.grantStarShards(bonusShards);
    }
    final hasBouquet = plant?.hasActiveBouquet ?? false;
    final bouquetBuff = plant?.bouquet.buff;
    rpg.updatePassiveBonuses(
      unlockedSpeciesCount: plant?.unlockedSpeciesCount ?? 0,
      unlockedBadgesCount: badges.unlockedCount,
      bouquetCritBonus: hasBouquet && bouquetBuff == BouquetBuffType.crit ? 2 : 0,
      bouquetExpBonusPercent:
          hasBouquet && bouquetBuff == BouquetBuffType.exp ? 5 : 0,
    );
  }

  if (showToast && newlyUnlocked.isNotEmpty && context.mounted) {
    final first = newlyUnlocked.first;
    final extra =
        newlyUnlocked.length > 1 ? ' (+${newlyUnlocked.length - 1} more)' : '';
    DaeriToast.show(
      context,
      message:
          'achievement unlocked: ${first.name} (+${first.points} pts · +${first.rewardShards} shards)$extra',
    );
  }
}

Future<void> trackBounty(BuildContext context, BountyType type) async {
  final rpg = _maybeRead<RpgProvider>(context);
  if (rpg != null) {
    await rpg.incrementBountyProgress(type);
  }
}

Future<void> recordCodexGear(BuildContext context, RpgGear gear) async {
  final codex = _maybeRead<CodexProvider>(context);
  if (codex != null) {
    await codex.recordGear(gear);
  }
}

Future<void> recordCodexPlant(BuildContext context, HarvestedPlant harvest) async {
  final codex = _maybeRead<CodexProvider>(context);
  if (codex != null) {
    await codex.recordPlant(harvest);
  }
}

Future<void> recordCodexItem(
  BuildContext context,
  String itemId, {
  int amount = 1,
}) async {
  final codex = _maybeRead<CodexProvider>(context);
  if (codex != null && amount > 0) {
    await codex.recordItem(itemId, amount: amount);
  }
}

Future<void> handleTaskCompletionRewards(
  BuildContext context,
  String claimKey, {
  bool isHighPriorityTodo = false,
}) async {
  final rpg = _maybeRead<RpgProvider>(context);
  final plant = _maybeRead<PlantProvider>(context);
  final codex = _maybeRead<CodexProvider>(context);
  RpgRewardResult? reward;
  if (rpg != null) {
    reward = await rpg.claimTaskReward(claimKey);
    if (claimKey.startsWith('todo_')) {
      await rpg.incrementBountyProgress(BountyType.completeTodo);
      if (isHighPriorityTodo) {
        await rpg.incrementBountyProgress(BountyType.clearHighPriorityTodo);
      }
    } else if (claimKey.startsWith('habit_')) {
      await rpg.incrementBountyProgress(BountyType.completeHabit);
    }

    if (reward.claimed) {
      if (reward.morningMistGained > 0 && plant != null) {
        await plant.grantMorningMist(reward.morningMistGained);
      }
      if (reward.sunbeamBottlesGained > 0 && plant != null) {
        await plant.grantSunbeamBottle(reward.sunbeamBottlesGained);
      }
      if (codex != null) {
        if (reward.shardsGained > 0) {
          await codex.recordItem('star_shard', amount: reward.shardsGained);
        }
        if (reward.dungeonKeysGained > 0) {
          await codex.recordItem('dungeon_key', amount: reward.dungeonKeysGained);
        }
        if (reward.raidKeysGained > 0) {
          await codex.recordItem('raid_key', amount: reward.raidKeysGained);
        }
        if (reward.morningMistGained > 0) {
          await codex.recordItem('morning_mist', amount: reward.morningMistGained);
        }
        if (reward.sunbeamBottlesGained > 0) {
          await codex.recordItem(
            'sunbeam_bottle',
            amount: reward.sunbeamBottlesGained,
          );
        }
        if (reward.droppedGear != null) {
          await codex.recordGear(reward.droppedGear!);
        }
      }
    }
  }

  if (!context.mounted) return;
  await syncAndEvaluateBadges(context, showToast: false);

  if (!context.mounted) return;
  if (reward != null && reward.claimed) {
    final parts = <String>[
      '+${reward.expGained} exp',
      '+${reward.shardsGained} shards',
      if (reward.dungeonKeysGained > 0) '+${reward.dungeonKeysGained} dungeon key',
      if (reward.morningMistGained > 0) '+${reward.morningMistGained} morning mist',
      if (reward.sunbeamBottlesGained > 0)
        '+${reward.sunbeamBottlesGained} sunbeam bottle',
      if (reward.leveledUp) 'level up!',
    ];
    DaeriToast.show(context, message: parts.join(' · '));

    if (reward.droppedGear != null) {
      final g = reward.droppedGear!;
      Future.delayed(const Duration(milliseconds: 1900), () {
        if (!context.mounted) return;
        DaeriToast.show(
          context,
          message:
              'lucky drop! [${g.rarity.label}] ${g.name} (${g.summaryBonus})',
        );
      });
    }

    if (reward.raidKeysGained > 0 && rpg != null) {
      await RaidKeyPopup.show(
        context,
        currentKeys: rpg.raidKeys,
        maxKeys: RpgProvider.maxRaidKeys,
      );
    }
  }
}
