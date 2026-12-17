import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

part 'album_form_sheet.dart';
part 'daet_album_detail_screen.dart';
part 'scrapbook_collage_sheet.dart';

/// Opens a quick bottom sheet to add/remove an entry or reply across Scrapbook Albums.
Future<void> showAlbumPickerSheet(
  BuildContext context,
  String? entryId, {
  String? replyId,
}) async {
  if (entryId == null && replyId == null) return;
  await showDaeriBottomSheet<void>(
    context,
    builder: (ctx) {
      final journal = ctx.watch<JournalProvider>();
      final c = ctx.daeriColors;
      final albums = journal.albums;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    replyId != null
                        ? 'add reply to scrapbook'
                        : 'add to scrapbook album',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openAlbumFormSheet(
                        context,
                        initialEntryId: entryId,
                        initialReplyId: replyId,
                      );
                    },
                    child: const Text('+ new'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (albums.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'no scrapbook albums yet — tap "+ new" to create your first themed album',
                    style: AppTextStyles.caption,
                  ),
                )
              else
                ...albums.map((album) {
                  final included = replyId != null
                      ? journal.isReplyInAlbum(album.id, replyId)
                      : journal.isEntryInAlbum(album.id, entryId!);
                  final accent = Color(album.color);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        if (replyId != null) {
                          if (included) {
                            await journal.removeReplyFromAlbum(
                              album.id,
                              replyId,
                            );
                          } else {
                            await journal.addReplyToAlbum(album.id, replyId);
                          }
                        } else if (entryId != null) {
                          if (included) {
                            await journal.removeEntryFromAlbum(
                              album.id,
                              entryId,
                            );
                          } else {
                            await journal.addEntryToAlbum(album.id, entryId);
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: included
                              ? accent.withAlpha(c.isDark ? 55 : 75)
                              : c.surfaceAlt,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: included ? accent : c.divider,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                album.title,
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              included ? 'saved' : 'add',
                              style: AppTextStyles.caption.copyWith(
                                color: included ? c.textPrimary : c.roseText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    },
  );
}


class _AlbumCoverPreview extends StatelessWidget {
  const _AlbumCoverPreview({
    required this.title,
    required this.description,
    required this.coverImagePath,
    required this.color,
    required this.theme,
  });

  final String title;
  final String? description;
  final String? coverImagePath;
  final Color color;
  final ScrapbookPaperTheme theme;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final hasCover =
        coverImagePath != null && File(coverImagePath!).existsSync();

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: color.withAlpha(c.isDark ? 45 : 70),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withAlpha(160)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasCover)
                Image.file(
                  File(coverImagePath!),
                  height: 92,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (description != null && description!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'cover preview · ${theme.label}',
                      style: AppTextStyles.captionOf(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(top: -6, child: WashiTapeStrip(color: color, width: 64)),
      ],
    );
  }
}

/// Overview screen of all themed Daet Scrapbook Albums.
class DaetAlbumsScreen extends StatelessWidget {
  const DaetAlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    RollcallProvider? rollcall;
    try {
      rollcall = context.watch<RollcallProvider>();
    } on ProviderNotFoundException {
      rollcall = null;
    }
    final albums = journal.albums;
    final c = context.daeriColors;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('scrapbook albums'),
        actions: [
          IconButton(
            tooltip: 'new album',
            icon: const Icon(CupertinoIcons.plus_circle_fill, size: 22),
            onPressed: () => _openAlbumFormSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: _MemoriesHubPill(
                    icon: CupertinoIcons.music_albums_fill,
                    label: 'mixtape',
                    count: journal.mixtapeTracks.length,
                    accent: AppColors.roseDark,
                    bg: AppColors.dustyRose.withAlpha(c.isDark ? 45 : 65),
                    onTap: () => context.push('/mixtape'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MemoriesHubPill(
                    icon: CupertinoIcons.placemark_fill,
                    label: 'places',
                    count: journal.placeMemoryGroups.length,
                    accent: AppColors.sageDark,
                    bg: AppColors.sage.withAlpha(c.isDark ? 45 : 65),
                    onTap: () => context.push('/places'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MemoriesHubPill(
                    icon: CupertinoIcons.camera_fill,
                    label: 'rollcall',
                    count: rollcall?.rollcalls.length ?? 0,
                    accent: AppColors.lavenderDark,
                    bg: AppColors.lavender.withAlpha(c.isDark ? 45 : 65),
                    onTap: () => context.push('/rollcall'),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: albums.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DaeriEmptyState(
                            emoji: '📖',
                            title: 'no scrapbook albums yet',
                            subtitle: 'group favorite daets by trip, concert, or season to read them sequentially',
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _openAlbumFormSheet(context),
                            icon: const Icon(CupertinoIcons.add, size: 16),
                            label: const Text('create first album'),
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: context.adaptiveAspectRatio(0.84),
                    ),
                    itemCount: albums.length,
                    itemBuilder: (ctx, i) {
                      final album = albums[i];
                      final items = journal.itemsForAlbum(album.id);
                      final accent = Color(album.color);
                      final autoCover =
                          album.coverImagePath ??
                          items
                              .expand((e) => e.imagePaths)
                              .where(
                                (p) => p.isNotEmpty && File(p).existsSync(),
                              )
                              .firstOrNull;
                      final hasCover =
                          autoCover != null && File(autoCover).existsSync();

                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                DaetAlbumDetailScreen(albumId: album.id),
                          ),
                        ),
                        onLongPress: () {
                          HapticFeedback.mediumImpact();
                          _openAlbumFormSheet(context, existing: album);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: c.cardBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: accent.withAlpha(c.isDark ? 120 : 180),
                              width: 1.3,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: hasCover
                                    ? Image.file(
                                        File(autoCover),
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: double.infinity,
                                        color: accent.withAlpha(
                                          c.isDark ? 55 : 85,
                                        ),
                                        child: Center(
                                          child: Icon(
                                            CupertinoIcons.book_fill,
                                            size: 36,
                                            color: c.textPrimary.withAlpha(160),
                                          ),
                                        ),
                                      ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(11),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      album.title,
                                      style: AppTextStyles.labelLarge.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${items.length} ${items.length == 1 ? 'memory' : 'memories'} · ${album.theme.label}',
                                      style: AppTextStyles.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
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
    );
  }
}


class _MemoriesHubPill extends StatelessWidget {
  const _MemoriesHubPill({
    required this.icon,
    required this.label,
    required this.count,
    required this.accent,
    required this.bg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final Color accent;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withAlpha(c.isDark ? 95 : 130)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: accent),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.labelLarge.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$count',
              style: AppTextStyles.caption.copyWith(
                color: c.textSecondary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

