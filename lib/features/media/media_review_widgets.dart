import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/simple_markdown.dart';

const kMediaStatuses = [
  'watching',
  'completed',
  'on_hold',
  'dropped',
  'plan_to_watch',
];

const kSuggestedMediaTags = [
  'comfort',
  'tearjerker',
  'cozy',
  '10/10',
  'rewatchworthy',
  'masterpiece',
];

bool isScreenMediaType(String type) => type == 'anime' || type == 'film';

String mediaStatusLabel(String status, bool isScreens) {
  switch (status) {
    case 'watching':
      return isScreens ? 'watching' : 'reading';
    case 'completed':
      return 'completed';
    case 'on_hold':
      return 'on hold';
    case 'dropped':
      return 'dropped';
    case 'plan_to_watch':
      return isScreens ? 'plan to watch' : 'plan to read';
    default:
      return status.toLowerCase();
  }
}

String mediaUnitLabel(String type) {
  switch (type) {
    case 'film':
      return 'min';
    case 'book':
      return 'pages';
    case 'manga':
      return 'ch';
    default:
      return 'eps';
  }
}

String formatMediaDate(DateTime date) {
  return DateFormat('MMM d, yyyy').format(date).toLowerCase();
}

List<String> extractMediaTags(String text, List<String> selectedTags) {
  final fromText = RegExp(r'#[A-Za-z0-9_/-]+')
      .allMatches(text)
      .map((m) => m.group(0)!.substring(1).toLowerCase());
  return {...selectedTags.map((t) => t.toLowerCase()), ...fromText}.toList();
}

/// Interactive star row (0.5–5.0, tap cycles full -> half -> clear).
class MediaStarRow extends StatelessWidget {
  const MediaStarRow({
    super.key,
    required this.rating,
    required this.onChanged,
    this.size = 24,
  });

  final double rating;
  final ValueChanged<double> onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final starNum = i + 1.0;
        IconData icon;
        if (rating >= starNum) {
          icon = Icons.star_rounded;
        } else if (rating >= starNum - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            if (rating == starNum) {
              onChanged(starNum - 0.5);
            } else if (rating == starNum - 0.5) {
              onChanged(0);
            } else {
              onChanged(starNum);
            }
          },
          child: Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Icon(
              icon,
              size: size,
              color: rating > i + 0.1
                  ? const Color(0xFFF6B73C)
                  : AppColors.textHint,
            ),
          ),
        );
      }),
    );
  }
}

class _UserAvatarCircle extends StatelessWidget {
  const _UserAvatarCircle({required this.settings});
  final SettingsProvider settings;

  @override
  Widget build(BuildContext context) {
    final hasFile =
        settings.avatarImagePath.isNotEmpty &&
        File(settings.avatarImagePath).existsSync();
    return Container(
      width: 38,
      height: 38,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.dustyRose, AppColors.lavender],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasFile
          ? Image.file(File(settings.avatarImagePath), fit: BoxFit.cover)
          : Center(
              child: Text(
                settings.avatarEmoji.isNotEmpty
                    ? settings.avatarEmoji
                    : (settings.displayName.isEmpty
                              ? 'd'
                              : settings.displayName[0])
                          .toLowerCase(),
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ),
    );
  }
}

/// Daet-style saved review card.
class MediaReviewDaetCard extends StatelessWidget {
  const MediaReviewDaetCard({
    super.key,
    required this.entry,
    required this.settings,
    required this.onEdit,
    required this.onDelete,
  });

  final MediaEntry entry;
  final SettingsProvider settings;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isScreens = isScreenMediaType(entry.type);
    final unit = mediaUnitLabel(entry.type);
    final dateVerb = isScreens ? 'watched on' : 'read on';
    final displayDate = entry.finishedAt ?? entry.startedAt ?? entry.updatedAt;
    final hasRating = entry.rating != null && entry.rating! > 0;
    final reviewText = (entry.review ?? '').trim();

    final metaParts = <String>[
      mediaStatusLabel(entry.status, isScreens),
      if (entry.isRewatch)
        '${isScreens ? 'rewatch' : 'reread'} #${entry.rewatchCount > 0 ? entry.rewatchCount : 1}',
      if (entry.total != null && entry.total! > 0)
        '${entry.progress}/${entry.total} $unit'
      else if (entry.progress > 0)
        '${entry.progress} $unit',
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _UserAvatarCircle(settings: settings),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: name, @handle, date & rating
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            settings.displayName.toLowerCase(),
                            style: AppTextStyles.titleMedium.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            settings.nickname.toLowerCase(),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    if (hasRating)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6B73C).withAlpha(38),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '★ ${entry.rating!.toStringAsFixed(1)}',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: const Color(0xFFC48B16),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '$dateVerb ${formatMediaDate(displayDate)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),

                // Review body
                if (reviewText.isNotEmpty)
                  SimpleMarkdownText(content: reviewText)
                else
                  Text(
                    'logged without written notes ✨',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textHint,
                      fontStyle: FontStyle.italic,
                    ),
                  ),

                // Tags
                if (entry.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: entry.tags
                        .map(
                          (t) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.lavender.withAlpha(65),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '#${t.toLowerCase()}',
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.lavenderDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],

                // Metadata chip + subtle actions
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.scaffoldBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          metaParts.join(' · '),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'edit review',
                      onPressed: onEdit,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        CupertinoIcons.pencil,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'delete review',
                      onPressed: onDelete,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        CupertinoIcons.trash,
                        size: 17,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Daet-style comment composer card for adding or editing a media review.
class MediaReviewComposerCard extends StatelessWidget {
  const MediaReviewComposerCard({
    super.key,
    required this.settings,
    required this.mediaType,
    required this.rating,
    required this.onRatingChanged,
    required this.reviewController,
    required this.status,
    required this.onStatusChanged,
    required this.progress,
    required this.total,
    required this.onProgressChanged,
    required this.isRewatch,
    required this.rewatchCount,
    required this.onRewatchChanged,
    required this.onRewatchCountChanged,
    required this.startedAt,
    required this.finishedAt,
    required this.onPickStartedAt,
    required this.onClearStartedAt,
    required this.onPickFinishedAt,
    required this.onSetFinishedToday,
    required this.selectedTags,
    required this.onToggleTag,
    required this.saving,
    required this.canSubmit,
    required this.submitLabel,
    required this.onSubmit,
    this.onCancelEdit,
  });

  final SettingsProvider settings;
  final String mediaType;
  final double rating;
  final ValueChanged<double> onRatingChanged;
  final TextEditingController reviewController;
  final String status;
  final ValueChanged<String> onStatusChanged;
  final int progress;
  final int? total;
  final ValueChanged<int> onProgressChanged;
  final bool isRewatch;
  final int rewatchCount;
  final ValueChanged<bool> onRewatchChanged;
  final ValueChanged<int> onRewatchCountChanged;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final VoidCallback onPickStartedAt;
  final VoidCallback onClearStartedAt;
  final VoidCallback onPickFinishedAt;
  final VoidCallback onSetFinishedToday;
  final List<String> selectedTags;
  final ValueChanged<String> onToggleTag;
  final bool saving;
  final bool canSubmit;
  final String submitLabel;
  final VoidCallback onSubmit;
  final VoidCallback? onCancelEdit;

  @override
  Widget build(BuildContext context) {
    final isScreens = isScreenMediaType(mediaType);
    final unit = mediaUnitLabel(mediaType);
    final finishedLabel = isScreens ? 'watched at' : 'read at';
    final rewatchLabel = isScreens ? 'rewatch' : 'reread';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.dustyRose.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: avatar + inline stars + cancel (if editing)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _UserAvatarCircle(settings: settings),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        MediaStarRow(
                          rating: rating,
                          size: 24,
                          onChanged: onRatingChanged,
                        ),
                        if (rating > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            rating.toStringAsFixed(1),
                            style: AppTextStyles.labelSmall.copyWith(
                              color: const Color(0xFFC48B16),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      'tap stars to rate (half-stars supported)',
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              if (onCancelEdit != null)
                TextButton(
                  onPressed: onCancelEdit,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('cancel'),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Borderless soft comment TextField
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: reviewController,
              maxLines: 5,
              minLines: 3,
              style: AppTextStyles.bodyLarge.copyWith(height: 1.45),
              decoration: const InputDecoration(
                hintText: 'leave your thoughts on this... #comfort',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Status pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kMediaStatuses.map((s) {
                final active = status == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => onStatusChanged(s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.dustyRose
                            : AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active
                              ? AppColors.roseDark
                              : AppColors.divider,
                        ),
                      ),
                      child: Text(
                        mediaStatusLabel(s, isScreens),
                        style: AppTextStyles.labelSmall.copyWith(
                          color: active
                              ? AppColors.roseDark
                              : AppColors.textSecondary,
                          fontWeight: active
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Progress stepper + Rewatch toggle
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Progress stepper
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: progress > 0
                          ? () => onProgressChanged(progress - 1)
                          : null,
                      child: Icon(
                        CupertinoIcons.minus_circle,
                        size: 18,
                        color: progress > 0
                            ? AppColors.roseDark
                            : AppColors.textHint,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      total != null && total! > 0
                          ? '$progress / $total $unit'
                          : '$progress $unit',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        final max = total ?? 99999;
                        if (progress < max) {
                          onProgressChanged(progress + 1);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dustyRose.withAlpha(110),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+1',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.roseDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Rewatch / Reread toggle + counter
              GestureDetector(
                onTap: () => onRewatchChanged(!isRewatch),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isRewatch
                        ? AppColors.lavender.withAlpha(90)
                        : AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isRewatch
                          ? AppColors.lavenderDark
                          : AppColors.divider,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.repeat,
                        size: 13,
                        color: isRewatch
                            ? AppColors.lavenderDark
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isRewatch
                            ? '$rewatchLabel #${rewatchCount > 0 ? rewatchCount : 1}'
                            : rewatchLabel,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: isRewatch
                              ? AppColors.lavenderDark
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isRewatch) ...[
                GestureDetector(
                  onTap: () => onRewatchCountChanged(
                    (rewatchCount > 0 ? rewatchCount : 1) + 1,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lavender.withAlpha(65),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '+1x',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.lavenderDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),

          // Dates: watched at / read at + today quick button + optional started at
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onTap: onPickFinishedAt,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        CupertinoIcons.calendar,
                        size: 13,
                        color: AppColors.roseDark,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        finishedAt != null
                            ? '$finishedLabel: ${formatMediaDate(finishedAt!)}'
                            : '$finishedLabel: not set',
                        style: AppTextStyles.labelSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              GestureDetector(
                onTap: onSetFinishedToday,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(80),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'today',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onPickStartedAt,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        startedAt != null
                            ? 'started: ${formatMediaDate(startedAt!)}'
                            : 'started: optional',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (startedAt != null) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: onClearStartedAt,
                          child: const Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 13,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Quick mood/tags
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: kSuggestedMediaTags.map((tag) {
                final selected = selectedTags.contains(tag);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => onToggleTag(tag),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.lavender.withAlpha(110)
                            : AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.lavenderDark
                              : AppColors.divider,
                        ),
                      ),
                      child: Text(
                        '#$tag',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: selected
                              ? AppColors.lavenderDark
                              : AppColors.textSecondary,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          // Bottom action bar with compact pill button
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                onPressed: (!canSubmit || saving) ? null : onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                ),
                child: Text(saving ? 'saving...' : submitLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
