import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

enum _UploadedMediaFilter { all, photos, videos }

class _UploadedMediaItem {
  const _UploadedMediaItem({
    required this.path,
    required this.isVideo,
    required this.entryId,
    required this.createdAt,
  });

  final String path;
  final bool isVideo;
  final String entryId;
  final DateTime createdAt;
}

class UploadedMediaScreen extends StatefulWidget {
  const UploadedMediaScreen({super.key});

  @override
  State<UploadedMediaScreen> createState() => _UploadedMediaScreenState();
}

class _UploadedMediaScreenState extends State<UploadedMediaScreen> {
  _UploadedMediaFilter _filter = _UploadedMediaFilter.all;

  List<_UploadedMediaItem> _collectMedia(JournalProvider journal) {
    final items = <_UploadedMediaItem>[];
    for (final entry in journal.entries) {
      for (final img in entry.imagePaths) {
        if (File(img).existsSync()) {
          items.add(
            _UploadedMediaItem(
              path: img,
              isVideo: false,
              entryId: entry.id,
              createdAt: entry.createdAt,
            ),
          );
        }
      }
      for (final vid in entry.videoPaths) {
        if (File(vid).existsSync()) {
          items.add(
            _UploadedMediaItem(
              path: vid,
              isVideo: true,
              entryId: entry.id,
              createdAt: entry.createdAt,
            ),
          );
        }
      }
      for (final reply in journal.repliesFor(entry.id)) {
        for (final img in reply.imagePaths) {
          if (File(img).existsSync()) {
            items.add(
              _UploadedMediaItem(
                path: img,
                isVideo: false,
                entryId: entry.id,
                createdAt: reply.createdAt,
              ),
            );
          }
        }
        for (final vid in reply.videoPaths) {
          if (File(vid).existsSync()) {
            items.add(
              _UploadedMediaItem(
                path: vid,
                isVideo: true,
                entryId: entry.id,
                createdAt: reply.createdAt,
              ),
            );
          }
        }
      }
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final allItems = _collectMedia(journal);
    final filtered = switch (_filter) {
      _UploadedMediaFilter.all => allItems,
      _UploadedMediaFilter.photos => allItems.where((e) => !e.isVideo).toList(),
      _UploadedMediaFilter.videos => allItems.where((e) => e.isVideo).toList(),
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text('uploaded media (${filtered.length})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: _UploadedMediaFilter.values.map((f) {
                final selected = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.roseDark : AppColors.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? AppColors.roseDark : AppColors.divider,
                        ),
                      ),
                      child: Text(
                        f.name,
                        style: AppTextStyles.labelSmall.copyWith(
                          color:
                              selected ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: DaeriEmptyState(
                      emoji: '🖼️',
                      title: 'no uploaded media yet',
                      subtitle: 'photos and videos from your daets & replies will appear here.',
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return GestureDetector(
                        onTap: () {
                          if (item.isVideo) {
                            VideoAttachmentPlayer.openFullscreen(
                              context,
                              item.path,
                            );
                          } else {
                            final photoItems = filtered
                                .where((e) => !e.isVideo)
                                .map((e) => e.path)
                                .toList();
                            final photoIdx = photoItems.indexOf(item.path);
                            FullscreenImageViewer.show(
                              context,
                              imagePaths: photoItems,
                              initialIndex: photoIdx < 0 ? 0 : photoIdx,
                            );
                          }
                        },
                        onLongPress: () => context.push('/tweet/${item.entryId}'),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: item.isVideo
                              ? Container(
                                  color: const Color(0xFF2B2430),
                                  child: const Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        CupertinoIcons.play_circle_fill,
                                        color: Colors.white,
                                        size: 34,
                                      ),
                                      Positioned(
                                        bottom: 6,
                                        right: 6,
                                        child: Icon(
                                          CupertinoIcons.videocam_fill,
                                          color: Colors.white70,
                                          size: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Image.file(
                                  File(item.path),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    color: AppColors.divider,
                                    child: const Icon(
                                      CupertinoIcons.photo,
                                      color: AppColors.textHint,
                                    ),
                                  ),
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
