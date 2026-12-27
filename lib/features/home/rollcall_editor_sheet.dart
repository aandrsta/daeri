import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/widgets/widgets.dart';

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
            ? const Center(child: Text('📷', style: TextStyle(fontSize: 36)))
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
                  Expanded(child: _tile(items[rows[r][col]], rows[r][col])),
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
    return GestureDetector(onTap: () => onTapPhoto!(index), child: child);
  }
}

/// Safe image renderer with graceful pastel fallback for missing/unreadable files.
class RollcallPhotoTile extends StatelessWidget {
  const RollcallPhotoTile({super.key, required this.path, this.iconSize = 22});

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
          child: Icon(CupertinoIcons.photo, size: iconSize, color: c.textHint),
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
          child: Icon(CupertinoIcons.photo, size: iconSize, color: c.textHint),
        ),
      ),
    );
  }
}

/// Creates a weekly rollcall from uploaded photos.
class RollcallEditorSheet extends StatefulWidget {
  const RollcallEditorSheet({
    super.key,
    required this.weekStart,
    this.initialPrompt,
  });

  final DateTime weekStart;
  final String? initialPrompt;

  static Future<RollcallModel?> show(
    BuildContext context, {
    required DateTime weekStart,
    String? initialPrompt,
  }) {
    return showDaeriBottomSheet<RollcallModel>(
      context,
      builder: (_) => RollcallEditorSheet(
        weekStart: weekStart,
        initialPrompt: initialPrompt,
      ),
    );
  }

  @override
  State<RollcallEditorSheet> createState() => _RollcallEditorSheetState();
}

class _RollcallEditorSheetState extends State<RollcallEditorSheet> {
  final _captionCtrl = TextEditingController();
  List<String> _photos = [];
  final _dates = <String, DateTime>{};
  String? _cover;

  void _sortPhotos() {
    if (!_photos.contains(_cover)) _cover = null;
    sortRollcallPhotos(_photos, _dates, cover: _cover);
  }

  late int _promptOffset;
  late String _prompt;
  bool _postToDaets = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _promptOffset = 0;
    _prompt =
        widget.initialPrompt ??
        RollcallProvider.promptForWeek(widget.weekStart);
  }

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromUploadedMedia() async {
    final uploaded = collectUploadedDaeriPhotos(
      context.read<JournalProvider>(),
      weekStart: widget.weekStart,
    );
    final updated = await showDaeriBottomSheet<List<String>>(
      context,
      builder: (_) => _UploadedMediaPickerSheet(
        photos: uploaded,
        weekStart: widget.weekStart,
        initialSelected: _photos
            .where((path) => uploaded.any((p) => p.path == path))
            .toList(),
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _photos = updated.take(kRollcallMaxPhotos).toList();
        for (final photo in uploaded) {
          if (_photos.contains(photo.path)) {
            _dates[photo.path] = photo.createdAt;
          }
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
      final journal = context.read<JournalProvider>();
      final paths = List<String>.of(_photos);
      final postToDaets = _postToDaets;
      final saved = await rollcallProv.saveRollcall(
        journal: journal,
        photoPaths: paths,
        prompt: _prompt,
        caption: _captionCtrl.text,
        weekDate: widget.weekStart,
      );

      if (postToDaets) {
        try {
          final captionText = saved.caption ?? '';
          final range = saved.shortWeekRangeLabel;
          final body = captionText.isNotEmpty
              ? '$captionText ($range) #rollcall'
              : '${saved.prompt} ($range) #rollcall';
          final created = await journal.addEntry(
            body,
            imagePaths: paths,
            tags: const ['rollcall'],
          );
          await rollcallProv.linkDaet(saved.id, created.id);
        } catch (_) {
          if (mounted) {
            DaeriToast.show(
              context,
              message: 'rollcall saved, but could not link a daet',
            );
          }
        }
      }

      if (!mounted) return;
      Navigator.pop(context, saved);
    } on ArgumentError {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'choose available photos from this week again',
        );
      }
    } catch (_) {
      if (mounted) {
        DaeriToast.show(context, message: 'could not save rollcall');
      }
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
                          'weekly rollcall',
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

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _pickFromUploadedMedia,
                  icon: const Icon(CupertinoIcons.collections, size: 16),
                  label: const Text('uploaded media'),
                ),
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
                        'from daets and replies posted that week',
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
                                color: isCover ? AppColors.roseDark : c.divider,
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
                  hintStyle: AppTextStyles.daetBodyOf(context)
                      .copyWith(color: c.textHint, fontWeight: FontWeight.w600),
                  counterText: '',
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
                    Icon(CupertinoIcons.sparkles, size: 16, color: c.roseText),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'also post to daets timeline',
                        style: AppTextStyles.labelLarge.copyWith(
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    CupertinoSwitch(
                      value: _postToDaets,
                      activeTrackColor: AppColors.roseDark,
                      onChanged: (v) => setState(() => _postToDaets = v),
                    ),
                  ],
                ),
              ),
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

class _UploadedMediaPickerSheet extends StatefulWidget {
  const _UploadedMediaPickerSheet({
    required this.photos,
    required this.weekStart,
    required this.initialSelected,
  });

  final List<UploadedDaeriPhoto> photos;
  final DateTime weekStart;
  final List<String> initialSelected;

  @override
  State<_UploadedMediaPickerSheet> createState() =>
      _UploadedMediaPickerSheetState();
}

class _UploadedMediaPickerSheetState extends State<_UploadedMediaPickerSheet> {
  late final List<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.initialSelected);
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
    final visible = widget.photos;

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
            Text(
              formatWeekRange(widget.weekStart),
              style: AppTextStyles.captionOf(context),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: DaeriEmptyState(
                        emoji: '🖼️',
                        title: 'no photos uploaded that week',
                        subtitle:
                            'photos from daets and replies will appear here.',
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
