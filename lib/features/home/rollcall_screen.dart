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

part 'rollcall_archive_widgets.dart';
part 'rollcall_photo_stack_card.dart';
part 'rollcall_viewer_sheet.dart';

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

