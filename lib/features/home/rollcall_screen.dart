import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/utils/notification_service.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

enum _RollcallHistoryView { calendar, feed }

/// Daily Locket-style spontaneous photo check-in screen (`/rollcall`).
class RollcallScreen extends StatefulWidget {
  const RollcallScreen({super.key});

  @override
  State<RollcallScreen> createState() => _RollcallScreenState();
}

class _RollcallScreenState extends State<RollcallScreen> {
  final ImagePicker _picker = ImagePicker();
  int _promptOffset = 0;
  _RollcallHistoryView _historyView = _RollcallHistoryView.calendar;
  late DateTime _visibleMonth;
  bool _swapTodayPip = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  String get _currentPrompt =>
      RollcallProvider.promptForDate(DateTime.now(), offset: _promptOffset);

  Future<void> _captureAndReview(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 86,
        maxWidth: 1600,
      );
      if (picked == null || !mounted) return;

      if (source == ImageSource.camera) {
        try {
          await Gal.putImage(picked.path, album: 'Daeri');
        } catch (_) {}
      }

      if (!mounted) return;
      await _openReviewSheet(initialPhotoPath: picked.path);
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not access camera or photos',
          type: DaeriToastType.error,
        );
      }
    }
  }

  Future<void> _openReviewSheet({required String initialPhotoPath}) async {
    final existing = context.read<RollcallProvider>().todayRollcall;
    final captionCtrl = TextEditingController(text: existing?.caption ?? '');
    var mainPath = initialPhotoPath;
    String? selfiePath = existing?.selfiePath;
    String? selectedMoodId = existing?.moodId;
    var postToDaets = false;
    var saving = false;

    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.daeriColors;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: DaeriSheetHandle()),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'today\'s rollcall',
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          try {
                            final front = await _picker.pickImage(
                              source: ImageSource.camera,
                              preferredCameraDevice: CameraDevice.front,
                              imageQuality: 82,
                              maxWidth: 1080,
                            );
                            if (front != null) {
                              setSheetState(() => selfiePath = front.path);
                            }
                          } catch (_) {
                            if (ctx.mounted) {
                              DaeriToast.show(
                                ctx,
                                message: 'could not open front camera',
                                type: DaeriToastType.info,
                              );
                            }
                          }
                        },
                        icon: const Icon(CupertinoIcons.camera_rotate, size: 15),
                        label: Text(
                          selfiePath == null ? '+ selfie pip' : 'retake pip',
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _currentPrompt,
                    style: AppTextStyles.captionOf(ctx),
                  ),
                  const SizedBox(height: 12),
                  _RollcallPhotoFrame(
                    photoPath: mainPath,
                    selfiePath: selfiePath,
                    caption: captionCtrl.text.trim(),
                    moodId: selectedMoodId,
                    timeBadge: DateFormat('HH:mm').format(DateTime.now()),
                    onRemoveSelfie: selfiePath != null
                        ? () => setSheetState(() => selfiePath = null)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: captionCtrl,
                    maxLength: 100,
                    style: AppTextStyles.daetBody,
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      hintText: 'add a little caption...',
                      hintStyle: AppTextStyles.daetBody.copyWith(
                        color: c.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final m in kMoodOptions) ...[
                          DaeriFilterChip(
                            label: m.label,
                            leading: Text(
                              m.emoji,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: selectedMoodId == m.id,
                            onTap: () => setSheetState(
                              () => selectedMoodId =
                                  selectedMoodId == m.id ? null : m.id,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.divider),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.sparkles,
                          size: 16,
                          color: c.roseText,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'also post to daets timeline',
                            style: AppTextStyles.labelLarge.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          value: postToDaets,
                          activeTrackColor: AppColors.roseDark,
                          onChanged: (v) =>
                              setSheetState(() => postToDaets = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheetState(() => saving = true);
                              final now = DateTime.now();
                              final scheduled = await NotificationService
                                  .scheduledRollcallTimeForDate(now);
                              if (!mounted) return;
                              final rollcallProv =
                                  context.read<RollcallProvider>();
                              String? linkedEntryId;
                              if (postToDaets) {
                                final journal = context.read<JournalProvider>();
                                final captionText = captionCtrl.text.trim();
                                final body = captionText.isNotEmpty
                                    ? '$captionText #rollcall'
                                    : '$_currentPrompt #rollcall';
                                final images = <String>[
                                  mainPath,
                                  if (selfiePath != null &&
                                      selfiePath!.isNotEmpty)
                                    selfiePath!,
                                ];
                                final created = await journal.addEntry(
                                  body,
                                  moodId: selectedMoodId,
                                  imagePaths: images,
                                  tags: const ['rollcall'],
                                );
                                linkedEntryId = created.id;
                              }

                              final (_, wasFirst) =
                                  await rollcallProv.saveRollcall(
                                photoPath: mainPath,
                                selfiePath: selfiePath,
                                prompt: _currentPrompt,
                                caption: captionCtrl.text,
                                moodId: selectedMoodId,
                                scheduledAt: scheduled,
                                capturedAt: now,
                                linkedEntryId: linkedEntryId,
                              );

                              if (ctx.mounted) Navigator.pop(ctx);
                              if (!mounted) return;
                              if (wasFirst) {
                                await grantRollcallBonusExp(context);
                              } else {
                                DaeriToast.show(
                                  context,
                                  message: 'rollcall updated',
                                );
                              }
                            },
                      child: Text(saving ? 'saving...' : 'post rollcall'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    captionCtrl.dispose();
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

  Future<void> _openViewer(List<RollcallModel> list, int initialIndex) async {
    if (list.isEmpty) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close rollcall viewer',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (dialogCtx, _, _) => _RollcallViewerDialog(
        items: list,
        initialIndex: initialIndex.clamp(0, list.length - 1),
        onShare: (item) {
          Navigator.of(dialogCtx).pop();
          _RollcallShareCardSheet.show(context, item: item);
        },
        onDelete: (item) async {
          final ok = await showDaeriConfirmDialog(
            dialogCtx,
            title: 'delete this rollcall?',
            message: 'this daily photo check-in will be removed from rollcall.',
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
    final c = context.daeriColors;
    final today = rollcall.todayRollcall;
    final monthItems = rollcall.rollcallsForMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final monthByDay = <int, RollcallModel>{};
    for (final item in monthItems) {
      final parsed = DateTime.tryParse(item.dateKey);
      if (parsed != null) monthByDay[parsed.day] = item;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('rollcall'),
        actions: [
          IconButton(
            tooltip: 'rollcall reminder settings',
            icon: const Icon(CupertinoIcons.bell, size: 20),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. Today's Locket-style Square Hero Card
          if (today == null)
            _TodayPromptCard(
              prompt: _currentPrompt,
              onShuffle: () {
                HapticFeedback.selectionClick();
                setState(() => _promptOffset++);
              },
              onSnapCamera: () => _captureAndReview(ImageSource.camera),
              onPickGallery: () => _captureAndReview(ImageSource.gallery),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RollcallPhotoFrame(
                  photoPath: today.photoPath,
                  selfiePath: today.selfiePath,
                  swapped: _swapTodayPip,
                  onSwapPip: today.hasSelfie
                      ? () => setState(() => _swapTodayPip = !_swapTodayPip)
                      : null,
                  caption: today.caption,
                  moodId: today.moodId,
                  timeBadge:
                      '${DateFormat('HH:mm').format(today.capturedAt)} · ${today.timelinessLabel}',
                ),
                const SizedBox(height: 10),
                DaeriCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'prompt · ${today.prompt}',
                        style: AppTextStyles.captionOf(context),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          DaeriFilterChip(
                            label: 'retake',
                            icon: CupertinoIcons.camera,
                            selected: false,
                            onTap: () => _captureAndReview(ImageSource.camera),
                          ),
                          DaeriFilterChip(
                            label: 'share card',
                            icon: CupertinoIcons.share,
                            selected: true,
                            onTap: () => _RollcallShareCardSheet.show(
                              context,
                              item: today,
                            ),
                          ),
                          if (today.linkedEntryId != null)
                            DaeriFilterChip(
                              label: 'open daet',
                              icon: CupertinoIcons.doc_text,
                              selected: false,
                              onTap: () =>
                                  context.push('/tweet/${today.linkedEntryId}'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

          const SizedBox(height: 14),

          // 2. Streak & Stats Strip
          Row(
            children: [
              Expanded(
                child: _RollcallStatTile(
                  label: 'streak',
                  value: '${rollcall.currentStreak}d',
                  accent: AppColors.roseDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RollcallStatTile(
                  label: 'best',
                  value: '${rollcall.longestStreak}d',
                  accent: AppColors.lavenderDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RollcallStatTile(
                  label: 'total',
                  value: '${rollcall.rollcalls.length}',
                  accent: AppColors.sageDark,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // 3. History Segment Switch: Calendar / Feed
          DaeriSegmentBar<_RollcallHistoryView>(
            options: const [
              DaeriSegmentOption(
                value: _RollcallHistoryView.calendar,
                label: 'calendar',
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

          if (_historyView == _RollcallHistoryView.calendar)
            _RollcallCalendarCard(
              visibleMonth: _visibleMonth,
              monthByDay: monthByDay,
              onPrevMonth: () => _shiftMonth(-1),
              onNextMonth: () => _shiftMonth(1),
              onTapDay: (item) {
                final ordered = List<RollcallModel>.from(monthItems)
                  ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
                final idx = ordered.indexWhere((r) => r.id == item.id);
                _openViewer(ordered, idx < 0 ? 0 : idx);
              },
            )
          else if (rollcall.rollcalls.isEmpty)
            DaeriCard(
              child: DaeriEmptyState(
                emoji: '📷',
                title: 'no rollcalls yet',
                subtitle: 'snap your first daily photo moment above.',
              ),
            )
          else
            ...rollcall.rollcalls.asMap().entries.map((entry) {
              final item = entry.value;
              final parsed = DateTime.tryParse(item.dateKey) ?? item.capturedAt;
              final dateStr =
                  DateFormat('EEE, d MMM yyyy').format(parsed).toLowerCase();
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: GestureDetector(
                  onTap: () => _openViewer(rollcall.rollcalls, entry.key),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 6),
                        child: Row(
                          children: [
                            Text(
                              dateStr,
                              style: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              item.prompt,
                              style: AppTextStyles.captionOf(context),
                            ),
                          ],
                        ),
                      ),
                      _RollcallPhotoFrame(
                        photoPath: item.photoPath,
                        selfiePath: item.selfiePath,
                        caption: item.caption,
                        moodId: item.moodId,
                        timeBadge:
                            '${DateFormat('HH:mm').format(item.capturedAt)} · ${item.timelinessLabel}',
                      ),
                    ],
                  ),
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

class _TodayPromptCard extends StatelessWidget {
  const _TodayPromptCard({
    required this.prompt,
    required this.onShuffle,
    required this.onSnapCamera,
    required this.onPickGallery,
  });

  final String prompt;
  final VoidCallback onShuffle;
  final VoidCallback onSnapCamera;
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final dateStr =
        DateFormat('EEE, d MMM yyyy').format(DateTime.now()).toLowerCase();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
        padding: const EdgeInsets.all(22),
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
          children: [
            Row(
              children: [
                DaeriChip(
                  label: dateStr,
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
            const Spacer(),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: c.cardBg.withAlpha(220),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('📸', style: TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'today\'s prompt',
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
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSnapCamera,
                icon: const Icon(CupertinoIcons.camera_fill, size: 18),
                label: const Text('snap rollcall'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: onPickGallery,
              child: Text(
                'or pick from gallery',
                style: AppTextStyles.caption.copyWith(
                  color: c.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    ),
    );
  }
}

class _RollcallPhotoFrame extends StatelessWidget {
  const _RollcallPhotoFrame({
    required this.photoPath,
    this.selfiePath,
    this.swapped = false,
    this.onSwapPip,
    this.onRemoveSelfie,
    this.caption,
    this.moodId,
    this.timeBadge,
  });

  final String photoPath;
  final String? selfiePath;
  final bool swapped;
  final VoidCallback? onSwapPip;
  final VoidCallback? onRemoveSelfie;
  final String? caption;
  final String? moodId;
  final String? timeBadge;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final hasSelfie = selfiePath != null &&
        selfiePath!.isNotEmpty &&
        File(selfiePath!).existsSync();
    final primaryPath = swapped && hasSelfie ? selfiePath! : photoPath;
    final secondaryPath = swapped && hasSelfie ? photoPath : selfiePath;
    final primaryExists = primaryPath.isNotEmpty && File(primaryPath).existsSync();
    final mood = findMoodMeta(moodId);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: c.divider, width: 1.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(c.isDark ? 65 : 22),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (primaryExists)
              Image.file(File(primaryPath), fit: BoxFit.cover)
            else
              Container(
                color: c.surfaceAlt,
                child: const Center(
                  child: Text('📷', style: TextStyle(fontSize: 42)),
                ),
              ),

            // Top-left selfie PiP (tap to swap main <-> selfie)
            if (hasSelfie && secondaryPath != null)
              Positioned(
                top: 14,
                left: 14,
                child: GestureDetector(
                  onTap: onSwapPip,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 82,
                        height: 102,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white, width: 2.2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black38,
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.file(
                          File(secondaryPath),
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (onRemoveSelfie != null)
                        Positioned(
                          right: -6,
                          top: -6,
                          child: GestureDetector(
                            onTap: onRemoveSelfie,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                CupertinoIcons.xmark,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // Top-right time + timeliness pill
            if (timeBadge != null && timeBadge!.isNotEmpty)
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(135),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    timeBadge!,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

            // Bottom floating caption pill + standalone mood emoji
            if ((caption != null && caption!.trim().isNotEmpty) || mood != null)
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withAlpha(148),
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
                          if (caption != null && caption!.trim().isNotEmpty)
                            const SizedBox(width: 6),
                        ],
                        if (caption != null && caption!.trim().isNotEmpty)
                          Flexible(
                            child: Text(
                              caption!.trim(),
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
        ),
      ),
    ),
    ),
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

class _RollcallCalendarCard extends StatelessWidget {
  const _RollcallCalendarCard({
    required this.visibleMonth,
    required this.monthByDay,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onTapDay,
  });

  final DateTime visibleMonth;
  final Map<int, RollcallModel> monthByDay;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<RollcallModel> onTapDay;

  static const _weekdays = ['m', 't', 'w', 't', 'f', 's', 's'];

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final monthLabel =
        DateFormat('MMMM yyyy').format(visibleMonth).toLowerCase();
    final daysInMonth =
        DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
    final leadingBlanks = visibleMonth.weekday - 1; // Mon=1 -> 0
    final totalCells = leadingBlanks + daysInMonth;
    final now = DateTime.now();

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
          Row(
            children: [
              for (final w in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: AppTextStyles.caption.copyWith(
                        color: c.textHint,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1,
            ),
            itemBuilder: (_, idx) {
              if (idx < leadingBlanks) return const SizedBox.shrink();
              final day = idx - leadingBlanks + 1;
              final item = monthByDay[day];
              final isToday =
                  visibleMonth.year == now.year &&
                  visibleMonth.month == now.month &&
                  day == now.day;
              final hasPhoto = item != null &&
                  item.photoPath.isNotEmpty &&
                  File(item.photoPath).existsSync();

              return GestureDetector(
                onTap: item != null ? () => onTapDay(item) : null,
                child: Container(
                  decoration: BoxDecoration(
                    color: item != null
                        ? AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95)
                        : c.surfaceAlt,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: isToday
                          ? AppColors.roseDark
                          : (item != null
                              ? AppColors.dustyRose
                              : c.divider.withAlpha(140)),
                      width: isToday ? 1.8 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasPhoto)
                        Image.file(File(item.photoPath), fit: BoxFit.cover),
                      if (hasPhoto)
                        Container(color: Colors.black.withAlpha(55)),
                      Center(
                        child: Text(
                          '$day',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: hasPhoto
                                ? Colors.white
                                : (isToday ? c.roseText : c.textSecondary),
                            fontWeight: (isToday || item != null)
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RollcallViewerDialog extends StatefulWidget {
  const _RollcallViewerDialog({
    required this.items,
    required this.initialIndex,
    required this.onShare,
    required this.onDelete,
  });

  final List<RollcallModel> items;
  final int initialIndex;
  final ValueChanged<RollcallModel> onShare;
  final ValueChanged<RollcallModel> onDelete;

  @override
  State<_RollcallViewerDialog> createState() => _RollcallViewerDialogState();
}

class _RollcallViewerDialogState extends State<_RollcallViewerDialog> {
  late final PageController _pageCtrl;
  late int _index;
  bool _swapped = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pageCtrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.items[_index];
    final parsed = DateTime.tryParse(current.dateKey) ?? current.capturedAt;
    final dateStr =
        DateFormat('EEE, d MMM yyyy').format(parsed).toLowerCase();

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
                          dateStr,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          current.prompt,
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
                  itemCount: widget.items.length,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _swapped = false;
                  }),
                  itemBuilder: (_, i) {
                    final item = widget.items[i];
                    return Center(
                      child: _RollcallPhotoFrame(
                        photoPath: item.photoPath,
                        selfiePath: item.selfiePath,
                        swapped: i == _index && _swapped,
                        onSwapPip: item.hasSelfie
                            ? () => setState(() => _swapped = !_swapped)
                            : null,
                        caption: item.caption,
                        moodId: item.moodId,
                        timeBadge:
                            '${DateFormat('HH:mm').format(item.capturedAt)} · ${item.timelinessLabel}',
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DaeriFilterChip(
                    label: 'share card',
                    icon: CupertinoIcons.share,
                    selected: true,
                    onTap: () => widget.onShare(current),
                  ),
                  const SizedBox(width: 10),
                  DaeriFilterChip(
                    label: 'delete',
                    icon: CupertinoIcons.trash,
                    selected: false,
                    onTap: () => widget.onDelete(current),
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

class _RollcallShareCardSheet extends StatefulWidget {
  const _RollcallShareCardSheet({required this.item});

  final RollcallModel item;

  static Future<void> show(BuildContext context, {required RollcallModel item}) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => _RollcallShareCardSheet(item: item),
    );
  }

  @override
  State<_RollcallShareCardSheet> createState() =>
      _RollcallShareCardSheetState();
}

class _RollcallShareCardSheetState extends State<_RollcallShareCardSheet> {
  final _repaintKey = GlobalKey();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final parsed =
        DateTime.tryParse(widget.item.dateKey) ?? widget.item.capturedAt;
    final stamp = DateFormat('d MMM yyyy').format(parsed).toLowerCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DaeriSheetHandle(),
            const SizedBox(height: 12),
            Text(
              'share rollcall card',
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
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: c.divider, width: 1.4),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _RollcallPhotoFrame(
                      photoPath: widget.item.photoPath,
                      selfiePath: widget.item.selfiePath,
                      caption: widget.item.caption,
                      moodId: widget.item.moodId,
                      timeBadge: DateFormat('HH:mm').format(
                        widget.item.capturedAt,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          'daeri · rollcall',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: c.roseText,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$stamp · ${widget.item.timelinessLabel}',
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
                              prefix: 'daeri_rollcall',
                            );
                            if (mounted) setState(() => _busy = false);
                          },
                    icon: const Icon(CupertinoIcons.arrow_down_to_line, size: 16),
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
                              prefix: 'daeri_rollcall',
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
