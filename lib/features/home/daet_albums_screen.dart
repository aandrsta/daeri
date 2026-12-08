import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Opens a quick bottom sheet to add/remove [entryId] across Scrapbook Albums.
Future<void> showAlbumPickerSheet(BuildContext context, String entryId) async {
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
                    'add to scrapbook album',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openCreateAlbumSheet(context, initialEntryId: entryId);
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
                  final included = journal.isEntryInAlbum(album.id, entryId);
                  final accent = Color(album.color);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        if (included) {
                          await journal.removeEntryFromAlbum(album.id, entryId);
                        } else {
                          await journal.addEntryToAlbum(album.id, entryId);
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

Future<void> _openCreateAlbumSheet(
  BuildContext context, {
  String? initialEntryId,
}) async {
  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  var selectedColor = AppColors.pastelSwatches.first.toARGB32();
  String? coverPath;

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
                Text(
                  'new scrapbook album',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'album title (e.g. jogja trip, favorites 2026)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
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
                    TextButton.icon(
                      onPressed: () async {
                        final picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 80,
                        );
                        if (picked != null) {
                          setSheetState(() => coverPath = picked.path);
                        }
                      },
                      icon: const Icon(CupertinoIcons.photo, size: 16),
                      label: Text(
                        coverPath == null ? 'pick photo' : 'change photo',
                      ),
                    ),
                  ],
                ),
                if (coverPath != null && File(coverPath!).existsSync()) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(coverPath!),
                      height: 100,
                      width: double.infinity,
                      fit: BoxFit.cover,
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
                    final selected = val == selectedColor;
                    return GestureDetector(
                      onTap: () => setSheetState(() => selectedColor = val),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? c.textPrimary
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (titleCtrl.text.trim().isEmpty) return;
                      final journal = ctx.read<JournalProvider>();
                      final created = await journal.createAlbum(
                        title: titleCtrl.text.trim(),
                        description: descCtrl.text,
                        coverImagePath: coverPath,
                        color: selectedColor,
                      );
                      if (created != null && initialEntryId != null) {
                        await journal.addEntryToAlbum(
                          created.id,
                          initialEntryId,
                        );
                      }
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        DaeriToast.show(ctx, message: 'scrapbook album created');
                      }
                    },
                    child: const Text('create album'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  titleCtrl.dispose();
  descCtrl.dispose();
}

/// Overview screen of all themed Daet Scrapbook Albums.
class DaetAlbumsScreen extends StatelessWidget {
  const DaetAlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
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
            onPressed: () => _openCreateAlbumSheet(context),
          ),
        ],
      ),
      body: albums.isEmpty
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
                      onPressed: () => _openCreateAlbumSheet(context),
                      icon: const Icon(CupertinoIcons.add, size: 16),
                      label: const Text('create first album'),
                    ),
                  ],
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: context.adaptiveAspectRatio(0.84),
              ),
              itemCount: albums.length,
              itemBuilder: (ctx, i) {
                final album = albums[i];
                final entries = journal.entriesForAlbum(album.id);
                final accent = Color(album.color);
                final autoCover = album.coverImagePath ??
                    entries
                        .expand((e) => e.imagePaths)
                        .where((p) => p.isNotEmpty && File(p).existsSync())
                        .firstOrNull;
                final hasCover =
                    autoCover != null && File(autoCover).existsSync();

                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DaetAlbumDetailScreen(albumId: album.id),
                    ),
                  ),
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
                                  color: accent.withAlpha(c.isDark ? 55 : 85),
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
                                '${entries.length} ${entries.length == 1 ? 'memory' : 'memories'}',
                                style: AppTextStyles.caption,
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
    );
  }
}

/// Sequential scrapbook reader for a single [DaetAlbum].
class DaetAlbumDetailScreen extends StatelessWidget {
  const DaetAlbumDetailScreen({super.key, required this.albumId});

  final String albumId;

  Future<void> _openAddEntriesPicker(
    BuildContext context,
    DaetAlbum album,
  ) async {
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) {
        final journal = ctx.watch<JournalProvider>();
        final c = ctx.daeriColors;
        final allEntries = journal.entries
            .where((e) => !e.isLockedCapsule)
            .toList(growable: false);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.62,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: DaeriSheetHandle()),
                const SizedBox(height: 12),
                Text(
                  'pick daets for "${album.title}"',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                if (allEntries.isEmpty)
                  Text('no daets available yet', style: AppTextStyles.caption)
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: allEntries.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final entry = allEntries[i];
                        final selected =
                            journal.isEntryInAlbum(album.id, entry.id);
                        final dateStr = DateFormat(
                          'd MMM yyyy',
                        ).format(entry.createdAt).toLowerCase();
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            if (selected) {
                              await journal.removeEntryFromAlbum(
                                album.id,
                                entry.id,
                              );
                            } else {
                              await journal.addEntryToAlbum(album.id, entry.id);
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
                                      Text(
                                        entry.body,
                                        style: AppTextStyles.bodyMedium,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        dateStr,
                                        style: AppTextStyles.caption,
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

    final entries = journal.entriesForAlbum(album.id);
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          // Scrapbook Cover Header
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
                      Text(
                        '${entries.length} ${entries.length == 1 ? 'page' : 'pages'} · chronological scrapbook order',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (entries.isEmpty)
            DaeriCard(
              child: Column(
                children: [
                  Text(
                    'this scrapbook has no pages yet',
                    style: AppTextStyles.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'tap the + button above to add daets to "${album.title}"',
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _openAddEntriesPicker(context, album),
                    child: const Text('+ add daets'),
                  ),
                ],
              ),
            )
          else
            ...entries.asMap().entries.map((indexed) {
              final pageNum = indexed.key + 1;
              final entry = indexed.value;
              final dateLabel = DateFormat(
                'EEE, d MMM yyyy · HH:mm',
              ).format(entry.createdAt).toLowerCase();
              final validImages = entry.imagePaths
                  .where((p) => p.isNotEmpty && File(p).existsSync())
                  .toList();

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DaeriCard(
                  onTap: () => context.push('/tweet/${entry.id}'),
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
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(dateLabel, style: AppTextStyles.caption),
                          ),
                          GestureDetector(
                            onTap: () => journal.removeEntryFromAlbum(
                              album.id,
                              entry.id,
                            ),
                            child: Icon(
                              CupertinoIcons.xmark_circle,
                              size: 16,
                              color: c.textHint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        entry.body,
                        style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                      ),
                      if (validImages.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(validImages.first),
                            height: 170,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
