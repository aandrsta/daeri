import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _formatBirthday(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate.isEmpty ? 'Not set' : isoDate;
    return DateFormat('MMM d, yyyy').format(parsed);
  }

  int? _calculateAge(String isoDate) {
    final dob = DateTime.tryParse(isoDate);
    if (dob == null) return null;
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age >= 0 ? age : null;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final plant = context.watch<PlantProvider>();
    final badges = context.watch<BadgeProvider>();
    final rpg = context.watch<RpgProvider>();
    final age = _calculateAge(settings.birthday);
    final hasPhoto =
        settings.avatarImagePath.isNotEmpty &&
        File(settings.avatarImagePath).existsSync();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'daeri',
          style: AppTextStyles.displayMedium.copyWith(
            color: AppColors.roseDark,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/profile/edit'),
            tooltip: 'edit profile',
            icon: const Icon(
              Icons.edit_rounded,
              color: AppColors.textPrimary,
              size: 24,
            ),
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            tooltip: 'settings',
            icon: const Icon(
              CupertinoIcons.gear_solid,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Hero Photo Card (Daeri Pastel Style) ──────────────────────
            Container(
              height: 320,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.divider, width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.roseDark.withAlpha(30),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasPhoto)
                    Image.file(
                      File(settings.avatarImagePath),
                      fit: BoxFit.cover,
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.dustyRose,
                            AppColors.lavender,
                            AppColors.sky,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          (settings.displayName.isEmpty
                                  ? 'D'
                                  : settings.displayName[0])
                              .toUpperCase(),
                          style: AppTextStyles.displayLarge.copyWith(
                            color: Colors.white,
                            fontSize: 72,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                  // Soft bottom scrim
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.48, 1.0],
                          colors: [
                            Colors.transparent,
                            AppColors.textPrimary.withAlpha(155),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Name, Age, Verified & Daetag
                  Positioned(
                    left: 20,
                    right: 84,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                age != null
                                    ? '${settings.displayName}, $age'
                                    : settings.displayName,
                                style: AppTextStyles.displayLarge.copyWith(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: AppColors.roseDark,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                CupertinoIcons.checkmark_alt,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          settings.nickname,
                          style: AppTextStyles.bodyLarge.copyWith(
                            color: Colors.white.withAlpha(235),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Profile Emoji Badge (dynamic background color)
                  Positioned(
                    right: 18,
                    bottom: 18,
                    child: GestureDetector(
                      onTap: () => context.push('/profile/edit'),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: settings.avatarEmojiColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            settings.avatarEmoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Virtual Plant & Streak Card ──────────────────────────────
            DaeriCard(
              onTap: () => context.push('/plant'),
              color: AppColors.sage.withAlpha(55),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  SvgPicture.asset(
                    plant.currentSvgAsset,
                    width: 46,
                    height: 46,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plant.canHarvest
                              ? 'my little plant · ready to harvest 🌸'
                              : 'my little plant · ${plant.stageLabel}',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          plant.canHarvest
                              ? '${plant.currentSpecies.name} is blooming! tap to harvest 🌸'
                              : plant.wateredToday
                              ? 'watered today · ${plant.streak}d streak · ${plant.totalHarvests} harvested'
                              : (plant.isWilted
                                    ? 'thirsty! tap to water 💧'
                                    : '${plant.currentSpecies.name} · tap to water 💧'),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Daeri Quest Hero Card ─────────────────────────────────────
            DaeriCard(
              onTap: () => context.push('/quest'),
              color: AppColors.lavender.withAlpha(65),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  const Text('⚔️', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'daeri quest · lv. ${rpg.level}',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '⚡ ${rpg.totalPower} power · 🗝️ ${rpg.raidKeys} raid key${rpg.raidKeys == 1 ? '' : 's'} · ${rpg.gear.length} gear',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Achievements Showcase Card ────────────────────────────────
            DaeriCard(
              onTap: () => context.push('/achievements'),
              color: AppColors.study.withAlpha(80),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 30)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'achievements · ${badges.unlockedCount}/${badges.totalCount} (${badges.earnedPoints} pts)',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (badges.previewBadges.isEmpty)
                          Text(
                            'tap to view achievements & earn star shards',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: badges.previewBadges
                                .map(
                                  (b) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(200),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${b.emoji} ${b.name}',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_right,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── About Me Card ─────────────────────────────────────────────
            DaeriCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('about me', style: AppTextStyles.titleMedium),
                  if (settings.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      settings.bio,
                      style: AppTextStyles.bodyLarge.copyWith(
                        height: 1.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _PastelPill(
                        icon: CupertinoIcons.gift,
                        label: _formatBirthday(settings.birthday),
                        bgColor: AppColors.cream,
                        iconColor: AppColors.roseDark,
                      ),
                      if (settings.zodiac.isNotEmpty)
                        _PastelPill(
                          icon: CupertinoIcons.sparkles,
                          label: settings.zodiac,
                          bgColor: AppColors.lavender.withAlpha(80),
                          iconColor: AppColors.lavenderDark,
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Hobbies Card ──────────────────────────────────────────────
            DaeriCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌷 hobbies', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  if (settings.hobbies.isEmpty)
                    Text(
                      'no hobbies selected yet.',
                      style: AppTextStyles.caption,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: settings.hobbies
                          .map(
                            (h) => _PastelPill(
                              label: h,
                              bgColor: AppColors.dustyRose.withAlpha(85),
                              iconColor: AppColors.roseDark,
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Interests Card ────────────────────────────────────────────
            DaeriCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('✨ interests', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  if (settings.interests.isEmpty)
                    Text(
                      'no interests selected yet.',
                      style: AppTextStyles.caption,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: settings.interests
                          .map(
                            (item) => _PastelPill(
                              label: item,
                              bgColor: AppColors.lavender.withAlpha(85),
                              iconColor: AppColors.lavenderDark,
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Music Interest Card ───────────────────────────────────────
            DaeriCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🎵 music taste', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  if (settings.musicInterests.isEmpty)
                    Text(
                      'Add your favorite artists or songs in Edit Profile.',
                      style: AppTextStyles.caption,
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: settings.musicInterests
                          .map(
                            (m) => _PastelPill(
                              icon: CupertinoIcons.music_note_2,
                              label: m,
                              bgColor: AppColors.sky.withAlpha(105),
                              iconColor: AppColors.skyDark,
                            ),
                          )
                          .toList(),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // ── Check for Updates ─────────────────────────────────────────
            DaeriCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              onTap: () => UpdateChecker.checkManual(context),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.dustyRose.withAlpha(80),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      CupertinoIcons.arrow_down_circle,
                      color: AppColors.roseDark,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'check for updates',
                          style: AppTextStyles.titleMedium.copyWith(
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'cek versi terbaru dari github releases',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_forward,
                    size: 16,
                    color: AppColors.textHint,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastelPill extends StatelessWidget {
  const _PastelPill({
    this.icon,
    required this.label,
    required this.bgColor,
    required this.iconColor,
  });

  final IconData? icon;
  final String label;
  final Color bgColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
