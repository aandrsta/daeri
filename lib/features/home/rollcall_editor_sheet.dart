import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/media_storage.dart';
import '../../core/utils/platform_helper.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

const rollcallGalleryAge = Duration(days: 7);

void sortRollcallPhotos(
  List<String> paths,
  Map<String, DateTime> dates, {
  String? cover,
}) {
  final positions = paths.asMap().map((i, path) => MapEntry(path, i));
  paths.sort((a, b) {
    if (a == b) return 0;
    if (a == cover) return -1;
    if (b == cover) return 1;
    final left = dates[a];
    final right = dates[b];
    if (left == null && right != null) return 1;
    if (right == null && left != null) return -1;
    final byDate = left != null && right != null ? right.compareTo(left) : 0;
    return byDate != 0 ? byDate : positions[a]!.compareTo(positions[b]!);
  });
}

enum RollcallInitialSource { none, gallery, uploadedMedia }

/// Represents a photo previously uploaded inside Daeri (entries or replies).
class UploadedDaeriPhoto {
  const UploadedDaeriPhoto({
    required this.path,
    required this.createdAt,
  });

  final String path;
  final DateTime createdAt;
}

/// Collects unique uploaded photos from [JournalProvider] entries and replies,
/// ordered newest-first.
List<UploadedDaeriPhoto> collectUploadedDaeriPhotos(
  JournalProvider journal, {
  bool checkFileExists = true,
}) {
  final seen = <String>{};
  final items = <UploadedDaeriPhoto>[];

  void addIfValid(String path, DateTime createdAt) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || seen.contains(trimmed)) return;
    if (checkFileExists && !File(trimmed).existsSync()) return;
    seen.add(trimmed);
    items.add(UploadedDaeriPhoto(path: trimmed, createdAt: createdAt));
  }

  for (final entry in journal.entries) {
    for (final img in entry.imagePaths) {
      addIfValid(img, entry.createdAt);
    }
    for (final reply in journal.repliesFor(entry.id)) {
      for (final img in reply.imagePaths) {
        addIfValid(img, reply.createdAt);
      }
    }
  }
  items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return items;
}

/// Balanced 1–10 photo collage frame used across Weekly Rollcall cards & exports.
class WeeklyPhotoCollage extends StatelessWidget {
  const WeeklyPhotoCollage({
    super.key,
    required this.photoPaths,
    this.gap = 3,
    this.borderRadius = 24,
    this.onTapPhoto,
  });

  final List<String> photoPaths;
  final double gap;
  final double borderRadius;
  final ValueChanged<int>? onTapPhoto;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final visible = photoPaths.take(kRollcallMaxPhotos).toList(growable: false);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        color: c.surfaceAlt,
        child: visible.isEmpty
            ? const Center(
                child: Text('📷', style: TextStyle(fontSize: 36)),
              )
            : _buildLayout(visible),
      ),
    );
  }

  Widget _buildLayout(List<String> items) {
    if (items.length == 1) {
      return _tile(items[0], 0);
    }
    if (items.length == 3) {
      return Row(
        children: [
          Expanded(flex: 3, child: _tile(items[0], 0)),
          SizedBox(width: gap),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Expanded(child: _tile(items[1], 1)),
                SizedBox(height: gap),
                Expanded(child: _tile(items[2], 2)),
              ],
            ),
          ),
        ],
      );
    }

    final rows = _partitionIndices(items.length);
    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) SizedBox(height: gap),
          Expanded(
            child: Row(
              children: [
                for (var col = 0; col < rows[r].length; col++) ...[
                  if (col > 0) SizedBox(width: gap),
                  Expanded(
                    child: _tile(items[rows[r][col]], rows[r][col]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  List<List<int>> _partitionIndices(int count) {
    return switch (count) {
      2 => [
          [0, 1],
        ],
      4 => [
          [0, 1],
          [2, 3],
        ],
      5 => [
          [0, 1],
          [2, 3, 4],
        ],
      6 => [
          [0, 1, 2],
          [3, 4, 5],
        ],
      7 => [
          [0, 1],
          [2, 3],
          [4, 5, 6],
        ],
      8 => [
          [0, 1],
          [2, 3, 4],
          [5, 6, 7],
        ],
      9 => [
          [0, 1, 2],
          [3, 4, 5],
          [6, 7, 8],
        ],
      _ => [
          [0, 1, 2],
          [3, 4, 5, 6],
          [7, 8, 9],
        ],
    };
  }

  Widget _tile(String path, int index) {
    final child = RollcallPhotoTile(path: path);
    if (onTapPhoto == null) return child;
    return GestureDetector(
      onTap: () => onTapPhoto!(index),
      child: child,
    );
  }
}

/// Safe image renderer with graceful pastel fallback for missing/unreadable files.
class RollcallPhotoTile extends StatelessWidget {
  const RollcallPhotoTile({
    super.key,
    required this.path,
    this.iconSize = 22,
  });

  final String path;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final exists = path.isNotEmpty && File(path).existsSync();
    if (!exists) {
      return Container(
        color: c.surfaceAlt,
        child: Center(
          child: Icon(
            CupertinoIcons.photo,
            size: iconSize,
            color: c.textHint,
          ),
        ),
      );
    }
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => Container(
        color: c.surfaceAlt,
        child: Center(
          child: Icon(
            CupertinoIcons.photo,
            size: iconSize,
            color: c.textHint,
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet builder for creating or editing a weekly Rollcall (1–10 photos)
/// picked from recent gallery photos and/or already uploaded Daeri media.
class RollcallEditorSheet extends StatefulWidget {
  const RollcallEditorSheet({
    super.key,
    required this.weekStart,
    this.existing,
    this.initialPrompt,
    this.initialSource = RollcallInitialSource.none,
  });

  final DateTime weekStart;
  final RollcallModel? existing;
  final String? initialPrompt;
  final RollcallInitialSource initialSource;

  static Future<(RollcallModel, bool)?> show(
    BuildContext context, {
    required DateTime weekStart,
    RollcallModel? existing,
    String? initialPrompt,
    RollcallInitialSource initialSource = RollcallInitialSource.none,
  }) {
    return showDaeriBottomSheet<(RollcallModel, bool)?>(
      context,
      builder: (_) => RollcallEditorSheet(
        weekStart: weekStart,
        existing: existing,
        initialPrompt: initialPrompt,
        initialSource: initialSource,
      ),
    );
  }

  @override
  State<RollcallEditorSheet> createState() => _RollcallEditorSheetState();
}

class _RollcallEditorSheetState extends State<RollcallEditorSheet> {
  final ImagePicker _picker = ImagePicker();
  late final TextEditingController _captionCtrl;
  late List<String> _photos;
  final _dates = <String, DateTime>{};
  String? _cover;

  void _sortPhotos() {
    if (!_photos.contains(_cover)) _cover = null;
    sortRollcallPhotos(_photos, _dates, cover: _cover);
  }

  late int _promptOffset;
  late String _prompt;
  String? _selectedMoodId;
  bool _postToDaets = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _photos = List<String>.from(
      widget.existing?.photoPaths.take(kRollcallMaxPhotos) ?? const <String>[],
    );
    _dates.addAll(widget.existing?.photoDates ?? const {});
    if (_photos.isNotEmpty) {
      final first = _photos.first;
      _sortPhotos();
      if (_photos.first != first) {
        _cover = first;
        _sortPhotos();
      }
    }
    _captionCtrl = TextEditingController(text: widget.existing?.caption ?? '');
    _promptOffset = 0;
    _prompt = widget.existing?.prompt ??
        widget.initialPrompt ??
        RollcallProvider.promptForWeek(widget.weekStart);
    _selectedMoodId = widget.existing?.moodId;

    if (widget.initialSource != RollcallInitialSource.none) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.initialSource == RollcallInitialSource.gallery) {
          _pickFromGallery();
        } else if (widget.initialSource ==
            RollcallInitialSource.uploadedMedia) {
          _pickFromUploadedMedia();
        }
      });
    }
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  int get _remainingSlots =>
      (kRollcallMaxPhotos - _photos.length).clamp(0, kRollcallMaxPhotos);

  void _showLimitToast() {
    DaeriToast.show(
      context,
      message: 'maximum $kRollcallMaxPhotos photos per weekly rollcall',
      type: DaeriToastType.info,
    );
  }

  Future<void> _pickFromGallery() async {
    final remaining = _remainingSlots;
    if (remaining <= 0) {
      _showLimitToast();
      return;
    }
    try {
      const gallery = MethodChannel('daeri/rollcall_gallery');
      final picked = await gallery.invokeListMethod<Object?>('pick', {
        'limit': remaining,
        'maxAgeMs': rollcallGalleryAge.inMilliseconds,
      });
      if (picked == null || picked.isEmpty || !mounted) return;
      final accepted = <String, DateTime>{};
      for (final item in picked.whereType<Map<Object?, Object?>>()) {
        final temp = File(item['path'] as String);
        try {
          final stored = await MediaStorage.persistFile(temp.path);
          accepted[stored.path] = DateTime.fromMillisecondsSinceEpoch(
            item['date'] as int,
          );
        } finally {
          try {
            await temp.delete();
          } on FileSystemException {
            // Android can reclaim temporary files independently.
          }
        }
      }
      if (!mounted) return;
      setState(() {
        for (final path in accepted.keys) {
          if (_photos.length >= kRollcallMaxPhotos) break;
          _dates[path] = accepted[path]!;
          if (!_photos.contains(path)) _photos.add(path);
        }
        _sortPhotos();
      });
      if (picked.contains(null)) {
        DaeriToast.show(
          context,
          message: 'skipped photos that could not be verified as taken in the last 7 days',
          type: DaeriToastType.info,
        );
      }
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not access gallery photos',
          type: DaeriToastType.error,
        );
      }
    }
  }

  Future<void> _snapFromCamera() async {
    if (_remainingSlots <= 0) {
      _showLimitToast();
      return;
    }
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 86,
        maxWidth: 1600,
      );
      if (shot == null || !mounted) return;
      final takenAt = DateTime.now();
      try {
        await PlatformHelper.saveImageToDevice(shot.path, album: 'Daeri');
      } catch (_) {}
      String storedPath = shot.path;
      try {
        storedPath = (await MediaStorage.persistFile(shot.path)).path;
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        if (_photos.length < kRollcallMaxPhotos &&
            !_photos.contains(storedPath)) {
          _photos.add(storedPath);
          _dates[storedPath] = takenAt;
          _sortPhotos();
        }
      });
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not open camera',
          type: DaeriToastType.error,
        );
      }
    }
  }

  Future<void> _pickFromUploadedMedia() async {
    JournalProvider? journal;
    try {
      journal = context.read<JournalProvider>();
    } on ProviderNotFoundException {
      journal = null;
    }
    if (journal == null) return;

    final uploaded = collectUploadedDaeriPhotos(journal);
    if (uploaded.isEmpty) {
      DaeriToast.show(
        context,
        message: 'no uploaded photos in daeri yet',
        type: DaeriToastType.info,
      );
      return;
    }

    final updated = await showDaeriBottomSheet<List<String>>(
      context,
      builder: (_) => _UploadedMediaPickerSheet(
        allPhotos: uploaded,
        weekStart: widget.weekStart,
        initialSelected: List<String>.from(_photos),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _photos = updated.take(kRollcallMaxPhotos).toList();
        for (final photo in uploaded) {
          if (_photos.contains(photo.path)) _dates[photo.path] = photo.createdAt;
        }
        _sortPhotos();
      });
    }
  }

  void _makeCover(int index) {
    if (index <= 0 || index >= _photos.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      _cover = _photos[index];
      _sortPhotos();
    });
  }

  void _removePhotoAt(int index) {
    if (index < 0 || index >= _photos.length) return;
    setState(() {
      _photos.removeAt(index);
      _sortPhotos();
    });
  }

  void _shufflePrompt() {
    HapticFeedback.selectionClick();
    setState(() {
      _promptOffset++;
      _prompt = RollcallProvider.promptForWeek(
        widget.weekStart,
        offset: _promptOffset,
      );
    });
  }

  Future<void> _save() async {
    if (_saving || _photos.isEmpty) return;
    setState(() => _saving = true);

    try {
      final rollcallProv = context.read<RollcallProvider>();
      final (saved, wasFirst) = await rollcallProv.saveRollcall(
        photoPaths: _photos,
        photoDates: _dates,
        prompt: _prompt,
        caption: _captionCtrl.text,
        moodId: _selectedMoodId,
        weekDate: widget.weekStart,
      );

      if (_postToDaets && mounted) {
        try {
          final journal = context.read<JournalProvider>();
          final captionText = _captionCtrl.text.trim();
          final range = saved.shortWeekRangeLabel;
          final body = captionText.isNotEmpty
              ? '$captionText ($range) #rollcall'
              : '$_prompt ($range) #rollcall';
          final created = await journal.addEntry(
            body,
            moodId: _selectedMoodId,
            imagePaths: saved.photoPaths,
            tags: const ['rollcall'],
          );
          await rollcallProv.saveRollcall(
            photoPaths: saved.photoPaths,
            prompt: saved.prompt,
            caption: saved.caption,
            moodId: saved.moodId,
            linkedEntryId: created.id,
            weekDate: widget.weekStart,
          );
        } on ProviderNotFoundException {
          // Ignore if JournalProvider is not mounted in isolated tests.
        }
      }

      if (!mounted) return;
      Navigator.pop(context, (saved, wasFirst));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final weekLabel = formatWeekRange(widget.weekStart);
    final isAtLimit = _photos.length >= kRollcallMaxPhotos;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.existing == null
                              ? 'weekly rollcall'
                              : 'edit weekly rollcall',
                          style: AppTextStyles.titleLarge.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          weekLabel,
                          style: AppTextStyles.captionOf(context),
                        ),
                      ],
                    ),
                  ),
                  DaeriChip(
                    label: '${_photos.length} / $kRollcallMaxPhotos',
                    color: isAtLimit
                        ? AppColors.roseDark
                        : AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95),
                    textColor: isAtLimit ? Colors.white : c.roseText,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Source pickers: gallery + uploaded media + quick camera
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromGallery,
                      icon: const Icon(
                        CupertinoIcons.photo_on_rectangle,
                        size: 16,
                      ),
                      label: const Text('gallery'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickFromUploadedMedia,
                      icon: const Icon(
                        CupertinoIcons.collections,
                        size: 16,
                      ),
                      label: const Text('uploaded'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: c.surfaceAlt,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: c.divider),
                    ),
                    child: IconButton(
                      tooltip: 'take photo',
                      onPressed: _snapFromCamera,
                      visualDensity: VisualDensity.compact,
                      color: c.roseText,
                      icon: const Icon(CupertinoIcons.camera, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Selected photos preview grid (max 10)
              if (_photos.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 26,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: c.divider),
                  ),
                  child: Column(
                    children: [
                      const Text('🖼️', style: TextStyle(fontSize: 28)),
                      const SizedBox(height: 6),
                      Text(
                        'pick up to $kRollcallMaxPhotos photos',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'gallery · last 7 days only, or choose uploaded media',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.captionOf(context),
                      ),
                    ],
                  ),
                )
              else ...[
                Row(
                  children: [
                    Text(
                      'selected photos · tap to set cover',
                      style: AppTextStyles.captionOf(context),
                    ),
                    const Spacer(),
                    if (_photos.length > 1)
                      GestureDetector(
                        onTap: () => setState(() {
                          _photos.clear();
                          _cover = null;
                        }),
                        child: Text(
                          'clear',
                          style: AppTextStyles.caption.copyWith(
                            color: c.roseText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _photos.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                  ),
                  itemBuilder: (_, idx) {
                    final path = _photos[idx];
                    final isCover = idx == 0;
                    return GestureDetector(
                      onTap: () => _makeCover(idx),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isCover
                                    ? AppColors.roseDark
                                    : c.divider,
                                width: isCover ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: RollcallPhotoTile(path: path, iconSize: 18),
                          ),
                          Positioned(
                            top: 4,
                            left: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isCover
                                    ? AppColors.roseDark
                                    : Colors.black.withAlpha(145),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                isCover ? 'cover' : '${idx + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 3,
                            right: 3,
                            child: GestureDetector(
                              onTap: () => _removePhotoAt(idx),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(165),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  CupertinoIcons.xmark,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],

              const SizedBox(height: 14),

              // Weekly prompt + shuffle
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'weekly prompt',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: c.textHint,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            _prompt,
                            style: AppTextStyles.labelLarge.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'shuffle prompt',
                      onPressed: _shufflePrompt,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        CupertinoIcons.shuffle,
                        size: 16,
                        color: c.roseText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Caption
              TextField(
                controller: _captionCtrl,
                maxLength: 140,
                style: AppTextStyles.daetBodyOf(context),
                decoration: InputDecoration(
                  hintText: 'add a note for this week...',
                  hintStyle: AppTextStyles.daetBodyOf(context).copyWith(
                    color: c.textHint,
                    fontWeight: FontWeight.w600,
                  ),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),

              // Mood selector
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
                        selected: _selectedMoodId == m.id,
                        onTap: () => setState(
                          () => _selectedMoodId =
                              _selectedMoodId == m.id ? null : m.id,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),

              if (widget.existing?.linkedEntryId == null) ...[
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
                        value: _postToDaets,
                        activeTrackColor: AppColors.roseDark,
                        onChanged: (v) => setState(() => _postToDaets = v),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_saving || _photos.isEmpty) ? null : _save,
                  child: Text(
                    _saving
                        ? 'saving...'
                        : 'save rollcall (${_photos.length}/$kRollcallMaxPhotos)',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _UploadedPickerScope { all, thatWeek }

class _UploadedMediaPickerSheet extends StatefulWidget {
  const _UploadedMediaPickerSheet({
    required this.allPhotos,
    required this.weekStart,
    required this.initialSelected,
  });

  final List<UploadedDaeriPhoto> allPhotos;
  final DateTime weekStart;
  final List<String> initialSelected;

  @override
  State<_UploadedMediaPickerSheet> createState() =>
      _UploadedMediaPickerSheetState();
}

class _UploadedMediaPickerSheetState extends State<_UploadedMediaPickerSheet> {
  late final List<String> _selected;
  _UploadedPickerScope _scope = _UploadedPickerScope.all;

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialSelected);
  }

  List<UploadedDaeriPhoto> get _weekPhotos {
    final targetKey = formatWeekKey(widget.weekStart);
    return widget.allPhotos
        .where((item) => formatWeekKey(item.createdAt) == targetKey)
        .toList(growable: false);
  }

  void _togglePhoto(String path) {
    final existingIdx = _selected.indexOf(path);
    if (existingIdx >= 0) {
      setState(() => _selected.removeAt(existingIdx));
      return;
    }
    if (_selected.length >= kRollcallMaxPhotos) {
      DaeriToast.show(
        context,
        message: 'maximum $kRollcallMaxPhotos photos per weekly rollcall',
        type: DaeriToastType.info,
      );
      return;
    }
    setState(() => _selected.add(path));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final weekPhotos = _weekPhotos;
    final visible =
        _scope == _UploadedPickerScope.all ? widget.allPhotos : weekPhotos;
    final isCurrentWeek =
        formatWeekKey(widget.weekStart) == formatWeekKey(DateTime.now());
    final weekFilterLabel = isCurrentWeek
        ? 'this week (${weekPhotos.length})'
        : 'that week (${weekPhotos.length})';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'uploaded media (${_selected.length}/$kRollcallMaxPhotos)',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  child: const Text('done'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                DaeriFilterChip(
                  label: 'all (${widget.allPhotos.length})',
                  selected: _scope == _UploadedPickerScope.all,
                  onTap: () =>
                      setState(() => _scope = _UploadedPickerScope.all),
                ),
                const SizedBox(width: 8),
                DaeriFilterChip(
                  label: weekFilterLabel,
                  selected: _scope == _UploadedPickerScope.thatWeek,
                  onTap: () =>
                      setState(() => _scope = _UploadedPickerScope.thatWeek),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: DaeriEmptyState(
                        emoji: '🖼️',
                        title: 'no photos in this week',
                        subtitle:
                            'switch to all uploaded media or pick from your gallery.',
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (_, idx) {
                        final item = visible[idx];
                        final selectedIdx = _selected.indexOf(item.path);
                        final isSelected = selectedIdx >= 0;
                        return GestureDetector(
                          onTap: () => _togglePhoto(item.path),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: RollcallPhotoTile(path: item.path),
                              ),
                              if (isSelected)
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.roseDark,
                                      width: 2.5,
                                    ),
                                    color: AppColors.roseDark.withAlpha(45),
                                  ),
                                  alignment: Alignment.topRight,
                                  padding: const EdgeInsets.all(5),
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: const BoxDecoration(
                                      color: AppColors.roseDark,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${selectedIdx + 1}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  top: 5,
                                  right: 5,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(80),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: c.cardBg.withAlpha(220),
                                        width: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
