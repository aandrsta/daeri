import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import '../compose/song_picker_sheet.dart';

/// Modal bottom sheet for editing an existing [EntryReply] when
/// [SettingsProvider.allowEditDaets] is enabled.
class EditReplySheet extends StatefulWidget {
  const EditReplySheet({
    super.key,
    required this.entryId,
    required this.reply,
  });

  final String entryId;
  final EntryReply reply;

  static Future<bool?> show(
    BuildContext context, {
    required String entryId,
    required EntryReply reply,
  }) {
    return showDaeriBottomSheet<bool>(
      context,
      isScrollControlled: true,
      builder: (_) => EditReplySheet(entryId: entryId, reply: reply),
    );
  }

  @override
  State<EditReplySheet> createState() => _EditReplySheetState();
}

class _EditReplySheetState extends State<EditReplySheet> {
  late final TextEditingController _ctrl;
  late MediaAttachmentDraft _media;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final r = widget.reply;
    _ctrl = TextEditingController(text: r.body);
    _ctrl.selection = TextSelection.collapsed(offset: r.body.length);
    final hasSong = r.songTitle != null && r.songTitle!.trim().isNotEmpty;
    _media = MediaAttachmentDraft(
      imagePaths: List<String>.from(r.imagePaths),
      videoPaths: List<String>.from(r.videoPaths),
      voiceNotePath: r.voiceNotePath,
      voiceNoteDurationMs: r.voiceNoteDurationMs,
      song: hasSong
          ? SongSelection(
              title: r.songTitle!,
              artist: r.songArtist ?? 'unknown artist',
              artworkUrl: r.songArtworkUrl,
              previewUrl: r.songPreviewUrl,
              startMs: r.songStartMs,
              endMs: r.songEndMs,
            )
          : null,
      location: r.location,
      weatherId: r.weatherId,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _hasChanges(String trimmedBody) {
    final orig = widget.reply;
    if (trimmedBody != orig.body) return true;
    if (!_listEquals(_media.imagePaths, orig.imagePaths)) return true;
    if (!_listEquals(_media.videoPaths, orig.videoPaths)) return true;
    if (_media.voiceNotePath != orig.voiceNotePath ||
        _media.voiceNoteDurationMs != orig.voiceNoteDurationMs) {
      return true;
    }
    if (_media.song?.title != orig.songTitle ||
        _media.song?.artist != orig.songArtist ||
        _media.song?.artworkUrl != orig.songArtworkUrl ||
        _media.song?.previewUrl != orig.songPreviewUrl ||
        (_media.song?.startMs ?? 0) != orig.songStartMs ||
        _media.song?.endMs != orig.songEndMs) {
      return true;
    }
    if (_media.location != orig.location) return true;
    if (_media.weatherId != orig.weatherId) return true;
    return false;
  }

  Future<void> _save() async {
    if (_saving) return;
    final trimmed = _ctrl.text.trim();
    if (trimmed.isEmpty && !_media.hasAny) {
      DaeriToast.show(
        context,
        message: 'reply cannot be empty',
        type: DaeriToastType.info,
      );
      return;
    }
    if (!_hasChanges(trimmed)) {
      Navigator.of(context).pop(false);
      return;
    }

    setState(() => _saving = true);
    final updated = await context.read<JournalProvider>().updateReply(
      widget.entryId,
      widget.reply.id,
      body: trimmed,
      imagePaths: List<String>.from(_media.imagePaths),
      videoPaths: List<String>.from(_media.videoPaths),
      voiceNotePath: _media.voiceNotePath,
      voiceNoteDurationMs: _media.voiceNoteDurationMs,
      songTitle: _media.song?.title,
      songArtist: _media.song?.artist,
      songArtworkUrl: _media.song?.artworkUrl,
      songPreviewUrl: _media.song?.previewUrl,
      songStartMs: _media.song?.startMs ?? 0,
      songEndMs: _media.song?.endMs,
      location: _media.location,
      weatherId: _media.weatherId,
    );
    if (!mounted) return;
    if (updated == null) {
      setState(() => _saving = false);
      DaeriToast.show(
        context,
        message: 'could not update reply',
        type: DaeriToastType.error,
      );
      return;
    }
    DaeriToast.show(context, message: 'reply updated');
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 10, 18, bottomInset + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'edit reply',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('cancel'),
                ),
                const SizedBox(width: 6),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.roseDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('save'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              autofocus: true,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 2,
              maxLines: 7,
              style: AppTextStyles.daetBodyOf(context),
              decoration: InputDecoration(
                hintText: 'update your reply...',
                hintStyle: AppTextStyles.daetBodyOf(context).copyWith(
                  color: c.textHint,
                  fontWeight: FontWeight.w600,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _ctrl,
              builder: (_, val, _) {
                final linkedIds = DaetLinkParser.extractIds(val.text);
                if (linkedIds.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    children: [
                      for (final id in linkedIds) ...[
                        QuotedEntryPreview(
                          quotedEntry: journal.getEntryById(id),
                          displayName: settings.displayName,
                          nickname: settings.nickname,
                          avatarImagePath: settings.avatarImagePath,
                          missingLabel: 'linked daets is no longer available.',
                          onRemove: () {
                            final cleaned = DaetLinkParser.removeLink(
                              _ctrl.text,
                              id,
                            );
                            _ctrl.value = TextEditingValue(
                              text: cleaned,
                              selection: TextSelection.collapsed(
                                offset: cleaned.length,
                              ),
                            );
                          },
                        ),
                        if (id != linkedIds.last) const SizedBox(height: 6),
                      ],
                    ],
                  ),
                );
              },
            ),
            if (_media.hasAny) ...[
              const SizedBox(height: 10),
              MediaAttachmentPreviewList(
                draft: _media,
                onChanged: (next) => setState(() => _media = next),
              ),
            ],
            const SizedBox(height: 10),
            MediaAttachmentToolbar(
              draft: _media,
              compact: true,
              onChanged: (next) => setState(() => _media = next),
              onWrapMarkdown: (prefix, suffix, placeholder) =>
                  wrapMarkdownSelection(_ctrl, prefix, suffix, placeholder),
            ),
          ],
        ),
      ),
    );
  }
}
