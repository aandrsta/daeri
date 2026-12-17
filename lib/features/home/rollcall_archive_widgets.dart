part of 'rollcall_screen.dart';

class _WeekSelectorHeader extends StatelessWidget {
  const _WeekSelectorHeader({
    required this.weekStart,
    required this.isCurrentWeek,
    required this.onPrevWeek,
    required this.onNextWeek,
    required this.onJumpToday,
  });

  final DateTime weekStart;
  final bool isCurrentWeek;
  final VoidCallback onPrevWeek;
  final VoidCallback? onNextWeek;
  final VoidCallback? onJumpToday;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final range = formatWeekRange(weekStart);

    return DaeriCard(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'previous week',
            onPressed: onPrevWeek,
            visualDensity: VisualDensity.compact,
            icon: const Icon(CupertinoIcons.chevron_left, size: 17),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  isCurrentWeek ? 'this week' : 'past week',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isCurrentWeek ? c.roseText : c.textHint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  range,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (onJumpToday != null)
            TextButton(
              onPressed: onJumpToday,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('now'),
            ),
          IconButton(
            tooltip: 'next week',
            onPressed: onNextWeek,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              CupertinoIcons.chevron_right,
              size: 17,
              color: onNextWeek == null ? c.textHint.withAlpha(110) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyPromptCard extends StatelessWidget {
  const _WeeklyPromptCard({
    required this.weekStart,
    required this.isCurrentWeek,
    required this.prompt,
    required this.onShuffle,
    required this.onCreate,
    required this.onPickGallery,
    required this.onPickUploaded,
  });

  final DateTime weekStart;
  final bool isCurrentWeek;
  final String prompt;
  final VoidCallback onShuffle;
  final VoidCallback onCreate;
  final VoidCallback onPickGallery;
  final VoidCallback onPickUploaded;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final range = formatWeekRange(weekStart, includeYear: false);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.dustyRose.withAlpha(c.isDark ? 60 : 95),
                AppColors.lavender.withAlpha(c.isDark ? 55 : 95),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppColors.dustyRose.withAlpha(c.isDark ? 120 : 180),
              width: 1.4,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  DaeriChip(
                    label: range,
                    color: c.cardBg.withAlpha(215),
                    textColor: c.textPrimary,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onShuffle,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: c.cardBg.withAlpha(215),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.shuffle,
                            size: 12,
                            color: c.roseText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'shuffle',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.roseText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: c.cardBg.withAlpha(220),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('📸', style: TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isCurrentWeek ? 'this week\'s prompt' : 'weekly prompt',
                style: AppTextStyles.caption.copyWith(
                  color: c.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                prompt,
                textAlign: TextAlign.center,
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'choose up to $kRollcallMaxPhotos photos from gallery or uploaded media',
                textAlign: TextAlign.center,
                style: AppTextStyles.captionOf(context),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(CupertinoIcons.photo_on_rectangle, size: 17),
                  label: const Text('create rollcall'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickGallery,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: c.cardBg.withAlpha(190),
                        side: BorderSide(color: c.divider),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(CupertinoIcons.photo, size: 15),
                      label: const Text('gallery'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onPickUploaded,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: c.cardBg.withAlpha(190),
                        side: BorderSide(color: c.divider),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(CupertinoIcons.collections, size: 15),
                      label: const Text('uploaded'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SundayLockedRollcallCard extends StatelessWidget {
  const _SundayLockedRollcallCard({
    required this.weekStart,
    required this.isCurrentWeek,
    required this.daysUntilSunday,
    required this.upcomingSunday,
  });

  final DateTime weekStart;
  final bool isCurrentWeek;
  final int daysUntilSunday;
  final DateTime upcomingSunday;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final range = formatWeekRange(weekStart, includeYear: false);
    final countdownLabel = daysUntilSunday <= 1
        ? 'tomorrow · ${formatShortDate(upcomingSunday)}'
        : 'in $daysUntilSunday days · ${formatShortDate(upcomingSunday)}';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.surfaceAlt,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: c.divider, width: 1.4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  DaeriChip(
                    label: range,
                    color: c.cardBg,
                    textColor: c.textPrimary,
                  ),
                  const Spacer(),
                  DaeriChip(
                    label: 'sunday only',
                    color: AppColors.lavender.withAlpha(c.isDark ? 65 : 110),
                    textColor: c.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: c.cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.divider),
                ),
                child: const Center(
                  child: Text('📷', style: TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isCurrentWeek
                    ? 'rollcall opens on sunday'
                    : 'no rollcall for this week',
                textAlign: TextAlign.center,
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              if (isCurrentWeek) ...[
                DaeriChip(
                  label: countdownLabel,
                  color: AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95),
                  textColor: c.roseText,
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'every sunday you can pick up to $kRollcallMaxPhotos photos to stack and recap your week',
                textAlign: TextAlign.center,
                style: AppTextStyles.captionOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive stacked-photo card for a weekly Rollcall: displays photos as a
/// tactile physical stack, and tapping advances to the next photo (wrapping
/// around seamlessly from the last photo back to the first).

class _RollcallStatTile extends StatelessWidget {
  const _RollcallStatTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return DaeriCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MonthlyWeeksArchiveCard extends StatelessWidget {
  const _MonthlyWeeksArchiveCard({
    required this.visibleMonth,
    required this.currentWeekStart,
    required this.rollcallProvider,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onTapFilledWeek,
    required this.onTapEmptyWeek,
  });

  final DateTime visibleMonth;
  final DateTime currentWeekStart;
  final RollcallProvider rollcallProvider;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<RollcallModel> onTapFilledWeek;
  final ValueChanged<DateTime> onTapEmptyWeek;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final monthLabel = formatMonthYear(visibleMonth, fullMonth: true);
    final weeks = RollcallProvider.weeksInMonth(
      visibleMonth.year,
      visibleMonth.month,
      maxWeekStart: currentWeekStart,
    );

    return DaeriCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onPrevMonth,
                icon: const Icon(CupertinoIcons.chevron_left, size: 17),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  monthLabel,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: onNextMonth,
                icon: const Icon(CupertinoIcons.chevron_right, size: 17),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (weeks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'upcoming month',
                style: AppTextStyles.captionOf(context),
              ),
            )
          else
            ...weeks.map((weekStart) {
              final key = formatWeekKey(weekStart);
              final item = rollcallProvider.rollcallForWeekKey(key);
              final isCurrent = key == rollcallProvider.currentWeekKey;
              final rangeLabel = formatWeekRange(weekStart, includeYear: false);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => item != null
                      ? onTapFilledWeek(item)
                      : onTapEmptyWeek(weekStart),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCurrent
                            ? AppColors.roseDark
                            : (item != null
                                  ? AppColors.dustyRose.withAlpha(160)
                                  : c.divider),
                        width: isCurrent ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 58,
                          height: 58,
                          child: item != null
                              ? WeeklyPhotoCollage(
                                  photoPaths: item.photoPaths.take(4).toList(),
                                  gap: 1.5,
                                  borderRadius: 12,
                                )
                              : Container(
                                  decoration: BoxDecoration(
                                    color: c.cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: c.divider),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.plus,
                                    size: 18,
                                    color: c.textHint,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    rangeLabel,
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (isCurrent) ...[
                                    const SizedBox(width: 6),
                                    DaeriChip(
                                      label: 'this week',
                                      color: AppColors.dustyRose.withAlpha(
                                        c.isDark ? 65 : 95,
                                      ),
                                      textColor: c.roseText,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item != null
                                    ? (item.caption?.isNotEmpty == true
                                          ? item.caption!
                                          : item.prompt)
                                    : (rollcallProvider.canCreateOrEditWeek(
                                            weekStart,
                                          )
                                          ? 'no rollcall yet · tap to pick photos'
                                          : 'opens on sunday'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.captionOf(context),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (item != null)
                          DaeriChip(
                            label: '${item.photoCount}/$kRollcallMaxPhotos',
                            color: AppColors.lavender.withAlpha(
                              c.isDark ? 65 : 95,
                            ),
                            textColor: c.textPrimary,
                          )
                        else
                          Icon(
                            CupertinoIcons.chevron_right,
                            size: 15,
                            color: c.textHint,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _WeeklyFeedItemCard extends StatelessWidget {
  const _WeeklyFeedItemCard({
    required this.item,
    required this.onOpenFullscreen,
    this.onTapEdit,
  });

  final RollcallModel item;
  final ValueChanged<int> onOpenFullscreen;
  final VoidCallback? onTapEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final mood = findMoodMeta(item.moodId);

    return DaeriCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.weekRangeLabel,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      item.prompt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.captionOf(context),
                    ),
                  ],
                ),
              ),
              DaeriChip(
                label: '${item.photoCount} photos',
                color: AppColors.dustyRose.withAlpha(c.isDark ? 60 : 85),
                textColor: c.roseText,
              ),
              if (onTapEdit != null)
                IconButton(
                  tooltip: 'edit rollcall',
                  onPressed: onTapEdit,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.edit_rounded,
                    size: 16,
                    color: c.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          WeeklyPhotoStackCard(
            item: item,
            showCaption: false,
            showWeekBadge: false,
            onOpenFullscreen: onOpenFullscreen,
          ),
          if ((item.caption != null && item.caption!.isNotEmpty) ||
              mood != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (mood != null) ...[
                  Text(mood.emoji, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                ],
                if (item.caption != null && item.caption!.isNotEmpty)
                  Expanded(
                    child: Text(item.caption!, style: AppTextStyles.bodyMedium),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

