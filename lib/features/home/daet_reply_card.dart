import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/models.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

/// Displays a single [EntryReply] card inside [TweetDetailScreen].
class DaetReplyCard extends StatelessWidget {
  const DaetReplyCard({
    super.key,
    required this.reply,
    required this.displayName,
    required this.nickname,
    required this.avatarImagePath,
    required this.resolveLinkedEntry,
    required this.onOpenLinkedEntry,
    required this.onAddToAlbum,
    required this.onDelete,
    this.onEdit,
  });

  final EntryReply reply;
  final String displayName;
  final String nickname;
  final String avatarImagePath;
  final EntryModel? Function(String id) resolveLinkedEntry;
  final ValueChanged<EntryModel?> onOpenLinkedEntry;
  final VoidCallback onAddToAlbum;
  final VoidCallback onDelete;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final replyImages = reply.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();
    final replyLinkedIds = DaetLinkParser.extractIds(reply.body);
    final replyDisplayBody = replyLinkedIds.isNotEmpty
        ? DaetLinkParser.stripLinks(reply.body)
        : reply.body;
    final timeLabel = reply.isEdited
        ? '${formatRelativeTime(reply.createdAt)} · edited'
        : formatRelativeTime(reply.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DaeriAvatar(
            displayName: displayName,
            avatarImagePath: avatarImagePath,
            size: 34,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      displayName,
                      style: AppTextStyles.labelLarge.copyWith(fontSize: 13),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        timeLabel,
                        style: AppTextStyles.caption,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onEdit != null)
                      InkWell(
                        onTap: onEdit,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            Icons.edit_rounded,
                            size: 15,
                            color: c.textHint,
                          ),
                        ),
                      ),
                    InkWell(
                      onTap: onAddToAlbum,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Icon(
                          CupertinoIcons.book,
                          size: 15,
                          color: c.textHint,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: onDelete,
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 15,
                        color: c.textHint,
                      ),
                    ),
                  ],
                ),
                if (replyDisplayBody.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectionArea(
                    child: SimpleMarkdownText(content: replyDisplayBody),
                  ),
                ],
                for (final linkedId in replyLinkedIds) ...[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (_) {
                      final linked = resolveLinkedEntry(linkedId);
                      return QuotedEntryPreview(
                        quotedEntry: linked,
                        displayName: displayName,
                        nickname: nickname,
                        avatarImagePath: avatarImagePath,
                        missingLabel: 'linked daets is no longer available.',
                        onTap: linked != null
                            ? () => onOpenLinkedEntry(linked)
                            : null,
                      );
                    },
                  ),
                ],
                if (replyImages.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 110,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: replyImages.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) => GestureDetector(
                        onTap: () => FullscreenImageViewer.show(
                          context,
                          imagePaths: replyImages,
                          initialIndex: idx,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(replyImages[idx]),
                            width: 110,
                            height: 110,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (reply.videoPaths.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  VideoAttachmentPlayer(
                    videoPath: reply.videoPaths.first,
                    height: 165,
                  ),
                ],
                if (reply.voiceNotePath != null &&
                    File(reply.voiceNotePath!).existsSync()) ...[
                  const SizedBox(height: 8),
                  VoiceNotePlayer(
                    filePath: reply.voiceNotePath!,
                    durationMs: reply.voiceNoteDurationMs,
                  ),
                ],
                if (reply.songTitle != null &&
                    reply.songTitle!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SongAttachmentCard(
                    title: reply.songTitle!,
                    artist: reply.songArtist ?? 'unknown artist',
                    artworkUrl: reply.songArtworkUrl,
                    previewUrl: reply.songPreviewUrl,
                    startMs: reply.songStartMs,
                    endMs: reply.songEndMs,
                  ),
                ],
                if (reply.location != null ||
                    (reply.weatherId != null &&
                        reply.weatherId!.isNotEmpty)) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (reply.location != null)
                        LocationBadgePill(
                          location: reply.location!,
                          showAddress: true,
                        ),
                      if (reply.weatherId != null &&
                          reply.weatherId!.isNotEmpty)
                        WeatherStampBadge(weatherId: reply.weatherId!),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
