part of 'daet_albums_screen.dart';

enum _ScrapbookPickerFilter { all, daets, replies }

/// Sequential scrapbook reader for a single [DaetAlbum].
class DaetAlbumDetailScreen extends StatelessWidget {
  const DaetAlbumDetailScreen({super.key, required this.albumId});

  final String albumId;

  Future<void> _openAddEntriesPicker(
    BuildContext context,
    DaetAlbum album,
  ) async {
    var pickerFilter = _ScrapbookPickerFilter.all;
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final journal = ctx.watch<JournalProvider>();
          final c = ctx.daeriColors;
          final allDaets = journal.entries
              .where((e) => !e.isLockedCapsule)
              .map(ScrapbookItem.entry);
          final allReplies = journal.allPickableReplies.map(
            (r) => ScrapbookItem.reply(
              r,
              parentEntry: journal.getEntryById(r.entryId),
            ),
          );
          final pickable = switch (pickerFilter) {
            _ScrapbookPickerFilter.all => [
              ...allDaets,
              ...allReplies,
            ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
            _ScrapbookPickerFilter.daets => allDaets.toList(growable: false),
            _ScrapbookPickerFilter.replies => allReplies.toList(
              growable: false,
            ),
          };
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.66,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: DaeriSheetHandle()),
                  const SizedBox(height: 12),
                  Text(
                    'pick memories for "${album.title}"',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'tap to add · hold any daets to preview',
                    style: AppTextStyles.captionOf(ctx),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _ScrapbookPickerFilter.values) ...[
                          DaeriFilterChip(
                            label: f.name,
                            selected: pickerFilter == f,
                            activeColor: AppColors.dustyRose.withAlpha(
                              c.isDark ? 120 : 150,
                            ),
                            activeTextColor: c.textPrimary,
                            unselectedColor: c.surfaceAlt,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            onTap: () => setSheetState(() => pickerFilter = f),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (pickable.isEmpty)
                    Text(
                      pickerFilter == _ScrapbookPickerFilter.replies
                          ? 'no daets replies available yet'
                          : 'no daets available yet',
                      style: AppTextStyles.caption,
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        itemCount: pickable.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final item = pickable[i];
                          final selected = item.isReply
                              ? journal.isReplyInAlbum(album.id, item.id)
                              : journal.isEntryInAlbum(album.id, item.id);
                          final dateStr = DateFormat('d MMM yyyy')
                              .format(item.createdAt)
                              .toLowerCase();
                          final validImgCount = item.imagePaths
                              .where(
                                (p) => p.isNotEmpty && File(p).existsSync(),
                              )
                              .length;
                          final hasVideo = item.videoPaths.isNotEmpty;
                          final hasSong =
                              item.songTitle != null &&
                              item.songTitle!.isNotEmpty;
                          final hasVoice =
                              item.voiceNotePath != null &&
                              item.voiceNotePath!.isNotEmpty;
                          final hasLocation = item.location != null;
                          final previewBody = DaetLinkParser.stripLinks(
                            item.body,
                          );
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onLongPress: () {
                              HapticFeedback.mediumImpact();
                              _showScrapbookItemPreview(
                                ctx,
                                album: album,
                                item: item,
                              );
                            },
                            onTap: () async {
                              if (item.isReply) {
                                if (selected) {
                                  await journal.removeReplyFromAlbum(
                                    album.id,
                                    item.id,
                                  );
                                } else {
                                  await journal.addReplyToAlbum(
                                    album.id,
                                    item.id,
                                  );
                                }
                              } else {
                                if (selected) {
                                  await journal.removeEntryFromAlbum(
                                    album.id,
                                    item.id,
                                  );
                                } else {
                                  await journal.addEntryToAlbum(
                                    album.id,
                                    item.id,
                                  );
                                }
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: selected
                                    ? Color(album.color)
                                          .withAlpha(c.isDark ? 55 : 75)
                                    : c.surfaceAlt,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? Color(album.color)
                                      : c.divider,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (item.isReply) ...[
                                          Row(
                                            children: [
                                              DaeriChip(
                                                label: 'reply',
                                                color: AppColors.lavender
                                                    .withAlpha(
                                                      c.isDark ? 70 : 120,
                                                    ),
                                                textColor: c.textPrimary,
                                              ),
                                              if (item.parentEntry != null) ...[
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    'to: ${item.parentEntry!.body}',
                                                    style:
                                                        AppTextStyles.caption,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                        ],
                                        Text(
                                          previewBody.isEmpty
                                              ? '(media attachment)'
                                              : previewBody,
                                          style: AppTextStyles.bodyMedium,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(
                                              dateStr,
                                              style: AppTextStyles.caption,
                                            ),
                                            if (validImgCount > 0) ...[
                                              const SizedBox(width: 7),
                                              Icon(
                                                CupertinoIcons.photo,
                                                size: 11,
                                                color: c.textHint,
                                              ),
                                            ],
                                            if (hasVideo) ...[
                                              const SizedBox(width: 5),
                                              Icon(
                                                CupertinoIcons.play_rectangle,
                                                size: 11,
                                                color: c.textHint,
                                              ),
                                            ],
                                            if (hasVoice) ...[
                                              const SizedBox(width: 5),
                                              Icon(
                                                CupertinoIcons.mic,
                                                size: 11,
                                                color: c.textHint,
                                              ),
                                            ],
                                            if (hasSong) ...[
                                              const SizedBox(width: 5),
                                              Icon(
                                                CupertinoIcons.music_note_2,
                                                size: 11,
                                                color: c.textHint,
                                              ),
                                            ],
                                            if (hasLocation) ...[
                                              const SizedBox(width: 5),
                                              Icon(
                                                CupertinoIcons.placemark,
                                                size: 11,
                                                color: c.textHint,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    selected ? 'added' : '+ add',
                                    style: AppTextStyles.caption.copyWith(
                                      color: selected
                                          ? c.textPrimary
                                          : c.roseText,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showScrapbookItemPreview(
    BuildContext context, {
    required DaetAlbum album,
    required ScrapbookItem item,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close preview',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (_, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
      pageBuilder: (dialogCtx, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: Material(
              color: Colors.transparent,
              child: Builder(
                builder: (ctx) {
                  final journal = ctx.watch<JournalProvider>();
                  final c = ctx.daeriColors;
                  final accent = Color(album.color);
                  final isAdded = item.isReply
                      ? journal.isReplyInAlbum(album.id, item.id)
                      : journal.isEntryInAlbum(album.id, item.id);
                  final mood = findMoodMeta(item.moodId);
                  final dateLabel = DateFormat('EEE, d MMM yyyy · HH:mm')
                      .format(item.createdAt)
                      .toLowerCase();
                  final validImages = item.imagePaths
                      .where((p) => p.isNotEmpty && File(p).existsSync())
                      .toList();
                  final cleanBody = DaetLinkParser.stripLinks(item.body);

                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 420,
                      maxHeight: MediaQuery.of(ctx).size.height * 0.72,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.cardBg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: accent.withAlpha(c.isDark ? 140 : 190),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(c.isDark ? 110 : 45),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (mood != null) ...[
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: mood.color.withAlpha(
                                      c.isDark ? 70 : 110,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      mood.emoji,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        DaeriChip(
                                          label: item.isReply
                                              ? 'reply preview'
                                              : 'daets preview',
                                          color: accent.withAlpha(
                                            c.isDark ? 55 : 90,
                                          ),
                                          textColor: c.textPrimary,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      dateLabel,
                                      style: AppTextStyles.captionOf(ctx),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.of(dialogCtx).pop(),
                                icon: Icon(
                                  CupertinoIcons.xmark_circle_fill,
                                  size: 20,
                                  color: c.textHint,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Flexible(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (item.isReply &&
                                      item.parentEntry != null) ...[
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.surfaceAlt,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: c.divider),
                                      ),
                                      child: Text(
                                        'replying to: ${item.parentEntry!.body}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.captionOf(ctx),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                  if (cleanBody.isNotEmpty)
                                    SimpleMarkdownText(content: cleanBody)
                                  else
                                    Text(
                                      '(media attachment)',
                                      style: AppTextStyles.mutedOf(ctx),
                                    ),
                                  if (validImages.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    if (validImages.length == 1)
                                      GestureDetector(
                                        onTap: () => FullscreenImageViewer.show(
                                          ctx,
                                          imagePaths: validImages,
                                          initialIndex: 0,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          child: Image.file(
                                            File(validImages.first),
                                            height: 190,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      )
                                    else
                                      SizedBox(
                                        height: 140,
                                        child: ListView.separated(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: validImages.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(width: 8),
                                          itemBuilder: (_, idx) =>
                                              GestureDetector(
                                                onTap: () =>
                                                    FullscreenImageViewer.show(
                                                      ctx,
                                                      imagePaths: validImages,
                                                      initialIndex: idx,
                                                    ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: Image.file(
                                                    File(validImages[idx]),
                                                    width: 140,
                                                    height: 140,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              ),
                                        ),
                                      ),
                                  ],
                                  if (item.videoPaths.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    DaeriChip(
                                      label: 'video attached',
                                      color: AppColors.sky.withAlpha(
                                        c.isDark ? 65 : 100,
                                      ),
                                      textColor: c.textPrimary,
                                    ),
                                  ],
                                  if (item.voiceNotePath != null &&
                                      item.voiceNotePath!.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    DaeriChip(
                                      label: 'voice note attached',
                                      color: AppColors.lavender.withAlpha(
                                        c.isDark ? 65 : 100,
                                      ),
                                      textColor: c.textPrimary,
                                    ),
                                  ],
                                  if (item.songTitle != null &&
                                      item.songTitle!.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    SongAttachmentCard(
                                      title: item.songTitle!,
                                      artist:
                                          item.songArtist ?? 'unknown artist',
                                      artworkUrl: item.songArtworkUrl,
                                      previewUrl: item.songPreviewUrl,
                                      startMs: item.songStartMs,
                                      endMs: item.songEndMs,
                                    ),
                                  ],
                                  if (item.location != null ||
                                      (item.weatherId != null &&
                                          item.weatherId!.isNotEmpty)) ...[
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        if (item.location != null)
                                          LocationBadgePill(
                                            location: item.location!,
                                            showAddress: true,
                                          ),
                                        if (item.weatherId != null &&
                                            item.weatherId!.isNotEmpty)
                                          WeatherStampBadge(
                                            weatherId: item.weatherId!,
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    if (item.isReply) {
                                      if (isAdded) {
                                        await journal.removeReplyFromAlbum(
                                          album.id,
                                          item.id,
                                        );
                                      } else {
                                        await journal.addReplyToAlbum(
                                          album.id,
                                          item.id,
                                        );
                                      }
                                    } else {
                                      if (isAdded) {
                                        await journal.removeEntryFromAlbum(
                                          album.id,
                                          item.id,
                                        );
                                      } else {
                                        await journal.addEntryToAlbum(
                                          album.id,
                                          item.id,
                                        );
                                      }
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isAdded
                                        ? c.surfaceAlt
                                        : AppColors.roseDark,
                                    foregroundColor: isAdded
                                        ? c.textPrimary
                                        : Colors.white,
                                  ),
                                  child: Text(
                                    isAdded
                                        ? 'remove from album'
                                        : 'add to album',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => Navigator.of(dialogCtx).pop(),
                                child: const Text('close'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final album = journal.albums.where((a) => a.id == albumId).firstOrNull;
    if (album == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('album')),
        body: const Center(child: Text('album not found')),
      );
    }

    final items = journal.itemsForAlbum(album.id);
    final c = context.daeriColors;
    final accent = Color(album.color);
    final hasCover =
        album.coverImagePath != null &&
        File(album.coverImagePath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(album.title),
        actions: [
          IconButton(
            tooltip: 'edit cover',
            icon: const Icon(Icons.edit_rounded, size: 19),
            onPressed: () => _openAlbumFormSheet(context, existing: album),
          ),
          IconButton(
            tooltip: 'paper style',
            icon: const Icon(CupertinoIcons.paintbrush, size: 19),
            onPressed: () => _openPaperThemePicker(context, journal, album),
          ),
          if (items.isNotEmpty)
            IconButton(
              tooltip: 'export collage',
              icon: const Icon(CupertinoIcons.share, size: 19),
              onPressed: () => _ScrapbookCollageSheet.show(
                context,
                album: album,
                items: items,
              ),
            ),
          IconButton(
            tooltip: 'add daets',
            icon: const Icon(CupertinoIcons.plus_circle_fill, size: 21),
            onPressed: () => _openAddEntriesPicker(context, album),
          ),
          IconButton(
            tooltip: 'delete album',
            icon: const Icon(Icons.delete_outline_rounded, size: 19),
            onPressed: () async {
              final ok = await showDaeriConfirmDialog(
                context,
                title: 'delete "${album.title}"?',
                message: 'this removes the album only; your daets remain safe in the timeline.',
                confirmLabel: 'delete',
              );
              if (ok && context.mounted) {
                await journal.deleteAlbum(album.id);
                if (context.mounted) Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: ScrapbookPaperBackground(
        theme: album.theme,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
          children: [
            // Scrapbook Cover Header with Washi Tape Accent
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: accent.withAlpha(c.isDark ? 45 : 70),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: accent.withAlpha(160)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasCover)
                        Image.file(
                          File(album.coverImagePath!),
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              album.title,
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (album.description != null &&
                                album.description!.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                album.description!,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${items.length} ${items.length == 1 ? 'page' : 'pages'} · ${album.theme.label}',
                                    style: AppTextStyles.caption,
                                  ),
                                ),
                                DaeriFilterChip(
                                  label: 'edit cover',
                                  icon: Icons.edit_rounded,
                                  selected: false,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  onTap: () => _openAlbumFormSheet(
                                    context,
                                    existing: album,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: -7,
                  child: WashiTapeStrip(color: accent, width: 78),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (items.isEmpty)
              DaeriCard(
                child: Column(
                  children: [
                    Text(
                      'this scrapbook has no pages yet',
                      style: AppTextStyles.labelLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'tap the + button above to add daets or replies to "${album.title}"',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => _openAddEntriesPicker(context, album),
                      child: const Text('+ add memories'),
                    ),
                  ],
                ),
              )
            else
              ...items.asMap().entries.map((indexed) {
                final pageNum = indexed.key + 1;
                final item = indexed.value;
                final dateLabel = DateFormat('EEE, d MMM yyyy · HH:mm')
                    .format(item.createdAt)
                    .toLowerCase();
                final validImages = item.imagePaths
                    .where((p) => p.isNotEmpty && File(p).existsSync())
                    .toList();
                final tapeColor =
                    AppColors.pastelSwatches[indexed.key %
                        AppColors.pastelSwatches.length];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      DaeriCard(
                        onTap: () =>
                            context.push('/tweet/${item.parentEntryId}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                DaeriChip(
                                  label: 'page $pageNum',
                                  color: accent.withAlpha(c.isDark ? 55 : 95),
                                  textColor: c.textPrimary,
                                ),
                                if (item.isReply) ...[
                                  const SizedBox(width: 6),
                                  DaeriChip(
                                    label: 'reply',
                                    color: AppColors.lavender.withAlpha(
                                      c.isDark ? 65 : 110,
                                    ),
                                    textColor: c.textPrimary,
                                  ),
                                ],
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    dateLabel,
                                    style: AppTextStyles.caption,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => item.isReply
                                      ? journal.removeReplyFromAlbum(
                                          album.id,
                                          item.id,
                                        )
                                      : journal.removeEntryFromAlbum(
                                          album.id,
                                          item.id,
                                        ),
                                  child: Icon(
                                    CupertinoIcons.xmark_circle,
                                    size: 16,
                                    color: c.textHint,
                                  ),
                                ),
                              ],
                            ),
                            if (item.isReply && item.parentEntry != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                'replying to: ${item.parentEntry!.body}',
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 10),
                            if (DaetLinkParser.stripLinks(item.body).isNotEmpty)
                              SimpleMarkdownText(
                                content: DaetLinkParser.stripLinks(item.body),
                              )
                            else
                              Text(
                                '(media attachment)',
                                style: AppTextStyles.daetBodyOf(context),
                              ),
                            if (item.location != null ||
                                (item.weatherId != null &&
                                    item.weatherId!.isNotEmpty)) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (item.location != null)
                                    LocationBadgePill(location: item.location!),
                                  if (item.weatherId != null &&
                                      item.weatherId!.isNotEmpty)
                                    WeatherStampBadge(
                                      weatherId: item.weatherId!,
                                    ),
                                ],
                              ),
                            ],
                            if (validImages.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.topCenter,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: Image.file(
                                      File(validImages.first),
                                      height: 170,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: -6,
                                    child: WashiTapeStrip(
                                      color: tapeColor,
                                      width: 60,
                                      angle: indexed.key.isEven ? -0.05 : 0.05,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      Positioned(
                        top: -6,
                        right: 26,
                        child: WashiTapeStrip(
                          color: tapeColor,
                          width: 48,
                          height: 13,
                          angle: indexed.key.isEven ? 0.06 : -0.06,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Future<void> _openPaperThemePicker(
    BuildContext context,
    JournalProvider journal,
    DaetAlbum album,
  ) async {
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) {
        final c = ctx.daeriColors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Text(
                'scrapbook paper style',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ScrapbookPaperTheme.values.map((t) {
                  final selected = album.theme == t;
                  return DaeriFilterChip(
                    label: t.label,
                    selected: selected,
                    activeColor: Color(album.color)
                        .withAlpha(c.isDark ? 120 : 160),
                    activeTextColor: c.textPrimary,
                    unselectedColor: c.surfaceAlt,
                    onTap: () async {
                      await journal.updateAlbum(
                        album.copyWith(paperTheme: t.storageKey),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

