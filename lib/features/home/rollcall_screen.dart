import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import 'rollcall_editor_sheet.dart';

enum _RollcallHistoryView { weeks, feed }

/// Weekly multi-photo Rollcall screen (`/rollcall`, up to 10 photos per week).
class RollcallScreen extends StatefulWidget {
  const RollcallScreen({super.key});

  @override
  State<RollcallScreen> createState() => _RollcallScreenState();
}

class _RollcallScreenState extends State<RollcallScreen> {
  int _promptOffset = 0;
  _RollcallHistoryView _historyView = _RollcallHistoryView.weeks;
  late DateTime _selectedWeekStart;
  late DateTime _visibleMonth;
  bool _initializedDates = false;

  void _ensureDatesInitialized(RollcallProvider rollcall) {
    if (_initializedDates) return;
    _initializedDates = true;
    final now = rollcall.now;
    _selectedWeekStart = startOfWeek(now);
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  String _currentPromptFor(DateTime weekStart) =>
      RollcallProvider.promptForWeek(weekStart, offset: _promptOffset);

  void _shiftSelectedWeek(int deltaWeeks, DateTime currentWeekStart) {
    final candidate = _selectedWeekStart.add(Duration(days: deltaWeeks * 7));
    if (candidate.isAfter(currentWeekStart)) return;
    setState(() {
      _selectedWeekStart = candidate;
      _promptOffset = 0;
    });
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
        1,
      );
    });
  }

  Future<void> _openEditor({
    required DateTime weekStart,
    RollcallModel? existing,
    RollcallInitialSource initialSource = RollcallInitialSource.none,
  }) async {
    final result = await RollcallEditorSheet.show(
      context,
      weekStart: weekStart,
      existing: existing,
      initialPrompt: existing?.prompt ?? _currentPromptFor(weekStart),
      initialSource: initialSource,
    );
    if (result == null || !mounted) return;
    final (_, wasFirst) = result;
    if (wasFirst) {
      await grantRollcallBonusExp(context);
    } else {
      DaeriToast.show(context, message: 'weekly rollcall updated');
    }
  }

  Future<void> _confirmDelete(RollcallModel item) async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete this rollcall?',
      message:
          'all photos in the ${item.shortWeekRangeLabel} rollcall will be removed.',
      confirmLabel: 'delete',
    );
    if (!ok || !mounted) return;
    await context.read<RollcallProvider>().deleteRollcall(item.id);
    if (mounted) {
      DaeriToast.show(
        context,
        message: 'rollcall deleted',
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _openViewer(
    RollcallModel item, {
    int initialPhotoIndex = 0,
    bool canEdit = false,
  }) async {
    if (item.photoPaths.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close rollcall viewer',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogCtx, _, _) => _WeeklyRollcallViewerDialog(
        item: item,
        initialPhotoIndex: initialPhotoIndex.clamp(
          0,
          item.photoPaths.length - 1,
        ),
        onEdit: canEdit
            ? () {
                Navigator.of(dialogCtx).pop();
                _openEditor(weekStart: item.weekStart, existing: item);
              }
            : null,
        onShare: () {
          Navigator.of(dialogCtx).pop();
          _WeeklyRollcallShareCardSheet.show(context, item: item);
        },
        onDelete: () async {
          final ok = await showDaeriConfirmDialog(
            dialogCtx,
            title: 'delete this rollcall?',
            message:
                'all photos in the ${item.shortWeekRangeLabel} rollcall will be removed.',
            confirmLabel: 'delete',
          );
          if (ok && mounted) {
            await context.read<RollcallProvider>().deleteRollcall(item.id);
            if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
            if (mounted) {
              DaeriToast.show(
                context,
                message: 'rollcall deleted',
                type: DaeriToastType.info,
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rollcall = context.watch<RollcallProvider>();
    _ensureDatesInitialized(rollcall);

    final c = context.daeriColors;
    final currentWeekStart = rollcall.currentWeekStart;
    final isCurrentWeek =
        formatWeekKey(_selectedWeekStart) == rollcall.currentWeekKey;
    final selectedRollcall = rollcall.rollcallForWeekKey(
      formatWeekKey(_selectedWeekStart),
    );
    final prompt = _currentPromptFor(_selectedWeekStart);
    final canEditSelectedWeek = rollcall.canCreateOrEditWeek(
      _selectedWeekStart,
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('rollcall'),
        actions: [
          IconButton(
            tooltip: 'sunday rollcall reminder',
            icon: const Icon(CupertinoIcons.bell, size: 20),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. Week selector strip
          _WeekSelectorHeader(
            weekStart: _selectedWeekStart,
            isCurrentWeek: isCurrentWeek,
            onPrevWeek: () => _shiftSelectedWeek(-1, currentWeekStart),
            onNextWeek: isCurrentWeek
                ? null
                : () => _shiftSelectedWeek(1, currentWeekStart),
            onJumpToday: isCurrentWeek
                ? null
                : () => setState(() {
                    _selectedWeekStart = currentWeekStart;
                    _promptOffset = 0;
                  }),
          ),
          const SizedBox(height: 10),

          // 2. Active week hero card (Sunday-only prompt, locked countdown, or tap-to-next photo stack)
          if (selectedRollcall == null)
            canEditSelectedWeek
                ? _WeeklyPromptCard(
                    weekStart: _selectedWeekStart,
                    isCurrentWeek: isCurrentWeek,
                    prompt: prompt,
                    onShuffle: () {
                      HapticFeedback.selectionClick();
                      setState(() => _promptOffset++);
                    },
                    onCreate: () => _openEditor(weekStart: _selectedWeekStart),
                    onPickGallery: () => _openEditor(
                      weekStart: _selectedWeekStart,
                      initialSource: RollcallInitialSource.gallery,
                    ),
                    onPickUploaded: () => _openEditor(
                      weekStart: _selectedWeekStart,
                      initialSource: RollcallInitialSource.uploadedMedia,
                    ),
                  )
                : _SundayLockedRollcallCard(
                    weekStart: _selectedWeekStart,
                    isCurrentWeek: isCurrentWeek,
                    daysUntilSunday: rollcall.daysUntilSunday,
                    upcomingSunday: rollcall.upcomingSunday,
                  )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WeeklyPhotoStackCard(
                  item: selectedRollcall,
                  onOpenFullscreen: (idx) => _openViewer(
                    selectedRollcall,
                    initialPhotoIndex: idx,
                    canEdit: canEditSelectedWeek,
                  ),
                ),
                const SizedBox(height: 10),
                DaeriCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'prompt · ${selectedRollcall.prompt}',
                              style: AppTextStyles.captionOf(context),
                            ),
                          ),
                          Text(
                            '${selectedRollcall.photoCount}/$kRollcallMaxPhotos',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.roseText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (canEditSelectedWeek)
                            DaeriFilterChip(
                              label: 'edit photos',
                              icon: CupertinoIcons.photo_on_rectangle,
                              selected: false,
                              onTap: () => _openEditor(
                                weekStart: selectedRollcall.weekStart,
                                existing: selectedRollcall,
                              ),
                            ),
                          DaeriFilterChip(
                            label: 'share card',
                            icon: CupertinoIcons.share,
                            selected: true,
                            onTap: () => _WeeklyRollcallShareCardSheet.show(
                              context,
                              item: selectedRollcall,
                            ),
                          ),
                          if (selectedRollcall.linkedEntryId != null)
                            DaeriFilterChip(
                              label: 'open daets',
                              icon: CupertinoIcons.doc_text,
                              selected: false,
                              onTap: () => context.push(
                                '/tweet/${selectedRollcall.linkedEntryId}',
                              ),
                            ),
                          DaeriFilterChip(
                            label: 'delete',
                            icon: Icons.delete_outline_rounded,
                            selected: false,
                            onTap: () => _confirmDelete(selectedRollcall),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

          const SizedBox(height: 14),

          // 3. Weekly Stats Strip
          Row(
            children: [
              Expanded(
                child: _RollcallStatTile(
                  label: 'streak',
                  value: '${rollcall.currentStreak}w',
                  accent: AppColors.roseDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RollcallStatTile(
                  label: 'best',
                  value: '${rollcall.longestStreak}w',
                  accent: AppColors.lavenderDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RollcallStatTile(
                  label: 'weeks',
                  value: '${rollcall.rollcalls.length}',
                  accent: AppColors.sageDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 4. History Segment Switch: Weeks / Feed
          DaeriSegmentBar<_RollcallHistoryView>(
            options: const [
              DaeriSegmentOption(
                value: _RollcallHistoryView.weeks,
                label: 'weeks',
              ),
              DaeriSegmentOption(
                value: _RollcallHistoryView.feed,
                label: 'feed',
              ),
            ],
            selected: _historyView,
            onChanged: (v) => setState(() => _historyView = v),
          ),

          const SizedBox(height: 14),

          if (_historyView == _RollcallHistoryView.weeks)
            _MonthlyWeeksArchiveCard(
              visibleMonth: _visibleMonth,
              currentWeekStart: currentWeekStart,
              rollcallProvider: rollcall,
              onPrevMonth: () => _shiftMonth(-1),
              onNextMonth: () => _shiftMonth(1),
              onTapFilledWeek: (item) => _openViewer(
                item,
                canEdit: rollcall.canCreateOrEditWeek(item.weekStart),
              ),
              onTapEmptyWeek: (weekStart) {
                if (rollcall.canCreateOrEditWeek(weekStart)) {
                  _openEditor(weekStart: weekStart);
                } else {
                  DaeriToast.show(
                    context,
                    message: 'rollcall opens on sunday',
                    type: DaeriToastType.info,
                  );
                }
              },
            )
          else if (rollcall.rollcalls.isEmpty)
            DaeriCard(
              child: DaeriEmptyState(
                emoji: '📷',
                title: 'no rollcalls yet',
                subtitle:
                    'every sunday you can pick up to $kRollcallMaxPhotos photos for your weekly rollcall.',
              ),
            )
          else
            ...rollcall.rollcalls.map((item) {
              final canEditItem = rollcall.canCreateOrEditWeek(item.weekStart);
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _WeeklyFeedItemCard(
                  item: item,
                  onOpenFullscreen: (idx) => _openViewer(
                    item,
                    initialPhotoIndex: idx,
                    canEdit: canEditItem,
                  ),
                  onTapEdit: canEditItem
                      ? () => _openEditor(
                          weekStart: item.weekStart,
                          existing: item,
                        )
                      : null,
                ),
              );
            }),

          const SizedBox(height: 8),
          Center(
            child: Text(
              'saved privately on this device',
              style: AppTextStyles.caption.copyWith(color: c.textHint),
            ),
          ),
        ],
      ),
    );
  }
}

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
class WeeklyPhotoStackCard extends StatefulWidget {
  const WeeklyPhotoStackCard({
    super.key,
    required this.item,
    this.onOpenFullscreen,
    this.showCaption = true,
    this.showWeekBadge = true,
  });

  final RollcallModel item;
  final ValueChanged<int>? onOpenFullscreen;
  final bool showCaption;
  final bool showWeekBadge;

  @override
  State<WeeklyPhotoStackCard> createState() => _WeeklyPhotoStackCardState();
}

class _WeeklyPhotoStackCardState extends State<WeeklyPhotoStackCard>
    with SingleTickerProviderStateMixin {
  int _activeIndex = 0;
  String? _leavingPhotoPath;
  double _leavingDirection = 1.0;
  late final AnimationController _flickCtrl;

  @override
  void initState() {
    super.initState();
    _flickCtrl =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 220),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _leavingPhotoPath = null);
          }
        });
  }

  @override
  void didUpdateWidget(covariant WeeklyPhotoStackCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.weekKey != widget.item.weekKey ||
        _activeIndex >= widget.item.photoPaths.length) {
      _activeIndex = 0;
      _leavingPhotoPath = null;
      _flickCtrl.reset();
    }
  }

  @override
  void dispose() {
    _flickCtrl.dispose();
    super.dispose();
  }

  void _advanceToNextPhoto() {
    final photos = widget.item.photoPaths;
    if (photos.isEmpty) return;
    if (photos.length == 1) {
      widget.onOpenFullscreen?.call(0);
      return;
    }
    HapticFeedback.selectionClick();
    final previousPath = photos[_activeIndex];
    final direction = _activeIndex.isEven ? 1.0 : -1.0;
    setState(() {
      _leavingPhotoPath = previousPath;
      _leavingDirection = direction;
      _activeIndex = (_activeIndex + 1) % photos.length;
    });
    _flickCtrl.forward(from: 0);
  }

  void _jumpToPhoto(int idx) {
    final photos = widget.item.photoPaths;
    if (idx < 0 || idx >= photos.length || idx == _activeIndex) return;
    HapticFeedback.selectionClick();
    setState(() {
      _leavingPhotoPath = null;
      _activeIndex = idx;
    });
    _flickCtrl.reset();
  }

  Widget _buildCardShell(
    BuildContext context, {
    required String path,
    required bool isTop,
    Widget? overlay,
  }) {
    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isTop ? c.cardBg : c.divider,
          width: isTop ? 3 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(
              isTop ? (c.isDark ? 90 : 34) : (c.isDark ? 60 : 18),
            ),
            blurRadius: isTop ? 18 : 10,
            offset: Offset(0, isTop ? 7 : 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RollcallPhotoTile(path: path, iconSize: 40),
          ?overlay,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final photos = widget.item.photoPaths;
    if (photos.isEmpty) return const SizedBox.shrink();

    final mood = findMoodMeta(widget.item.moodId);
    final caption = widget.item.caption?.trim();
    final visibleLayers = math.min(photos.length, 3);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    // Stacked photo layers from back (depth = visibleLayers - 1) to top (depth = 0)
                    for (var depth = visibleLayers - 1; depth >= 0; depth--)
                      _buildStackLayer(
                        context,
                        photos: photos,
                        depth: depth,
                        mood: mood,
                        caption: caption,
                      ),
                    // Departing top photo flick animation
                    if (_leavingPhotoPath != null)
                      IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _flickCtrl,
                          builder: (ctx, child) {
                            final t = Curves.easeOutCubic.transform(
                              _flickCtrl.value,
                            );
                            return Opacity(
                              opacity: (1.0 - t).clamp(0.0, 1.0),
                              child: Transform.translate(
                                offset: Offset(
                                  54 * _leavingDirection * t,
                                  -14 * t,
                                ),
                                child: Transform.rotate(
                                  angle: 0.14 * _leavingDirection * t,
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: _buildCardShell(
                            context,
                            path: _leavingPhotoPath!,
                            isTop: true,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (photos.length > 1) ...[
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var idx = 0; idx < photos.length; idx++)
                    GestureDetector(
                      onTap: () => _jumpToPhoto(idx),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 4,
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: idx == _activeIndex ? 18 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: idx == _activeIndex
                                ? AppColors.roseDark
                                : c.divider,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Text(
                'tap photo for next',
                style: AppTextStyles.caption.copyWith(color: c.textHint),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStackLayer(
    BuildContext context, {
    required List<String> photos,
    required int depth,
    required MoodMeta? mood,
    required String? caption,
  }) {
    final photoIdx = (_activeIndex + depth) % photos.length;
    final sign = photoIdx.isEven ? 1.0 : -1.0;
    final angle = depth == 0
        ? 0.0
        : (depth == 1 ? 0.052 * sign : -0.078 * sign);
    final scale = depth == 0 ? 1.0 : (depth == 1 ? 0.94 : 0.88);
    final offset = depth == 0
        ? Offset.zero
        : (depth == 1 ? Offset(7 * sign, 7) : Offset(-8 * sign, 13));

    final topOverlay = depth == 0
        ? Stack(
            fit: StackFit.expand,
            children: [
              // Top-left photo index pill
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(140),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_activeIndex + 1} / ${photos.length}',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              // Top-right week badge + fullscreen expand button
              Positioned(
                top: 12,
                right: 12,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.showWeekBadge) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(140),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          widget.item.shortWeekRangeLabel,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.onOpenFullscreen != null)
                        const SizedBox(width: 6),
                    ],
                    if (widget.onOpenFullscreen != null)
                      GestureDetector(
                        onTap: () => widget.onOpenFullscreen!(_activeIndex),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(140),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            CupertinoIcons.fullscreen,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Bottom caption & mood pill
              if (widget.showCaption &&
                  ((caption != null && caption.isNotEmpty) || mood != null))
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(150),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (mood != null) ...[
                            Text(
                              mood.emoji,
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (caption != null && caption.isNotEmpty)
                              const SizedBox(width: 6),
                          ],
                          if (caption != null && caption.isNotEmpty)
                            Flexible(
                              child: Text(
                                caption,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          )
        : null;

    final card = Transform.translate(
      offset: offset,
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: scale,
          child: _buildCardShell(
            context,
            path: photos[photoIdx],
            isTop: depth == 0,
            overlay: topOverlay,
          ),
        ),
      ),
    );

    if (depth != 0) {
      return IgnorePointer(child: card);
    }
    return GestureDetector(
      key: ValueKey('rollcall_photo_stack_${widget.item.weekKey}'),
      onTap: _advanceToNextPhoto,
      child: card,
    );
  }
}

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

class _WeeklyRollcallViewerDialog extends StatefulWidget {
  const _WeeklyRollcallViewerDialog({
    required this.item,
    required this.initialPhotoIndex,
    this.onEdit,
    required this.onShare,
    required this.onDelete,
  });

  final RollcallModel item;
  final int initialPhotoIndex;
  final VoidCallback? onEdit;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  State<_WeeklyRollcallViewerDialog> createState() =>
      _WeeklyRollcallViewerDialogState();
}

class _WeeklyRollcallViewerDialogState
    extends State<_WeeklyRollcallViewerDialog> {
  late final PageController _pageCtrl;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialPhotoIndex;
    _pageCtrl = PageController(initialPage: widget.initialPhotoIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _advancePhoto() {
    final total = widget.item.photoPaths.length;
    if (total <= 1) return;
    HapticFeedback.selectionClick();
    final next = (_index + 1) % total;
    setState(() => _index = next);
    _pageCtrl.animateToPage(
      next,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.item.photoPaths;
    final mood = findMoodMeta(widget.item.moodId);

    return SafeArea(
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.item.weekRangeLabel} · ${_index + 1}/${photos.length}',
                          style: AppTextStyles.titleMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.item.prompt,
                          style: AppTextStyles.caption.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      color: Colors.white70,
                      size: 24,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final path = photos[i];
                    final exists = path.isNotEmpty && File(path).existsSync();
                    return Center(
                      child: GestureDetector(
                        onTap: _advancePhoto,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: exists
                              ? InteractiveViewer(
                                  minScale: 1,
                                  maxScale: 3.5,
                                  child: Image.file(
                                    File(path),
                                    fit: BoxFit.contain,
                                  ),
                                )
                              : Container(
                                  width: 260,
                                  height: 260,
                                  color: AppColors.darkCard,
                                  child: const Center(
                                    child: Text(
                                      '📷',
                                      style: TextStyle(fontSize: 42),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (widget.item.caption?.isNotEmpty == true || mood != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (mood != null) ...[
                        Text(mood.emoji, style: const TextStyle(fontSize: 14)),
                        if (widget.item.caption?.isNotEmpty == true)
                          const SizedBox(width: 6),
                      ],
                      if (widget.item.caption?.isNotEmpty == true)
                        Flexible(
                          child: Text(
                            widget.item.caption!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (photos.length > 1) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    shrinkWrap: true,
                    itemCount: photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, idx) {
                      final active = idx == _index;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _index = idx);
                          _pageCtrl.animateToPage(
                            idx,
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                          );
                        },
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active
                                  ? AppColors.dustyRose
                                  : Colors.white24,
                              width: active ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: RollcallPhotoTile(
                            path: photos[idx],
                            iconSize: 14,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  if (widget.onEdit != null)
                    DaeriFilterChip(
                      label: 'edit',
                      icon: Icons.edit_rounded,
                      selected: false,
                      onTap: widget.onEdit!,
                    ),
                  DaeriFilterChip(
                    label: 'share card',
                    icon: CupertinoIcons.share,
                    selected: true,
                    onTap: widget.onShare,
                  ),
                  DaeriFilterChip(
                    label: 'delete',
                    icon: Icons.delete_outline_rounded,
                    selected: false,
                    onTap: widget.onDelete,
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

class _WeeklyRollcallShareCardSheet extends StatefulWidget {
  const _WeeklyRollcallShareCardSheet({required this.item});

  final RollcallModel item;

  static Future<void> show(
    BuildContext context, {
    required RollcallModel item,
  }) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => _WeeklyRollcallShareCardSheet(item: item),
    );
  }

  @override
  State<_WeeklyRollcallShareCardSheet> createState() =>
      _WeeklyRollcallShareCardSheetState();
}

class _WeeklyRollcallShareCardSheetState
    extends State<_WeeklyRollcallShareCardSheet> {
  final _repaintKey = GlobalKey();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final mood = findMoodMeta(widget.item.moodId);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DaeriSheetHandle(),
            const SizedBox(height: 12),
            Text(
              'share weekly rollcall',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            RepaintBoundary(
              key: _repaintKey,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                decoration: BoxDecoration(
                  color: c.cardBg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: c.divider, width: 1.4),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: WeeklyPhotoCollage(
                        photoPaths: widget.item.photoPaths,
                        gap: 3,
                        borderRadius: 20,
                      ),
                    ),
                    if (widget.item.caption?.isNotEmpty == true ||
                        mood != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (mood != null) ...[
                            Text(
                              mood.emoji,
                              style: const TextStyle(fontSize: 15),
                            ),
                            const SizedBox(width: 6),
                          ],
                          if (widget.item.caption?.isNotEmpty == true)
                            Expanded(
                              child: Text(
                                widget.item.caption!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          'daeri · weekly rollcall',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: c.roseText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${widget.item.weekRangeLabel} · ${widget.item.photoCount} photos',
                          style: AppTextStyles.captionOf(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            await CardCaptureHelper.saveToGallery(
                              context,
                              _repaintKey,
                              prefix: 'daeri_weekly_rollcall',
                            );
                            if (mounted) setState(() => _busy = false);
                          },
                    icon: const Icon(
                      CupertinoIcons.arrow_down_to_line,
                      size: 16,
                    ),
                    label: const Text('save png'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            await CardCaptureHelper.shareImage(
                              context,
                              _repaintKey,
                              prefix: 'daeri_weekly_rollcall',
                              text: widget.item.caption ?? widget.item.prompt,
                            );
                            if (mounted) setState(() => _busy = false);
                          },
                    icon: const Icon(CupertinoIcons.share, size: 16),
                    label: const Text('share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
