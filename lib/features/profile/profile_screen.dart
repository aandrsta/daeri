import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/widgets/widgets.dart';
import '../plant/bouquet_sheet.dart';
import 'daeri_digest_sheet.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _formatBirthday(String isoDate) {
    final parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate.isEmpty ? 'not set' : isoDate.toLowerCase();
    return formatMediumDate(parsed);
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
            onPressed: () => DaeriDigestSheet.show(context),
            tooltip: 'daeri digest',
            icon: const Icon(
              CupertinoIcons.sparkles,
              size: 21,
            ),
          ),
          IconButton(
            onPressed: () => context.push('/profile/edit'),
            tooltip: 'edit profile',
            icon: const Icon(
              Icons.edit_rounded,
              size: 23,
            ),
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            tooltip: 'settings',
            icon: const Icon(
              CupertinoIcons.gear_solid,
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
                border: Border.all(
                  color: context.daeriColors.divider,
                  width: 1.2,
                ),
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

            // ── Cozy Flower Bouquet Display (when complete) ────────────────
            if (plant.hasActiveBouquet) ...[
              CozyBouquetShelfCard(
                compact: true,
                onTapArrange: () => context.push('/plant'),
              ),
              const SizedBox(height: 14),
            ],

            // ── 2x2 Cute Pastel Grid (1-tap shortcuts) ─────────────────────
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: context.adaptiveAspectRatio(2.25),
              children: [
                _ProfileGridTile(
                  leading: SvgPicture.asset(
                    plant.currentSvgAsset,
                    width: 34,
                    height: 34,
                  ),
                  label: 'my little plant',
                  color: AppColors.sage.withAlpha(60),
                  statusDotColor: plant.canHarvest
                      ? AppColors.sageDark
                      : (plant.isWilted ? AppColors.error : null),
                  onTap: () => context.push('/plant'),
                ),
                _ProfileGridTile(
                  leading: DaeriIconBadge(
                    icon: CupertinoIcons.rosette,
                    backgroundColor: AppColors.amberDark.withAlpha(35),
                    iconColor: AppColors.amberDark,
                    borderRadius: 18,
                  ),
                  label: 'achievements',
                  color: AppColors.study.withAlpha(85),
                  onTap: () => context.push('/achievements'),
                ),
                _ProfileGridTile(
                  leading: DaeriIconBadge(
                    icon: CupertinoIcons.photo_on_rectangle,
                    backgroundColor: AppColors.skyDark.withAlpha(35),
                    iconColor: AppColors.skyDark,
                    borderRadius: 18,
                  ),
                  label: 'uploaded media',
                  color: AppColors.sky.withAlpha(75),
                  onTap: () => context.push('/profile/media'),
                ),
                _ProfileGridTile(
                  leading: DaeriIconBadge(
                    icon: CupertinoIcons.creditcard_fill,
                    backgroundColor: AppColors.roseDark.withAlpha(30),
                    iconColor: AppColors.roseDark,
                    borderRadius: 18,
                  ),
                  label: 'expenses',
                  color: AppColors.dustyRose.withAlpha(70),
                  onTap: () => context.push('/expenses'),
                ),
              ],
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
                        color: context.daeriColors.textPrimary,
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
                        bgColor: context.daeriColors.surfaceAlt,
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
                  Text('hobbies', style: AppTextStyles.titleMedium),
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
                  Text('interests', style: AppTextStyles.titleMedium),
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
                  Text('music taste', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 12),
                  if (settings.musicInterests.isEmpty)
                    Text(
                      'add your favorite artists or songs in edit profile.',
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
              color: context.daeriColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileGridTile extends StatelessWidget {
  const _ProfileGridTile({
    required this.leading,
    required this.label,
    required this.color,
    required this.onTap,
    this.statusDotColor,
  });

  final Widget leading;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final Color? statusDotColor;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      onTap: onTap,
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              leading,
              if (statusDotColor != null)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: statusDotColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.daeriColors.cardBg,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.labelLarge.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
