import 'dart:io';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.quotedEntryId});

  final String? quotedEntryId;

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  static const _maxPhotos = 4;
  static const _prompts = [
    "How's your feeling today? 🌸",
    "What's been on your mind lately?",
    "Any little win you want to remember? ✨",
    "Pour your thoughts here, safely 🫶",
    "What made you smile or sigh today?",
  ];

  final _controller = TextEditingController();
  late final String _hintPrompt;
  String? _selectedMoodId;
  final List<String> _imagePaths = [];
  bool _isPreview = false;

  @override
  void initState() {
    super.initState();
    _hintPrompt = _prompts[Random().nextInt(_prompts.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (_imagePaths.length >= _maxPhotos) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() {
        if (_imagePaths.length < _maxPhotos) {
          _imagePaths.add(picked.path);
        }
      });
    }
  }

  Future<void> _pickPhotos() async {
    final remaining = _maxPhotos - _imagePaths.length;
    if (remaining <= 0) return;

    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      limit: remaining,
    );
    if (picked.isNotEmpty && mounted) {
      setState(() {
        for (final file in picked) {
          if (_imagePaths.length < _maxPhotos) {
            _imagePaths.add(file.path);
          }
        }
      });
    }
  }

  void _wrapSelection(String prefix, String suffix, String placeholder) {
    final text = _controller.text;
    final sel = _controller.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;

    final selected = start != end ? text.substring(start, end) : placeholder;
    final nextText =
        text.substring(0, start) +
        prefix +
        selected +
        suffix +
        text.substring(end);

    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + selected.length,
      ),
    );
  }

  List<String> _extractTags(String text) {
    final matches = RegExp(r'#[A-Za-z0-9_-]+').allMatches(text);
    return matches
        .map((m) => m.group(0)!.substring(1).toLowerCase())
        .toSet()
        .toList();
  }

  Future<void> _submit() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;

    await context.read<JournalProvider>().addEntry(
      body,
      moodId: _selectedMoodId,
      imagePaths: List<String>.from(_imagePaths),
      tags: _extractTags(body),
      quotedEntryId: widget.quotedEntryId,
    );

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final journal = context.watch<JournalProvider>();
    final quotedEntry = widget.quotedEntryId != null
        ? journal.getEntryById(widget.quotedEntryId!)
        : null;
    final hasAvatarFile =
        settings.avatarImagePath.isNotEmpty &&
        File(settings.avatarImagePath).existsSync();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text(widget.quotedEntryId != null ? 'Quote Echo' : 'New Daet'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (_, val, _) {
                final canPost = val.text.trim().isNotEmpty;
                return ElevatedButton(
                  onPressed: canPost ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('post'),
                );
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Composer card
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.dustyRose, AppColors.lavender],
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
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              settings.displayName,
                              style: AppTextStyles.titleMedium.copyWith(
                                fontSize: 14,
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
                      TextButton.icon(
                        onPressed: () =>
                            setState(() => _isPreview = !_isPreview),
                        icon: Icon(
                          _isPreview
                              ? CupertinoIcons.pencil
                              : CupertinoIcons.eye,
                          size: 16,
                        ),
                        label: Text(_isPreview ? 'Edit' : 'Preview'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (_isPreview)
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 140),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.scaffoldBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: _controller.text.trim().isEmpty
                          ? Text(
                              'nothing to preview yet...',
                              style: AppTextStyles.bodyMedium,
                            )
                          : SimpleMarkdownText(content: _controller.text),
                    )
                  else
                    TextField(
                      controller: _controller,
                      maxLines: 7,
                      minLines: 5,
                      autofocus: true,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                      decoration: InputDecoration(
                        hintText: _hintPrompt,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),

                  // Horizontal Scrollable Photo Preview (up to 4)
                  if (_imagePaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 150,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _imagePaths.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, idx) => Stack(
                          children: [
                            GestureDetector(
                              onTap: () => FullscreenImageViewer.show(
                                context,
                                imagePaths: _imagePaths,
                                initialIndex: idx,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.file(
                                  File(_imagePaths[idx]),
                                  width: 150,
                                  height: 150,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 6,
                              right: 6,
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _imagePaths.removeAt(idx)),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.textPrimary.withAlpha(185),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    CupertinoIcons.xmark,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Quoted Echo Preview
                  if (widget.quotedEntryId != null) ...[
                    const SizedBox(height: 12),
                    QuotedEntryPreview(
                      quotedEntry: quotedEntry,
                      displayName: settings.displayName,
                      nickname: settings.nickname,
                      avatarImagePath: settings.avatarImagePath,
                    ),
                  ],

                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),

                  // Camera, Add Photo & Markdown Toolbar Row
                  Row(
                    children: [
                      // ── Camera Pill Button ─────────────────────────
                      Tooltip(
                        message: 'Take photo',
                        child: GestureDetector(
                          onTap: _imagePaths.length < _maxPhotos
                              ? _takePhoto
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _imagePaths.length < _maxPhotos
                                  ? AppColors.dustyRose.withAlpha(60)
                                  : AppColors.scaffoldBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _imagePaths.length < _maxPhotos
                                    ? AppColors.dustyRose
                                    : AppColors.divider,
                              ),
                            ),
                            child: Icon(
                              CupertinoIcons.camera,
                              size: 16,
                              color: _imagePaths.length < _maxPhotos
                                  ? AppColors.roseDark
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // ── Pill Photo Button ──────────────────────────
                      GestureDetector(
                        onTap: _imagePaths.length < _maxPhotos ? _pickPhotos : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: _imagePaths.length < _maxPhotos
                                ? AppColors.dustyRose.withAlpha(60)
                                : AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _imagePaths.length < _maxPhotos
                                  ? AppColors.dustyRose
                                  : AppColors.divider,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.photo_on_rectangle,
                                size: 16,
                                color: _imagePaths.length < _maxPhotos
                                    ? AppColors.roseDark
                                    : AppColors.textHint,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _imagePaths.isEmpty
                                    ? 'Photo'
                                    : '${_imagePaths.length}/4',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: _imagePaths.length < _maxPhotos
                                      ? AppColors.roseDark
                                      : AppColors.textHint,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (!_isPreview)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.scaffoldBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ToolbarButton(
                                icon: CupertinoIcons.bold,
                                tooltip: 'bold (**text**)',
                                onTap: () => _wrapSelection('**', '**', 'bold'),
                              ),
                              _ToolbarButton(
                                icon: CupertinoIcons.italic,
                                tooltip: 'italic (*text*)',
                                onTap: () =>
                                    _wrapSelection('*', '*', 'italic'),
                              ),
                              _ToolbarButton(
                                icon: CupertinoIcons.underline,
                                tooltip: 'underline (__text__)',
                                onTap: () =>
                                    _wrapSelection('__', '__', 'underline'),
                              ),
                              _ToolbarButton(
                                icon: CupertinoIcons.strikethrough,
                                tooltip: 'strikethrough (~~text~~)',
                                onTap: () =>
                                    _wrapSelection('~~', '~~', 'strike'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Mood Selector Card
            DaeriCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌙 mood', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'shows as a tiny status icon on your avatar.',
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: kMoodOptions.map((m) {
                      final isSelected = _selectedMoodId == m.id;
                      return MoodBubble(
                        emoji: m.emoji,
                        label: m.label,
                        color: m.color,
                        isSelected: isSelected,
                        size: 58,
                        onTap: () {
                          setState(() {
                            _selectedMoodId = isSelected ? null : m.id;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon, size: 19, color: AppColors.textSecondary),
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
