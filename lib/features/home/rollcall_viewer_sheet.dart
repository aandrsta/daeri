part of 'rollcall_screen.dart';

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
