import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import 'daet_albums_screen.dart';
import 'daet_reply_card.dart';
import 'daet_share_card_sheet.dart';
import 'edit_reply_sheet.dart';

class TweetDetailScreen extends StatefulWidget {
  const TweetDetailScreen({super.key, required this.entryId});

  final String entryId;

  @override
  State<TweetDetailScreen> createState() => _TweetDetailScreenState();
}

class _TweetDetailScreenState extends State<TweetDetailScreen> {
  final _replyCtrl = TextEditingController();
  MediaAttachmentDraft _replyMedia = const MediaAttachmentDraft();
  bool _showReplyTools = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  void _wrapReplySelection(String prefix, String suffix, String placeholder) {
    wrapMarkdownSelection(_replyCtrl, prefix, suffix, placeholder);
  }

  Future<void> _copyEntryLink(String entryId) async {
    await Clipboard.setData(
      ClipboardData(text: DaetLinkParser.format(entryId)),
    );
    HapticFeedback.mediumImpact();
    if (mounted) {
      DaeriToast.show(context, message: 'daets link copied');
    }
  }

  void _openLinkedEntry(EntryModel? target) {
    if (target == null) return;
    if (target.isLockedCapsule) {
      DaeriToast.show(
        context,
        message:
            'time capsule sealed until ${DateFormat('MMM d, yyyy').format(target.unlockAt!).toLowerCase()}',
        type: DaeriToastType.info,
      );
      return;
    }
    context.push('/tweet/${target.id}');
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty && !_replyMedia.hasAny) return;
    await context.read<JournalProvider>().addReply(
      widget.entryId,
      text,
      imagePaths: List<String>.from(_replyMedia.imagePaths),
      videoPaths: List<String>.from(_replyMedia.videoPaths),
      voiceNotePath: _replyMedia.voiceNotePath,
      voiceNoteDurationMs: _replyMedia.voiceNoteDurationMs,
      songTitle: _replyMedia.song?.title,
      songArtist: _replyMedia.song?.artist,
      songArtworkUrl: _replyMedia.song?.artworkUrl,
      songPreviewUrl: _replyMedia.song?.previewUrl,
      songStartMs: _replyMedia.song?.startMs ?? 0,
      songEndMs: _replyMedia.song?.endMs,
      location: _replyMedia.location,
      weatherId: _replyMedia.weatherId,
    );
    _replyCtrl.clear();
    if (mounted) {
      setState(() {
        _replyMedia = const MediaAttachmentDraft();
        _showReplyTools = false;
      });
      DaeriToast.show(context, message: 'reply posted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();
    final entry = journal.getEntryById(widget.entryId);

    if (entry == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('entry')),
        body: const Center(child: Text('this note is no longer here.')),
      );
    }

    final mood = findMoodMeta(entry.moodId);
    final replies = journal.repliesFor(entry.id);
    final quotedEntry = entry.quotedEntryId != null
        ? journal.getEntryById(entry.quotedEntryId!)
        : null;
    final entryLinkedIds = DaetLinkParser.extractIds(entry.body)
        .where((id) => id != entry.quotedEntryId)
        .toList(growable: false);
    final displayEntryBody =
        entryLinkedIds.isNotEmpty || DaetLinkParser.hasLinks(entry.body)
        ? DaetLinkParser.stripLinks(entry.body)
        : entry.body;
    final validImages = entry.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();

    final c = context.daeriColors;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('daets'),
        actions: [
          if (settings.allowEditDaets && !entry.isLockedCapsule)
            IconButton(
              tooltip: 'edit daets',
              icon: const Icon(Icons.edit_rounded, size: 20),
              onPressed: () => context.push('/compose?editId=${entry.id}'),
            ),
          IconButton(
            tooltip: 'share daets card',
            icon: const Icon(CupertinoIcons.share, size: 20),
            onPressed: () => DaetShareCardSheet.show(
              context,
              entry: entry,
              displayName: settings.displayName,
              nickname: settings.nickname,
            ),
          ),
          IconButton(
            tooltip: 'add to scrapbook album',
            icon: const Icon(CupertinoIcons.book_fill, size: 20),
            onPressed: () => showAlbumPickerSheet(context, entry.id),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: AppColors.dustyRose,
              backgroundColor: c.cardBg,
              onRefresh: () async {
                await journal.loadEntries();
                if (mounted) setState(() {});
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Main Tweet Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: c.cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: c.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DaeriAvatar(
                              displayName: settings.displayName,
                              avatarImagePath: settings.avatarImagePath,
                              size: 48,
                              showBorder: true,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    settings.displayName,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    settings.nickname,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            if (mood != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: mood.color.withAlpha(95),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      mood.emoji,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      mood.label,
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: c.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (displayEntryBody.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          SelectionArea(
                            child: SimpleMarkdownText(
                              content: displayEntryBody,
                            ),
                          ),
                        ],
                        if (validImages.length == 1) ...[
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => FullscreenImageViewer.show(
                              context,
                              imagePaths: validImages,
                              initialIndex: 0,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Image.file(
                                File(validImages.first),
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ] else if (validImages.length > 1) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 210,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: validImages.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (_, idx) => GestureDetector(
                                onTap: () => FullscreenImageViewer.show(
                                  context,
                                  imagePaths: validImages,
                                  initialIndex: idx,
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.file(
                                    File(validImages[idx]),
                                    width: 210,
                                    height: 210,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (entry.voiceNotePath != null &&
                            File(entry.voiceNotePath!).existsSync()) ...[
                          const SizedBox(height: 12),
                          VoiceNotePlayer(
                            filePath: entry.voiceNotePath!,
                            durationMs: entry.voiceNoteDurationMs,
                          ),
                        ],
                        if (entry.songTitle != null &&
                            entry.songTitle!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          SongAttachmentCard(
                            title: entry.songTitle!,
                            artist: entry.songArtist ?? 'unknown artist',
                            artworkUrl: entry.songArtworkUrl,
                            previewUrl: entry.songPreviewUrl,
                            startMs: entry.songStartMs,
                            endMs: entry.songEndMs,
                          ),
                        ],
                        if (entry.location != null ||
                            (entry.weatherId != null &&
                                entry.weatherId!.isNotEmpty)) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (entry.location != null)
                                LocationBadgePill(
                                  location: entry.location!,
                                  showAddress: true,
                                  compact: false,
                                ),
                              if (entry.weatherId != null &&
                                  entry.weatherId!.isNotEmpty)
                                WeatherStampBadge(
                                  weatherId: entry.weatherId!,
                                  compact: false,
                                ),
                            ],
                          ),
                        ],
                        if (entry.quotedEntryId != null) ...[
                          const SizedBox(height: 12),
                          QuotedEntryPreview(
                            quotedEntry: quotedEntry,
                            displayName: settings.displayName,
                            nickname: settings.nickname,
                            avatarImagePath: settings.avatarImagePath,
                            onTap: quotedEntry != null
                                ? () => _openLinkedEntry(quotedEntry)
                                : null,
                          ),
                        ],
                        for (final linkedId in entryLinkedIds) ...[
                          const SizedBox(height: 10),
                          Builder(
                            builder: (_) {
                              final linked = journal.getEntryById(linkedId);
                              return QuotedEntryPreview(
                                quotedEntry: linked,
                                displayName: settings.displayName,
                                nickname: settings.nickname,
                                avatarImagePath: settings.avatarImagePath,
                                missingLabel:
                                    'linked daets is no longer available.',
                                onTap: linked != null
                                    ? () => _openLinkedEntry(linked)
                                    : null,
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          entry.isEdited
                              ? '${DateFormat('h:mm a · MMM d, yyyy').format(entry.createdAt).toLowerCase()} · edited'
                              : DateFormat('h:mm a · MMM d, yyyy')
                                    .format(entry.createdAt)
                                    .toLowerCase(),
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _DetailAction(
                              icon: Icons.chat_bubble_outline_rounded,
                              label: '${replies.length} replies',
                              active: false,
                              activeColor: AppColors.skyDark,
                              onTap: () {},
                            ),
                            _DetailAction(
                              icon: Icons.repeat_rounded,
                              label: entry.isRetweeted ? 'echoed' : 'echo',
                              active: entry.isRetweeted,
                              activeColor: AppColors.sageDark,
                              onTap: () => journal.toggleRetweet(entry.id),
                              onLongPress: () {
                                HapticFeedback.mediumImpact();
                                context.push('/compose?quoteId=${entry.id}');
                              },
                            ),
                            _DetailAction(
                              icon: entry.isSaved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              label: entry.isSaved ? 'saved' : 'save',
                              active: entry.isSaved,
                              activeColor: AppColors.lavenderDark,
                              onTap: () => journal.toggleSave(entry.id),
                              onLongPress: () => _copyEntryLink(entry.id),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Replies Header
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'replies (${replies.length})',
                      style: AppTextStyles.labelLarge,
                    ),
                  ),

                  if (replies.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: c.cardBg.withAlpha(180),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: c.divider),
                      ),
                      child: Text(
                        'no replies yet — add a follow-up thought below',
                        style: AppTextStyles.captionOf(context),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    ...replies.map(
                      (reply) => DaetReplyCard(
                        reply: reply,
                        displayName: settings.displayName,
                        nickname: settings.nickname,
                        avatarImagePath: settings.avatarImagePath,
                        resolveLinkedEntry: journal.getEntryById,
                        onOpenLinkedEntry: _openLinkedEntry,
                        onEdit: settings.allowEditDaets && !entry.isLockedCapsule
                            ? () => EditReplySheet.show(
                                context,
                                entryId: entry.id,
                                reply: reply,
                              )
                            : null,
                        onAddToAlbum: () => showAlbumPickerSheet(
                          context,
                          null,
                          replyId: reply.id,
                        ),
                        onDelete: () async {
                          final confirmed = await showDaeriConfirmDialog(
                            context,
                            title: 'delete this reply?',
                            message: 'this reply will be permanently removed.',
                          );
                          if (confirmed && context.mounted) {
                            await journal.deleteReply(entry.id, reply.id);
                            if (context.mounted) {
                              DaeriToast.show(
                                context,
                                message: 'reply deleted',
                                type: DaeriToastType.info,
                              );
                            }
                          }
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Bottom Reply Input Bar
          Container(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              MediaQuery.of(context).padding.bottom + 10,
            ),
            decoration: BoxDecoration(
              color: c.cardBg,
              border: Border(top: BorderSide(color: c.divider)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _replyCtrl,
                  builder: (_, val, _) {
                    final replyLinkedIds = DaetLinkParser.extractIds(val.text);
                    if (replyLinkedIds.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        children: [
                          for (final id in replyLinkedIds) ...[
                            QuotedEntryPreview(
                              quotedEntry: journal.getEntryById(id),
                              displayName: settings.displayName,
                              nickname: settings.nickname,
                              avatarImagePath: settings.avatarImagePath,
                              missingLabel:
                                  'linked daets is no longer available.',
                              onRemove: () {
                                final cleaned = DaetLinkParser.removeLink(
                                  _replyCtrl.text,
                                  id,
                                );
                                _replyCtrl.value = TextEditingValue(
                                  text: cleaned,
                                  selection: TextSelection.collapsed(
                                    offset: cleaned.length,
                                  ),
                                );
                              },
                            ),
                            if (id != replyLinkedIds.last)
                              const SizedBox(height: 6),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                if (_replyMedia.hasAny) ...[
                  MediaAttachmentPreviewList(
                    draft: _replyMedia,
                    onChanged: (next) => setState(() => _replyMedia = next),
                  ),
                ],
                if (_showReplyTools) ...[
                  MediaAttachmentToolbar(
                    draft: _replyMedia,
                    compact: true,
                    onChanged: (next) => setState(() => _replyMedia = next),
                    onWrapMarkdown: _wrapReplySelection,
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () =>
                          setState(() => _showReplyTools = !_showReplyTools),
                      tooltip: _showReplyTools ? 'hide tools' : 'attach media',
                      style: IconButton.styleFrom(
                        backgroundColor: _showReplyTools
                            ? AppColors.dustyRose.withAlpha(c.isDark ? 90 : 120)
                            : c.surfaceAlt,
                        foregroundColor: _showReplyTools
                            ? c.roseText
                            : c.textSecondary,
                      ),
                      icon: Icon(
                        _showReplyTools
                            ? CupertinoIcons.xmark
                            : CupertinoIcons.add,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: TextField(
                        controller: _replyCtrl,
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        minLines: 1,
                        maxLines: 5,
                        style: AppTextStyles.daetBody,
                        decoration: InputDecoration(
                          hintText: 'write a reply to your daets...',
                          hintStyle: AppTextStyles.daetBody.copyWith(
                            color: c.textHint,
                            fontWeight: FontWeight.w600,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sendReply,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.roseDark,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(
                        CupertinoIcons.paperplane_fill,
                        size: 17,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailAction extends StatelessWidget {
  const _DetailAction({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? activeColor : context.daeriColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: active ? activeColor : context.daeriColors.textSecondary,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
