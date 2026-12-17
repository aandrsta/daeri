part of 'daet_albums_screen.dart';

class _ScrapbookCollageSheet extends StatefulWidget {
  const _ScrapbookCollageSheet({required this.album, required this.items});

  final DaetAlbum album;
  final List<ScrapbookItem> items;

  static Future<void> show(
    BuildContext context, {
    required DaetAlbum album,
    required List<ScrapbookItem> items,
  }) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => _ScrapbookCollageSheet(album: album, items: items),
    );
  }

  @override
  State<_ScrapbookCollageSheet> createState() => _ScrapbookCollageSheetState();
}

class _ScrapbookCollageSheetState extends State<_ScrapbookCollageSheet> {
  final _repaintKey = GlobalKey();
  bool _busy = false;

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.saveToGallery(
      context,
      _repaintKey,
      prefix: 'daeri_scrapbook',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.shareImage(
      context,
      _repaintKey,
      prefix: 'daeri_scrapbook',
      text: widget.album.title,
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Color(widget.album.color);
    final highlights = widget.items.take(4).toList(growable: false);
    final photos = widget.items
        .expand((i) => i.imagePaths)
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .take(4)
        .toList(growable: false);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Text(
                'export scrapbook collage',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: SizedBox(
                      width: 320,
                      child: ScrapbookPaperBackground(
                        theme: widget.album.theme,
                        forceLightPaper: true,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: WashiTapeStrip(color: accent, width: 82),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                widget.album.title,
                                style: AppTextStyles.titleLarge.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (widget.album.description != null &&
                                  widget.album.description!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  widget.album.description!,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              if (photos.isNotEmpty) ...[
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: photos.length == 1
                                            ? 1
                                            : 2,
                                        mainAxisSpacing: 6,
                                        crossAxisSpacing: 6,
                                        childAspectRatio: photos.length == 1
                                            ? 1.5
                                            : 1.0,
                                      ),
                                  itemCount: photos.length,
                                  itemBuilder: (_, idx) => ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Image.file(
                                      File(photos[idx]),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              ...highlights.map((item) {
                                final d = DateFormat('d MMM yyyy')
                                    .format(item.createdAt)
                                    .toLowerCase();
                                return Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 7),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(220),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: accent.withAlpha(140),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.body.isEmpty
                                            ? '(photo memory)'
                                            : item.body,
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(
                                              color: AppColors.textPrimary,
                                              fontSize: 12.5,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        [
                                          d,
                                          if (item.location != null)
                                            item.location!.name.toLowerCase(),
                                        ].join(' · '),
                                        style: AppTextStyles.caption.copyWith(
                                          color: AppColors.textSecondary,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${widget.items.length} ${widget.items.length == 1 ? 'memory' : 'memories'}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  Text(
                                    'daeri scrapbook',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: AppColors.roseDark,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _save,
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
                      onPressed: _busy ? null : _share,
                      icon: const Icon(CupertinoIcons.share, size: 16),
                      label: const Text('share collage'),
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
