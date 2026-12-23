import 'dart:math' as math;

part 'rpg_gear_models.dart';
part 'gear_collection.dart';
part 'rpg_boss_models.dart';
part 'rpg_bounty_shop_models.dart';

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
