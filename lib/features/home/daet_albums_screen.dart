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

Future<void> _openAlbumFormSheet(
  BuildContext context, {
  DaetAlbum? existing,
  String? initialEntryId,
  String? initialReplyId,
}) async {
  final albumPhotos = existing != null
      ? context
            .read<JournalProvider>()
            .itemsForAlbum(existing.id)
            .expand((item) => item.imagePaths)
            .where((path) => path.isNotEmpty && File(path).existsSync())
            .toSet()
            .toList(growable: false)
      : const <String>[];

  await showDaeriBottomSheet<void>(
    context,
    builder: (_) => _AlbumFormSheet(
      existing: existing,
      initialEntryId: initialEntryId,
      initialReplyId: initialReplyId,
      albumPhotos: albumPhotos,
    ),
  );
}

class _AlbumFormSheet extends StatefulWidget {
  const _AlbumFormSheet({
    this.existing,
    this.initialEntryId,
    this.initialReplyId,
    required this.albumPhotos,
  });

  final DaetAlbum? existing;
  final String? initialEntryId;
  final String? initialReplyId;
  final List<String> albumPhotos;

  @override
  State<_AlbumFormSheet> createState() => _AlbumFormSheetState();
}

class _AlbumFormSheetState extends State<_AlbumFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late int _selectedColor;
  late ScrapbookPaperTheme _selectedTheme;
  String? _coverPath;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _selectedColor =
        widget.existing?.color ?? AppColors.pastelSwatches.first.toARGB32();
    _selectedTheme = widget.existing?.theme ?? ScrapbookPaperTheme.cream;
    _coverPath = widget.existing?.coverImagePath;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final trimmedTitle = _titleCtrl.text.trim();
    if (trimmedTitle.isEmpty) return;
    final journal = context.read<JournalProvider>();
    if (_isEditing) {
      final trimmedDesc = _descCtrl.text.trim();
      await journal.updateAlbum(
        widget.existing!.copyWith(
          title: trimmedTitle,
          description: trimmedDesc.isEmpty ? null : trimmedDesc,
          clearDescription: trimmedDesc.isEmpty,
          coverImagePath: _coverPath,
          clearCoverImage: _coverPath == null,
          color: _selectedColor,
          paperTheme: _selectedTheme.storageKey,
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        DaeriToast.show(context, message: 'scrapbook cover updated');
      }
      return;
    }
    final created = await journal.createAlbum(
      title: trimmedTitle,
      description: _descCtrl.text,
      coverImagePath: _coverPath,
      color: _selectedColor,
      paperTheme: _selectedTheme.storageKey,
    );
    if (created != null && widget.initialEntryId != null) {
      await journal.addEntryToAlbum(created.id, widget.initialEntryId!);
    }
    if (created != null && widget.initialReplyId != null) {
      await journal.addReplyToAlbum(created.id, widget.initialReplyId!);
    }
    if (mounted) {
      Navigator.pop(context);
      DaeriToast.show(context, message: 'scrapbook album created');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final previewTitle = _titleCtrl.text.trim().isEmpty
        ? 'untitled album'
        : _titleCtrl.text.trim().toLowerCase();
    final previewDesc = _descCtrl.text.trim().toLowerCase();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 12),
            Text(
              _isEditing ? 'edit scrapbook cover' : 'new scrapbook album',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            _AlbumCoverPreview(
              title: previewTitle,
              description: previewDesc.isEmpty ? null : previewDesc,
              coverImagePath: _coverPath,
              color: Color(_selectedColor),
              theme: _selectedTheme,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'album title (e.g. jogja trip, favorites 2026)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'short subtitle (optional)',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'cover photo',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const Spacer(),
                if (_coverPath != null)
                  TextButton(
                    onPressed: () => setState(() => _coverPath = null),
                    child: Text(
                      'remove',
                      style: TextStyle(color: c.textSecondary),
                    ),
                  ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );
                    if (picked != null && mounted) {
                      setState(() => _coverPath = picked.path);
                    }
                  },
                  icon: const Icon(CupertinoIcons.photo, size: 16),
                  label: Text(
                    _coverPath == null ? 'pick photo' : 'change photo',
                  ),
                ),
              ],
            ),
            if (widget.albumPhotos.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'or pick from album photos',
                style: AppTextStyles.captionOf(context),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 54,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.albumPhotos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final path = widget.albumPhotos[idx];
                    final selected = _coverPath == path;
                    return GestureDetector(
                      onTap: () => setState(() => _coverPath = path),
                      child: Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? AppColors.roseDark : c.divider,
                            width: selected ? 2.2 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.file(
                          File(path),
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              'pastel cover color',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: AppColors.pastelSwatches.map((swatch) {
                final val = swatch.toARGB32();
                final selected = val == _selectedColor;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = val),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? c.textPrimary : Colors.transparent,
                        width: 2.2,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text(
              'paper style',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: ScrapbookPaperTheme.values.map((t) {
                return DaeriFilterChip(
                  label: t.label,
                  selected: _selectedTheme == t,
                  onTap: () => setState(() => _selectedTheme = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'save cover' : 'create album'),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
        Positioned(
          top: -6,
          child: WashiTapeStrip(color: color, width: 64),
        ),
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
                            subtitle:
                                'group favorite daets by trip, concert, or season to read them sequentially',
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
                      final autoCover = album.coverImagePath ??
                          items
                              .expand((e) => e.imagePaths)
                              .where((p) => p.isNotEmpty && File(p).existsSync())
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
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    if (hasCover)
                                      Image.file(
                                        File(autoCover),
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      )
                                    else
                                      Container(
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
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: GestureDetector(
                                        onTap: () => _openAlbumFormSheet(
                                          context,
                                          existing: album,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: c.cardBg.withAlpha(210),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: c.divider,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Icon(
                                            CupertinoIcons.pencil,
                                            size: 13,
                                            color: c.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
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
            _ScrapbookPickerFilter.replies =>
              allReplies.toList(growable: false),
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
                    'tap to add · hold any daet to preview',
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
                            onTap: () =>
                                setSheetState(() => pickerFilter = f),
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
                          ? 'no daet replies available yet'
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
                          final dateStr = DateFormat(
                            'd MMM yyyy',
                          ).format(item.createdAt).toLowerCase();
                          final validImgCount = item.imagePaths
                              .where((p) => p.isNotEmpty && File(p).existsSync())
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
                                    ? Color(album.color).withAlpha(
                                        c.isDark ? 55 : 75,
                                      )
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
                                                    style: AppTextStyles.caption,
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
                                      color:
                                          selected ? c.textPrimary : c.roseText,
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
                  final dateLabel = DateFormat(
                    'EEE, d MMM yyyy · HH:mm',
                  ).format(item.createdAt).toLowerCase();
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
                                              : 'daet preview',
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
    final hasCover = album.coverImagePath != null &&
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
            icon: const Icon(CupertinoIcons.pencil, size: 19),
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
            icon: const Icon(CupertinoIcons.trash, size: 19),
            onPressed: () async {
              final ok = await showDaeriConfirmDialog(
                context,
                title: 'delete "${album.title}"?',
                message:
                    'this removes the album only; your daets remain safe in the timeline.',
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
                                  icon: CupertinoIcons.pencil,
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
                final dateLabel = DateFormat(
                  'EEE, d MMM yyyy · HH:mm',
                ).format(item.createdAt).toLowerCase();
                final validImages = item.imagePaths
                    .where((p) => p.isNotEmpty && File(p).existsSync())
                    .toList();
                final tapeColor = AppColors
                    .pastelSwatches[indexed.key % AppColors.pastelSwatches.length];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      DaeriCard(
                        onTap: () => context.push('/tweet/${item.parentEntryId}'),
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
                                style: AppTextStyles.daetBody,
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
                    activeColor: Color(album.color).withAlpha(
                      c.isDark ? 120 : 160,
                    ),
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
                                    crossAxisCount: photos.length == 1 ? 1 : 2,
                                    mainAxisSpacing: 6,
                                    crossAxisSpacing: 6,
                                    childAspectRatio:
                                        photos.length == 1 ? 1.5 : 1.0,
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
