import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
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
  MoodMeta(id: 'cozy', emoji: '🫶', label: 'Cozy', color: AppColors.moodCozy),
  MoodMeta(id: 'soft', emoji: '🌸', label: 'Soft', color: AppColors.moodSoft),
  MoodMeta(id: 'happy', emoji: '✨', label: 'Happy', color: AppColors.moodHappy),
  MoodMeta(id: 'focused', emoji: '🎯', label: 'Focused', color: AppColors.moodFocused),
  MoodMeta(id: 'anxious', emoji: '🌀', label: 'Anxious', color: AppColors.moodAnxious),
  MoodMeta(id: 'burnt_out', emoji: '🔥', label: 'Burnt out', color: AppColors.moodBurntOut),
  MoodMeta(id: 'overwhelmed', emoji: '🌊', label: 'Overwhelmed', color: AppColors.moodOverwhelm),
  MoodMeta(id: 'sad', emoji: '🌧️', label: 'Blue', color: AppColors.moodSad),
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
    this.onTap,
    required this.onReply,
    required this.onRetweet,
    required this.onSave,
    this.onDelete,
  });

  final EntryModel entry;
  final String displayName;
  final String nickname;
  final String avatarEmoji;
  final String avatarImagePath;
  final int replyCount;
  final VoidCallback? onTap;
  final VoidCallback onReply;
  final VoidCallback onRetweet;
  final VoidCallback onSave;
  final VoidCallback? onDelete;

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return DateFormat('MMM d').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final mood = findMoodMeta(entry.moodId);
    final hasAvatarFile =
        avatarImagePath.isNotEmpty && File(avatarImagePath).existsSync();
    final validImages = entry.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: AppColors.dustyRose.withAlpha(45),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: entry.isRetweeted
                  ? AppColors.sage.withAlpha(180)
                  : AppColors.divider,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withAlpha(10),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (entry.isRetweeted) ...[
                Padding(
                  padding: const EdgeInsets.only(left: 44, bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        CupertinoIcons.repeat,
                        size: 14,
                        color: AppColors.sageDark,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Echoed to top',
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
                          border:
                              Border.all(color: AppColors.dustyRose, width: 1.5),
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
                              color: AppColors.cardBg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: mood.color,
                                width: 1.4,
                              ),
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
                  const SizedBox(width: 12),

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
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                  Text(
                                    '· ${_formatTime(entry.createdAt)}',
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (onDelete != null)
                              InkWell(
                                onTap: onDelete,
                                borderRadius: BorderRadius.circular(12),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    CupertinoIcons.trash,
                                    size: 16,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              ),
                          ],
                        ),

                        const SizedBox(height: 6),
                        SimpleMarkdownText(content: entry.body),

                        if (validImages.length == 1) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 240),
                              child: Image.file(
                                File(validImages.first),
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ] else if (validImages.length > 1) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 185,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: validImages.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) => ClipRRect(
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
                        ],

                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 8),

                        // Action Row: Reply, Echo, Save
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _AnimatedActionChip(
                              icon: CupertinoIcons.chat_bubble,
                              label: replyCount > 0 ? '$replyCount' : 'Reply',
                              isActive: replyCount > 0,
                              activeColor: AppColors.skyDark,
                              onTap: onReply,
                            ),
                            _AnimatedActionChip(
                              icon: CupertinoIcons.repeat,
                              label: entry.isRetweeted ? 'Echoed' : 'Echo',
                              isActive: entry.isRetweeted,
                              activeColor: AppColors.sageDark,
                              onTap: onRetweet,
                            ),
                            _AnimatedActionChip(
                              icon: entry.isSaved
                                  ? CupertinoIcons.bookmark_fill
                                  : CupertinoIcons.bookmark,
                              label: entry.isSaved ? 'Saved' : 'Save',
                              isActive: entry.isSaved,
                              activeColor: AppColors.lavenderDark,
                              onTap: onSave,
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

class _AnimatedActionChip extends StatefulWidget {
  const _AnimatedActionChip({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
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
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: widget.isActive
                      ? widget.activeColor
                      : AppColors.textSecondary,
                  fontWeight:
                      widget.isActive ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
