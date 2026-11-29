import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';

class TweetDetailScreen extends StatefulWidget {
  const TweetDetailScreen({super.key, required this.entryId});

  final String entryId;

  @override
  State<TweetDetailScreen> createState() => _TweetDetailScreenState();
}

class _TweetDetailScreenState extends State<TweetDetailScreen> {
  final _replyCtrl = TextEditingController();

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty) return;
    await context.read<JournalProvider>().addReply(widget.entryId, text);
    _replyCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final settings = context.watch<SettingsProvider>();
    final entry = journal.getEntryById(widget.entryId);

    if (entry == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entry')),
        body: const Center(child: Text('This note is no longer here.')),
      );
    }

    final mood = findMoodMeta(entry.moodId);
    final replies = journal.repliesFor(entry.id);
    final hasAvatarFile = settings.avatarImagePath.isNotEmpty &&
        File(settings.avatarImagePath).existsSync();
    final validImages = entry.imagePaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Thought'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                // Main Tweet Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.dustyRose,
                                  AppColors.lavender,
                                ],
                              ),
                              border: Border.all(
                                color: AppColors.dustyRose,
                                width: 1.5,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasAvatarFile
                                ? Image.file(
                                    File(settings.avatarImagePath),
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: Text(
                                      (settings.displayName.isEmpty
                                              ? 'D'
                                              : settings.displayName[0])
                                          .toUpperCase(),
                                      style: AppTextStyles.titleMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  settings.displayName,
                                  style: AppTextStyles.titleMedium.copyWith(
                                    fontWeight: FontWeight.w800,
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
                              child: Text(
                                '${mood.emoji} ${mood.label}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SimpleMarkdownText(content: entry.body),
                      if (validImages.length == 1) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.file(
                            File(validImages.first),
                            width: double.infinity,
                            fit: BoxFit.cover,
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
                            itemBuilder: (_, idx) => ClipRRect(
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
                      ],
                      const SizedBox(height: 14),
                      Text(
                        DateFormat('h:mm a · MMM d, yyyy')
                            .format(entry.createdAt),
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
                            label: '${replies.length} Replies',
                            active: false,
                            activeColor: AppColors.skyDark,
                            onTap: () {},
                          ),
                          _DetailAction(
                            icon: Icons.repeat_rounded,
                            label: entry.isRetweeted ? 'Echoed' : 'Echo',
                            active: entry.isRetweeted,
                            activeColor: AppColors.sageDark,
                            onTap: () => journal.toggleRetweet(entry.id),
                          ),
                          _DetailAction(
                            icon: entry.isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            label: entry.isSaved ? 'Saved' : 'Save',
                            active: entry.isSaved,
                            activeColor: AppColors.lavenderDark,
                            onTap: () => journal.toggleSave(entry.id),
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
                    'Replies (${replies.length})',
                    style: AppTextStyles.labelLarge,
                  ),
                ),

                if (replies.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg.withAlpha(180),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      'No replies yet — add a follow-up thought below ✨',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  ...replies.map(
                    (reply) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.dustyRose,
                                  AppColors.lavender,
                                ],
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasAvatarFile
                                ? Image.file(
                                    File(settings.avatarImagePath),
                                    fit: BoxFit.cover,
                                  )
                                : Center(
                                    child: Text(
                                      (settings.displayName.isEmpty
                                              ? 'D'
                                              : settings.displayName[0])
                                          .toUpperCase(),
                                      style: AppTextStyles.labelLarge.copyWith(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      settings.displayName,
                                      style: AppTextStyles.labelLarge.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      DateFormat('MMM d, HH:mm')
                                          .format(reply.createdAt),
                                      style: AppTextStyles.caption,
                                    ),
                                    const Spacer(),
                                    InkWell(
                                      onTap: () => journal.deleteReply(
                                          entry.id, reply.id),
                                      child: const Icon(
                                        CupertinoIcons.xmark,
                                        size: 15,
                                        color: AppColors.textHint,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  reply.body,
                                  style: AppTextStyles.bodyLarge.copyWith(
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Bottom Reply Input Bar
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              12,
              MediaQuery.of(context).padding.bottom + 10,
            ),
            decoration: const BoxDecoration(
              color: AppColors.cardBg,
              border: Border(top: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _replyCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendReply(),
                    decoration: const InputDecoration(
                      hintText: 'Write a reply to your thought...',
                      contentPadding: EdgeInsets.symmetric(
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
                  icon: const Icon(CupertinoIcons.paperplane_fill, size: 17),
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
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: active ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                color: active ? activeColor : AppColors.textSecondary,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
