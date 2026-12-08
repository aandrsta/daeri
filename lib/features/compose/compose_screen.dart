import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import 'song_picker_sheet.dart';

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.quotedEntryId});

  final String? quotedEntryId;

  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  static const _maxPhotos = 4;
  static const _prompts = [
    "how's your feeling today?",
    "what's been on your mind lately?",
    "any little win you want to remember?",
    "pour your thoughts here, safely",
    "what made you smile or sigh today?",
    "one small thing you're grateful for right now?",
    "what song fits the mood of today?",
    "if today were a cup of tea, what flavor would it be?",
    "what's something kind you'd tell your future self?",
    "what drained your energy today, and what restored it?",
    "describe a tiny cozy moment from today",
    "what's one worry you want to set down tonight?",
    "who or what brought you comfort recently?",
    "what are you looking forward to next week?",
    "write a 3-sentence note for yourself a year from now",
  ];

  static const _draftTextKey = 'draft_daet_text';
  static const _draftMoodKey = 'draft_daet_mood';

  final _controller = TextEditingController();
  late int _promptIndex;
  String? _selectedMoodId;
  DateTime? _unlockAt;
  final List<String> _imagePaths = [];
  final List<String> _videoPaths = [];
  bool _isPreview = false;
  Timer? _draftTimer;
  bool _draftCleared = false;

  String get _hintPrompt => _prompts[_promptIndex % _prompts.length];

  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  String? _voiceNotePath;
  int? _voiceNoteDurationMs;
  SongSelection? _song;

  @override
  void initState() {
    super.initState();
    _promptIndex = Random().nextInt(_prompts.length);
    if (widget.quotedEntryId == null) {
      _loadDraft();
      _controller.addListener(_scheduleDraftSave);
    }
  }

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final savedText = prefs.getString(_draftTextKey) ?? '';
    final savedMood = prefs.getString(_draftMoodKey);
    if (!mounted) return;
    if (savedText.isNotEmpty || (savedMood != null && savedMood.isNotEmpty)) {
      setState(() {
        if (savedText.isNotEmpty) {
          _controller.text = savedText;
          _controller.selection = TextSelection.collapsed(
            offset: savedText.length,
          );
        }
        if (savedMood != null && savedMood.isNotEmpty) {
          _selectedMoodId = savedMood;
        }
      });
    }
  }

  void _scheduleDraftSave() {
    if (widget.quotedEntryId != null || _draftCleared) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 300), _saveDraftNow);
  }

  Future<void> _saveDraftNow() async {
    if (widget.quotedEntryId != null || _draftCleared) return;
    final prefs = await SharedPreferences.getInstance();
    final text = _controller.text;
    if (text.trim().isEmpty && _selectedMoodId == null) {
      await prefs.remove(_draftTextKey);
      await prefs.remove(_draftMoodKey);
    } else {
      await prefs.setString(_draftTextKey, text);
      if (_selectedMoodId != null) {
        await prefs.setString(_draftMoodKey, _selectedMoodId!);
      } else {
        await prefs.remove(_draftMoodKey);
      }
    }
  }

  Future<void> _clearDraft() async {
    _draftCleared = true;
    _draftTimer?.cancel();
    if (widget.quotedEntryId != null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTextKey);
    await prefs.remove(_draftMoodKey);
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _controller.removeListener(_scheduleDraftSave);
    _recordTimer?.cancel();
    _recorder.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  Future<void> _startRecording() async {
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'Microphone permission is required for voice notes',
          type: DaeriToastType.error,
        );
      }
      return;
    }
    final docsDir = await getApplicationDocumentsDirectory();
    final outPath = p.join(
      docsDir.path,
      'vn_${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: outPath,
    );
    _recordTimer?.cancel();
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecording({bool cancel = false}) async {
    _recordTimer?.cancel();
    final path = await _recorder.stop();
    if (!mounted) return;
    if (cancel) {
      if (path != null && File(path).existsSync()) {
        try {
          File(path).deleteSync();
        } catch (_) {}
      }
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
      return;
    }
    setState(() {
      _isRecording = false;
      if (path != null && File(path).existsSync()) {
        _voiceNotePath = path;
        _voiceNoteDurationMs = (_recordSeconds.clamp(1, 3600)) * 1000;
      }
    });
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
      // Auto-save camera photo to user's device gallery
      try {
        await Gal.putImage(picked.path, album: 'Daeri');
      } catch (_) {
        // Ignore gallery permission errors silently so composing isn't blocked
      }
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

  void _cyclePrompt() {
    setState(() {
      _promptIndex = (_promptIndex + 1) % _prompts.length;
    });
  }

  Future<void> _pickTimeCapsuleDate() async {
    final now = DateTime.now();
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) {
        final c = ctx.daeriColors;
        final presets = <(String, DateTime)>[
          ('in 1 week', now.add(const Duration(days: 7))),
          ('in 1 month', DateTime(now.year, now.month + 1, now.day)),
          ('in 3 months', DateTime(now.year, now.month + 3, now.day)),
          ('in 6 months', DateTime(now.year, now.month + 6, now.day)),
          ('in 1 year', DateTime(now.year + 1, now.month, now.day)),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DaeriSheetHandle(),
              const SizedBox(height: 14),
              Text('seal time capsule', style: AppTextStyles.titleLarge),
              const SizedBox(height: 4),
              Text(
                'lock this daet like a sealed envelope until your chosen date.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, target) in presets)
                    DaeriFilterChip(
                      label: label,
                      selected: false,
                      activeColor: AppColors.lavenderDark,
                      unselectedColor: c.surfaceAlt,
                      onTap: () {
                        setState(() => _unlockAt = target);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(ctx);
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _unlockAt ??
                              now.add(const Duration(days: 30)),
                          firstDate: now.add(const Duration(days: 1)),
                          lastDate: DateTime(now.year + 10),
                        );
                        if (picked != null && mounted) {
                          setState(() => _unlockAt = picked);
                        }
                      },
                      icon: const Icon(CupertinoIcons.calendar, size: 16),
                      label: const Text('pick custom date'),
                    ),
                  ),
                  if (_unlockAt != null) ...[
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        setState(() => _unlockAt = null);
                        Navigator.pop(ctx);
                      },
                      child: Text(
                        'remove seal',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _submit() async {
    if (_isRecording) {
      await _stopRecording();
    }
    if (!mounted) return;
    final body = _controller.text.trim();
    if (body.isEmpty &&
        _imagePaths.isEmpty &&
        _videoPaths.isEmpty &&
        _voiceNotePath == null &&
        _song == null) {
      return;
    }

    await context.read<JournalProvider>().addEntry(
      body,
      moodId: _selectedMoodId,
      imagePaths: List<String>.from(_imagePaths),
      videoPaths: List<String>.from(_videoPaths),
      tags: _extractTags(body),
      quotedEntryId: widget.quotedEntryId,
      voiceNotePath: _voiceNotePath,
      voiceNoteDurationMs: _voiceNoteDurationMs,
      songTitle: _song?.title,
      songArtist: _song?.artist,
      songArtworkUrl: _song?.artworkUrl,
      songPreviewUrl: _song?.previewUrl,
      songStartMs: _song?.startMs ?? 0,
      songEndMs: _song?.endMs,
      unlockAt: _unlockAt,
    );

    await _clearDraft();

    if (mounted) {
      await trackBounty(context, BountyType.journalEntry);
      final hasMediaAttachment = _imagePaths.isNotEmpty ||
          _videoPaths.isNotEmpty ||
          _voiceNotePath != null ||
          _song != null;
      if (hasMediaAttachment && mounted) {
        await trackBounty(context, BountyType.mediaDaet);
      }
      if (!mounted) return;
      await syncAndEvaluateBadges(context, showToast: false);
      if (!mounted) return;
      DaeriToast.show(
        context,
        message: _unlockAt != null
            ? 'time capsule sealed until ${DateFormat('MMM d, yyyy').format(_unlockAt!).toLowerCase()}'
            : 'daet posted',
      );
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
        title: Text(widget.quotedEntryId != null ? 'quote echo' : 'new daet'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (_, val, _) {
                final canPost =
                    val.text.trim().isNotEmpty ||
                    _imagePaths.isNotEmpty ||
                    _voiceNotePath != null ||
                    _song != null;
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
                        label: Text(_isPreview ? 'edit' : 'preview'),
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
                        color: context.daeriColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.daeriColors.divider),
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

                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      GestureDetector(
                        onTap: _cyclePrompt,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: context.daeriColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: context.daeriColors.divider,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.lightbulb,
                                size: 13,
                                color: AppColors.amberDark,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'new prompt',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: context.daeriColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _pickTimeCapsuleDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _unlockAt != null
                                ? AppColors.lavender.withAlpha(
                                    context.isDark ? 65 : 110,
                                  )
                                : context.daeriColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _unlockAt != null
                                  ? AppColors.lavenderDark
                                  : context.daeriColors.divider,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _unlockAt != null
                                    ? CupertinoIcons.lock_fill
                                    : CupertinoIcons.clock,
                                size: 13,
                                color: _unlockAt != null
                                    ? AppColors.lavenderDark
                                    : context.daeriColors.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _unlockAt != null
                                    ? 'sealed until ${DateFormat('MMM d, yyyy').format(_unlockAt!).toLowerCase()}'
                                    : 'time capsule',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: _unlockAt != null
                                      ? context.daeriColors.textPrimary
                                      : context.daeriColors.textSecondary,
                                  fontWeight: _unlockAt != null
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
                              bottom: 6,
                              right: 6,
                              child: InkWell(
                                onTap: () async {
                                  final cropped =
                                      await ProfilePhotoCropper.cropAttachment(
                                        context,
                                        _imagePaths[idx],
                                      );
                                  if (cropped != null && mounted) {
                                    setState(() => _imagePaths[idx] = cropped);
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.textPrimary.withAlpha(190),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        CupertinoIcons.crop,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'crop',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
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

                  if (_isRecording) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withAlpha(20),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.error.withAlpha(90),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'recording · ${_recordSeconds ~/ 60}:${(_recordSeconds % 60).toString().padLeft(2, '0')}',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _stopRecording(cancel: true),
                            child: Text(
                              'cancel',
                              style: TextStyle(
                                color: context.daeriColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          ElevatedButton(
                            onPressed: () => _stopRecording(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.dustyRose,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              shape: const StadiumBorder(),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('attach'),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_voiceNotePath != null) ...[
                    const SizedBox(height: 12),
                    VoiceNotePlayer(
                      filePath: _voiceNotePath!,
                      durationMs: _voiceNoteDurationMs,
                      onRemove: () => setState(() {
                        _voiceNotePath = null;
                        _voiceNoteDurationMs = null;
                      }),
                    ),
                  ],

                  if (_videoPaths.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    VideoAttachmentPlayer(
                      videoPath: _videoPaths.first,
                      height: 190,
                      onRemove: () => setState(() => _videoPaths.clear()),
                    ),
                  ],

                  if (_song != null) ...[
                    const SizedBox(height: 12),
                    SongAttachmentCard(
                      title: _song!.title,
                      artist: _song!.artist,
                      artworkUrl: _song!.artworkUrl,
                      previewUrl: _song!.previewUrl,
                      startMs: _song!.startMs,
                      endMs: _song!.endMs,
                      onEditStart:
                          _song!.previewUrl != null &&
                              _song!.previewUrl!.isNotEmpty
                          ? () async {
                              final updated =
                                  await SongPickerSheet.editStartTime(
                                    context,
                                    _song!,
                                  );
                              if (updated != null && mounted) {
                                setState(() => _song = updated);
                              }
                            }
                          : null,
                      onRemove: () => setState(() => _song = null),
                    ),
                  ],

                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),

                  // Single Compact Row: Media Attach + Markdown Toolbar
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              // ── Camera Pill Button ─────────────────
                              Tooltip(
                                message: 'take photo',
                                child: GestureDetector(
                                  onTap: _imagePaths.length < _maxPhotos
                                      ? _takePhoto
                                      : null,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _imagePaths.length < _maxPhotos
                                          ? AppColors.dustyRose.withAlpha(60)
                                          : context.daeriColors.scaffoldBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _imagePaths.length < _maxPhotos
                                            ? AppColors.dustyRose
                                            : context.daeriColors.divider,
                                      ),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.camera,
                                      size: 16,
                                      color: _imagePaths.length < _maxPhotos
                                          ? AppColors.roseDark
                                          : context.daeriColors.textHint,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // ── Pill Video Button ──────────────────
                              Tooltip(
                                message: 'add video',
                                child: GestureDetector(
                                  onTap: _videoPaths.isEmpty
                                      ? () async {
                                          final picked = await ImagePicker()
                                              .pickVideo(
                                            source: ImageSource.gallery,
                                            maxDuration:
                                                const Duration(minutes: 2),
                                          );
                                          if (picked != null && mounted) {
                                            setState(() =>
                                                _videoPaths.add(picked.path));
                                          }
                                        }
                                      : null,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _videoPaths.isEmpty
                                          ? AppColors.dustyRose.withAlpha(60)
                                          : context.daeriColors.scaffoldBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _videoPaths.isEmpty
                                            ? AppColors.dustyRose
                                            : context.daeriColors.divider,
                                      ),
                                    ),
                                    child: Icon(
                                      CupertinoIcons.videocam_fill,
                                      size: 16,
                                      color: _videoPaths.isEmpty
                                          ? AppColors.roseDark
                                          : context.daeriColors.textHint,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // ── Pill Photo Button ──────────────────
                              Tooltip(
                                message: 'add photo',
                                child: GestureDetector(
                                  onTap: _imagePaths.length < _maxPhotos
                                      ? _pickPhotos
                                      : null,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _imagePaths.length < _maxPhotos
                                          ? AppColors.dustyRose.withAlpha(60)
                                          : context.daeriColors.scaffoldBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _imagePaths.length < _maxPhotos
                                            ? AppColors.dustyRose
                                            : context.daeriColors.divider,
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
                                              : context.daeriColors.textHint,
                                        ),
                                        if (_imagePaths.isNotEmpty) ...[
                                          const SizedBox(width: 5),
                                          Text(
                                            '${_imagePaths.length}/4',
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                                  color:
                                                      _imagePaths.length <
                                                          _maxPhotos
                                                      ? AppColors.roseDark
                                                      : context.daeriColors.textHint,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // ── Voice Note Icon-Only Button ────────
                              Tooltip(
                                message: _isRecording
                                    ? 'stop recording'
                                    : 'record voice note',
                                child: GestureDetector(
                                  onTap: _toggleRecording,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _isRecording
                                          ? AppColors.error.withAlpha(35)
                                          : (_voiceNotePath != null
                                                ? AppColors.dustyRose.withAlpha(
                                                    90,
                                                  )
                                                : AppColors.dustyRose.withAlpha(
                                                    60,
                                                  )),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _isRecording
                                            ? AppColors.error
                                            : AppColors.dustyRose,
                                      ),
                                    ),
                                    child: Icon(
                                      _isRecording
                                          ? CupertinoIcons.stop_fill
                                          : CupertinoIcons.mic,
                                      size: 16,
                                      color: _isRecording
                                          ? AppColors.error
                                          : AppColors.roseDark,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              // ── Song Icon-Only Button ──
                              Tooltip(
                                message: 'add song',
                                child: GestureDetector(
                                  onTap: () async {
                                    final picked = await SongPickerSheet.show(
                                      context,
                                    );
                                    if (picked != null && mounted) {
                                      setState(() => _song = picked);
                                    }
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _song != null
                                          ? AppColors.dustyRose.withAlpha(90)
                                          : AppColors.dustyRose.withAlpha(60),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.dustyRose,
                                      ),
                                    ),
                                    child: const Icon(
                                      CupertinoIcons.music_note_2,
                                      size: 16,
                                      color: AppColors.roseDark,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!_isPreview) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: BoxDecoration(
                            color: context.daeriColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.daeriColors.divider,
                            ),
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
                                onTap: () => _wrapSelection('*', '*', 'italic'),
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
                          _scheduleDraftSave();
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
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          child: Icon(
            icon,
            size: 15,
            color: context.daeriColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
