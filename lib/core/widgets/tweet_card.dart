import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/daet_link_parser.dart';
import '../utils/time_formatter.dart';
import 'fullscreen_image_viewer.dart';
import 'location_weather_widgets.dart';
import 'song_attachment_card.dart';
import 'video_attachment_player.dart';
import 'voice_note_player.dart';
import 'simple_markdown.dart';

class MoodMeta {
  final String id;
  final String emoji;
  final String label;
  final Color color;

  const MoodMeta({
    required this.id,
    required this.emoji,
    required this.label,
    required this.color,
  });
}

const kMoodOptions = [
  MoodMeta(id: 'cozy', emoji: '🫶', label: 'cozy', color: AppColors.moodCozy),
  MoodMeta(id: 'soft', emoji: '🌸', label: 'soft', color: AppColors.moodSoft),
  MoodMeta(id: 'happy', emoji: '✨', label: 'happy', color: AppColors.moodHappy),
  MoodMeta(
    id: 'focused',
    emoji: '🎯',
    label: 'focused',
    color: AppColors.moodFocused,
  ),
  MoodMeta(
    id: 'anxious',
    emoji: '🌀',
    label: 'anxious',
    color: AppColors.moodAnxious,
  ),
  MoodMeta(
    id: 'burnt_out',
    emoji: '🔥',
    label: 'burnt out',
    color: AppColors.moodBurntOut,
  ),
  MoodMeta(
    id: 'overwhelmed',
    emoji: '🌊',
    label: 'overwhelmed',
    color: AppColors.moodOverwhelm,
  ),
  MoodMeta(id: 'sad', emoji: '🌧️', label: 'blue', color: AppColors.moodSad),
];

MoodMeta? findMoodMeta(String? moodId) {
  if (moodId == null) return null;
  for (final m in kMoodOptions) {
    if (m.id == moodId) return m;
  }
  return null;
}

class TweetCard extends StatelessWidget {
  const TweetCard({
    super.key,
    required this.entry,
    required this.displayName,
    required this.nickname,
    required this.avatarEmoji,
    this.avatarImagePath = '',
    this.replyCount = 0,
    this.quotedEntry,
    this.onTapQuoted,
    this.onTap,
    required this.onReply,
    required this.onRetweet,
    this.onQuoteEcho,
    required this.onSave,
    this.onCopyLink,
    this.resolveLinkedEntry,
    this.onTapLinkedEntry,
    this.onPin,
    this.onEdit,
    this.onDelete,
    this.onHashtagTap,
    this.onLocationTap,
  });

  final EntryModel entry;
  final String displayName;
  final String nickname;
  final String avatarEmoji;
  final String avatarImagePath;
  final int replyCount;
  final EntryModel? quotedEntry;
  final VoidCallback? onTapQuoted;
  final ValueChanged<String>? onHashtagTap;
  final ValueChanged<LocationAttachment>? onLocationTap;
  final VoidCallback? onTap;
  final VoidCallback onReply;
  final VoidCallback onRetweet;
  final VoidCallback? onQuoteEcho;
  final VoidCallback onSave;
  final VoidCallback? onCopyLink;
  final EntryModel? Function(String id)? resolveLinkedEntry;
  final ValueChanged<String>? onTapLinkedEntry;
  final VoidCallback? onPin;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final mood = findMoodMeta(entry.moodId);
    final hasAvatarFile =
        avatarImagePath.isNotEmpty && File(avatarImagePath).existsSync();
    final validImages = entry.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();
    final linkedIds = DaetLinkParser.extractIds(entry.body)
        .where((id) => id != entry.quotedEntryId)
        .toList(growable: false);
    final displayBody =
        linkedIds.isNotEmpty || DaetLinkParser.hasLinks(entry.body)
        ? DaetLinkParser.stripLinks(entry.body)
        : entry.body;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: AppColors.dustyRose.withAlpha(45),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: entry.isPinned
                  ? AppColors.roseDark.withAlpha(170)
                  : entry.isRetweeted
                  ? AppColors.sage.withAlpha(180)
                  : c.divider,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(c.isDark ? 35 : 10),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (entry.isPinned) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 44, bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.push_pin_rounded,
                        size: 13,
                        color: AppColors.roseDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'pinned',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.roseDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (entry.isRetweeted) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 44, bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.repeat_rounded,
                        size: 14,
                        color: AppColors.sageDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'echoed',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.sageDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Avatar with tiny mood status bubble on corner
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [AppColors.dustyRose, AppColors.lavender],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: AppColors.dustyRose,
                            width: 1.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasAvatarFile
                            ? Image.file(
                                File(avatarImagePath),
                                fit: BoxFit.cover,
                              )
                            : Center(
                                child: Text(
                                  (displayName.isEmpty ? 'D' : displayName[0])
                                      .toUpperCase(),
                                  style: AppTextStyles.titleMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                      ),
                      if (mood != null)
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              color: c.cardBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: mood.color, width: 1.4),
                            ),
                            child: Center(
                              child: Text(
                                mood.emoji,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),

                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                children: [
                                  Text(
                                    displayName,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    nickname,
                                    style: AppTextStyles.caption.copyWith(
                                      color: c.textHint,
                                    ),
                                  ),
                                  Text(
                                    entry.isEdited
                                        ? '· ${formatRelativeTime(entry.createdAt)} · edited'
                                        : '· ${formatRelativeTime(entry.createdAt)}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: c.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (onEdit != null && !entry.isLockedCapsule)
                              InkWell(
                                onTap: onEdit,
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 16,
                                    color: c.textHint,
                                  ),
                                ),
                              ),
                            if (onPin != null)
                              InkWell(
                                onTap: onPin,
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    entry.isPinned
                                        ? Icons.push_pin_rounded
                                        : Icons.push_pin_outlined,
                                    size: 16,
                                    color: entry.isPinned
                                        ? AppColors.roseDark
                                        : c.textHint,
                                  ),
                                ),
                              ),
                            if (onDelete != null)
                              InkWell(
                                onTap: onDelete,
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: c.textHint,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 5),
                        if (entry.isLockedCapsule) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.lavender.withAlpha(
                                    c.isDark ? 55 : 95,
                                  ),
                                  AppColors.dustyRose.withAlpha(
                                    c.isDark ? 45 : 85,
                                  ),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.lavenderDark.withAlpha(140),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: c.cardBg.withAlpha(220),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.lock_fill,
                                    size: 16,
                                    color: AppColors.lavenderDark,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'sealed time capsule',
                                        style: AppTextStyles.labelLarge
                                            .copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'opens ${DateFormat('MMM d, yyyy').format(entry.unlockAt!).toLowerCase()} · ${entry.unlockAt!.difference(DateTime.now()).inDays + 1}d left',
                                        style: AppTextStyles.caption.copyWith(
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          if (entry.isTimeCapsule) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.lock_open_fill,
                                    size: 12,
                                    color: AppColors.lavenderDark,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'unsealed time capsule',
                                    style: AppTextStyles.caption.copyWith(
                                      color: c.lavenderText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (displayBody.isNotEmpty)
                            SimpleMarkdownText(
                              content: displayBody,
                              onHashtagTap: onHashtagTap,
                            ),

                          if (validImages.length == 1) ...[
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () => FullscreenImageViewer.show(
                                context,
                                imagePaths: validImages,
                                initialIndex: 0,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxHeight: 240,
                                  ),
                                  child: Image.file(
                                    File(validImages.first),
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ] else if (validImages.length > 1) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 185,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: validImages.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 8),
                                itemBuilder: (_, idx) => GestureDetector(
                                  onTap: () => FullscreenImageViewer.show(
                                    context,
                                    imagePaths: validImages,
                                    initialIndex: idx,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.file(
                                      File(validImages[idx]),
                                      width: 185,
                                      height: 185,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          if (entry.videoPaths.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            VideoAttachmentPlayer(
                              videoPath: entry.videoPaths.first,
                              height: 200,
                            ),
                          ],

                          if (entry.voiceNotePath != null &&
                              File(entry.voiceNotePath!).existsSync()) ...[
                            const SizedBox(height: 8),
                            VoiceNotePlayer(
                              filePath: entry.voiceNotePath!,
                              durationMs: entry.voiceNoteDurationMs,
                            ),
                          ],

                          if (entry.songTitle != null &&
                              entry.songTitle!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            SongAttachmentCard(
                              title: entry.songTitle!,
                              artist: entry.songArtist ?? 'unknown artist',
                              artworkUrl: entry.songArtworkUrl,
                              previewUrl: entry.songPreviewUrl,
                              startMs: entry.songStartMs,
                              endMs: entry.songEndMs,
                            ),
                          ],

                          if (entry.quotedEntryId != null) ...[
                            const SizedBox(height: 8),
                            QuotedEntryPreview(
                              quotedEntry: quotedEntry,
                              displayName: displayName,
                              nickname: nickname,
                              avatarImagePath: avatarImagePath,
                              onTap: onTapQuoted,
                            ),
                          ],
                          for (final linkedId in linkedIds) ...[
                            const SizedBox(height: 8),
                            Builder(
                              builder: (_) {
                                final linked = resolveLinkedEntry?.call(
                                  linkedId,
                                );
                                return QuotedEntryPreview(
                                  quotedEntry: linked,
                                  displayName: displayName,
                                  nickname: nickname,
                                  avatarImagePath: avatarImagePath,
                                  missingLabel:
                                      'linked daets is no longer available.',
                                  onTap:
                                      onTapLinkedEntry != null && linked != null
                                      ? () => onTapLinkedEntry!(linkedId)
                                      : null,
                                );
                              },
                            ),
                          ],
                          if (entry.location != null ||
                              (entry.weatherId != null &&
                                  entry.weatherId!.isNotEmpty)) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (entry.location != null)
                                  LocationBadgePill(
                                    location: entry.location!,
                                    onTap: onLocationTap != null
                                        ? () => onLocationTap!(entry.location!)
                                        : null,
                                  ),
                                if (entry.weatherId != null &&
                                    entry.weatherId!.isNotEmpty)
                                  WeatherStampBadge(
                                    weatherId: entry.weatherId!,
                                  ),
                              ],
                            ),
                          ],
                        ],

                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        const SizedBox(height: 6),

                        // Action Row: Reply, Echo, Save
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _AnimatedActionChip(
                              icon: Icons.chat_bubble_outline_rounded,
                              label: replyCount > 0 ? '$replyCount' : 'reply',
                              isActive: replyCount > 0,
                              activeColor: AppColors.skyDark,
                              onTap: onReply,
                            ),
                            _AnimatedActionChip(
                              icon: Icons.repeat_rounded,
                              label: entry.isRetweeted ? 'echoed' : 'echo',
                              isActive: entry.isRetweeted,
                              activeColor: AppColors.sageDark,
                              onTap: onRetweet,
                              onLongPress: onQuoteEcho,
                            ),
                            _AnimatedActionChip(
                              icon: entry.isSaved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              label: entry.isSaved ? 'saved' : 'save',
                              isActive: entry.isSaved,
                              activeColor: AppColors.lavenderDark,
                              onTap: onSave,
                              onLongPress: onCopyLink,
                            ),
                          ],
                        ),
                      ],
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

/// Compact embedded preview of a quoted daets.
class _AnimatedActionChip extends StatefulWidget {
  const _AnimatedActionChip({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  State<_AnimatedActionChip> createState() => _AnimatedActionChipState();
}

class _AnimatedActionChipState extends State<_AnimatedActionChip> {
  double _scale = 1.0;

  void _handleTap() {
    setState(() => _scale = 0.84);
    Future.delayed(const Duration(milliseconds: 110), () {
      if (mounted) setState(() => _scale = 1.0);
    });
    widget.onTap();
  }

  void _handleLongPress() {
    if (widget.onLongPress == null) return;
    HapticFeedback.mediumImpact();
    setState(() => _scale = 0.84);
    Future.delayed(const Duration(milliseconds: 110), () {
      if (mounted) setState(() => _scale = 1.0);
    });
    widget.onLongPress!();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      onLongPress: widget.onLongPress != null ? _handleLongPress : null,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.isActive
                ? widget.activeColor.withAlpha(32)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 18,
                color: widget.isActive
                    ? widget.activeColor
                    : context.daeriColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: widget.isActive
                      ? widget.activeColor
                      : context.daeriColors.textSecondary,
                  fontWeight: widget.isActive
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact embedded preview of a quoted daets.
class QuotedEntryPreview extends StatelessWidget {
  const QuotedEntryPreview({
    super.key,
    required this.quotedEntry,
    required this.displayName,
    required this.nickname,
    this.avatarImagePath = '',
    this.onTap,
    this.onRemove,
    this.missingLabel = 'quoted daets is no longer available.',
  });

  final EntryModel? quotedEntry;
  final String displayName;
  final String nickname;
  final String avatarImagePath;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    if (quotedEntry == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                missingLabel,
                style: AppTextStyles.captionOf(context)
                    .copyWith(fontStyle: FontStyle.italic),
              ),
            ),
            if (onRemove != null)
              GestureDetector(
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: 16,
                    color: c.textHint,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final entry = quotedEntry!;
    final hasAvatarFile =
        avatarImagePath.isNotEmpty && File(avatarImagePath).existsSync();
    final validImages = entry.isLockedCapsule
        ? const <String>[]
        : entry.imagePaths
              .where((p) => p.isNotEmpty && File(p).existsSync())
              .toList();
    final previewText = entry.isLockedCapsule
        ? 'sealed time capsule · opens ${DateFormat('MMM d, yyyy').format(entry.unlockAt!).toLowerCase()}'
        : DaetLinkParser.stripLinks(entry.body);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.isDark ? c.surfaceAlt : c.scaffoldBg.withAlpha(180),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppColors.dustyRose, AppColors.lavender],
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: hasAvatarFile
                        ? Image.file(File(avatarImagePath), fit: BoxFit.cover)
                        : Center(
                            child: Text(
                              (displayName.isEmpty ? 'D' : displayName[0])
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      displayName,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontWeight: FontWeight.w800,
                        color: c.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      nickname,
                      style: AppTextStyles.caption.copyWith(
                        color: c.textHint,
                        fontSize: 11,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onRemove != null) ...[
                    const Spacer(),
                    GestureDetector(
                      onTap: onRemove,
                      child: Icon(
                        CupertinoIcons.xmark_circle_fill,
                        size: 16,
                        color: c.textHint,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entry.isLockedCapsule) ...[
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 6),
                      child: Icon(
                        CupertinoIcons.lock_fill,
                        size: 12,
                        color: AppColors.lavenderDark,
                      ),
                    ),
                  ],
                  Expanded(
                    child: Text(
                      previewText.isEmpty ? '(media attachment)' : previewText,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontSize: 13,
                        color: entry.isLockedCapsule
                            ? c.textSecondary
                            : c.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              if (validImages.isNotEmpty) ...[
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.file(
                    File(validImages.first),
                    height: 90,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
