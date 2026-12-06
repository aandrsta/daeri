import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class BadgesScreen extends StatefulWidget {
  const BadgesScreen({super.key});

  @override
  State<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends State<BadgesScreen> {
  BadgeCategory? _selectedCategory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        syncAndEvaluateBadges(context, showToast: false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final badges = context.watch<BadgeProvider>();
    final input = badges.lastInput;

    final items = _selectedCategory == null
        ? kBadgeCatalog
        : kBadgeCatalog.where((b) => b.category == _selectedCategory).toList();

    final progress = badges.totalCount == 0
        ? 0.0
        : badges.unlockedCount / badges.totalCount;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('achievements'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          // Summary Header Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.study.withAlpha(115),
                  AppColors.dustyRose.withAlpha(95),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.roseDark.withAlpha(110),
                width: 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🏆', style: TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${badges.unlockedCount} / ${badges.totalCount} achievements',
                            style: AppTextStyles.titleLarge.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${badges.earnedPoints} / ${badges.totalPoints} pts · pin up to ${BadgeProvider.maxPinnedBadges} to profile',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 9,
                    backgroundColor: Colors.white.withAlpha(180),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.roseDark,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Category Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _CategoryChip(
                  label: 'all',
                  selected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                ...BadgeCategory.values.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _CategoryChip(
                      label: cat.label,
                      selected: _selectedCategory == cat,
                      onTap: () => setState(() => _selectedCategory = cat),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          ...items.map((badge) {
            final unlocked = badges.unlockedInfo(badge.id);
            final isUnlocked = unlocked != null;
            final current = badges.currentProgressFor(badge.id, input);
            final clamped = current.clamp(0, badge.target);
            final ratio = badge.target == 0 ? 1.0 : clamped / badge.target;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DaeriCard(
                color: isUnlocked
                    ? AppColors.cardBg
                    : AppColors.scaffoldBg.withAlpha(220),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isUnlocked
                            ? _categoryBg(badge.category).withAlpha(120)
                            : AppColors.divider,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Opacity(
                          opacity: isUnlocked ? 1.0 : 0.35,
                          child: Text(
                            badge.emoji,
                            style: const TextStyle(fontSize: 26),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  badge.name,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isUnlocked
                                        ? AppColors.textPrimary
                                        : AppColors.textHint,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _categoryBg(
                                    badge.category,
                                  ).withAlpha(isUnlocked ? 110 : 50),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  badge.category.label,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    fontSize: 10,
                                    color: isUnlocked
                                        ? _categoryFg(badge.category)
                                        : AppColors.textHint,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            badge.description,
                            style: AppTextStyles.caption.copyWith(
                              color: isUnlocked
                                  ? AppColors.textSecondary
                                  : AppColors.textHint,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isUnlocked)
                            Text(
                              'unlocked ${DateFormat('MMM d, yyyy').format(unlocked.unlockedAt).toLowerCase()} · +${badge.points} pts · +${badge.rewardShards} shards',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.sageDark,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          else ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: AppColors.divider,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _categoryFg(badge.category),
                                ),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$clamped / ${badge.target} · reward: +${badge.points} pts · +${badge.rewardShards} shards',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isUnlocked) ...[
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: unlocked.isPinned ? 'unpin' : 'pin to profile',
                        onPressed: () async {
                          final ok = await badges.togglePin(badge.id);
                          if (!ok && context.mounted) {
                            DaeriToast.show(
                              context,
                              message:
                                  'you can pin up to ${BadgeProvider.maxPinnedBadges} badges',
                              type: DaeriToastType.info,
                            );
                          }
                        },
                        icon: Icon(
                          unlocked.isPinned
                              ? CupertinoIcons.pin_fill
                              : CupertinoIcons.pin,
                          size: 18,
                          color: unlocked.isPinned
                              ? AppColors.roseDark
                              : AppColors.textHint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

Color _categoryBg(BadgeCategory cat) => switch (cat) {
      BadgeCategory.garden => AppColors.sage,
      BadgeCategory.journal => AppColors.dustyRose,
      BadgeCategory.health => AppColors.sky,
      BadgeCategory.quest => AppColors.lavender,
    };

Color _categoryFg(BadgeCategory cat) => switch (cat) {
      BadgeCategory.garden => AppColors.sageDark,
      BadgeCategory.journal => AppColors.roseDark,
      BadgeCategory.health => AppColors.skyDark,
      BadgeCategory.quest => AppColors.lavenderDark,
    };

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.roseDark : AppColors.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.roseDark : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelLarge.copyWith(
            fontSize: 13,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
