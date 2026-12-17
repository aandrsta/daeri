part of 'rollcall_screen.dart';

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

