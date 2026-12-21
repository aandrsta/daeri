import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/utils/daet_link_parser.dart';
import '../../core/utils/location_service.dart';
import '../../core/widgets/simple_markdown.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';
import 'photobooth_strip_sheet.dart';
import 'song_picker_sheet.dart';

class ComposeScreen extends StatefulWidget {
  const ComposeScreen({super.key, this.quotedEntryId, this.editEntryId});

  final String? quotedEntryId;
  final String? editEntryId;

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
  static const _draftLocationKey = 'draft_daet_location';
  static const _draftWeatherKey = 'draft_daet_weather';

  final _controller = TextEditingController();
  late int _promptIndex;
  EntryModel? _editingEntry;
  String? _selectedMoodId;
  DateTime? _unlockAt;
  MediaAttachmentDraft _media = const MediaAttachmentDraft();
  bool _isPreview = false;
  Timer? _draftTimer;
  bool _draftCleared = false;
  bool _userTouchedLocation = false;

  bool get _isEditMode => widget.editEntryId != null;
  String? get _effectiveQuotedEntryId =>
      _editingEntry?.quotedEntryId ?? widget.quotedEntryId;
  String get _hintPrompt => _prompts[_promptIndex % _prompts.length];

  @override
  void initState() {
    super.initState();
    _promptIndex = Random().nextInt(_prompts.length);
    if (_isEditMode) {
      _initEditMode();
    } else if (widget.quotedEntryId == null) {
      _loadDraft();
      _controller.addListener(_scheduleDraftSave);
    } else {
      unawaited(_autoDetectLocation());
    }
  }

  void _initEditMode() {
    final settings = context.read<SettingsProvider>();
    final journal = context.read<JournalProvider>();
    final entry = journal.getEntryById(widget.editEntryId!);
    if (!settings.allowEditDaets || entry == null || entry.isLockedCapsule) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        DaeriToast.show(
          context,
          message: !settings.allowEditDaets
              ? 'enable edit daets in settings first'
              : 'this daets cannot be edited',
          type: DaeriToastType.info,
        );
        context.pop();
      });
      return;
    }
    _editingEntry = entry;
    _controller.text = entry.body;
    _controller.selection = TextSelection.collapsed(offset: entry.body.length);
    _selectedMoodId = entry.moodId;
    _unlockAt = entry.unlockAt;
    final hasSong = entry.songTitle != null && entry.songTitle!.trim().isNotEmpty;
    _media = MediaAttachmentDraft(
      imagePaths: List<String>.from(entry.imagePaths),
      videoPaths: List<String>.from(entry.videoPaths),
      voiceNotePath: entry.voiceNotePath,
      voiceNoteDurationMs: entry.voiceNoteDurationMs,
      song: hasSong
          ? SongSelection(
              title: entry.songTitle!,
              artist: entry.songArtist ?? 'unknown artist',
              artworkUrl: entry.songArtworkUrl,
              previewUrl: entry.songPreviewUrl,
              startMs: entry.songStartMs,
              endMs: entry.songEndMs,
            )
          : null,
      location: entry.location,
      weatherId: entry.weatherId,
    );
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _hasEditChanges(String body) {
    final orig = _editingEntry;
    if (orig == null) return true;
    if (body != orig.body) return true;
    if (_selectedMoodId != orig.moodId) return true;
    if (_unlockAt != orig.unlockAt) return true;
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

  Future<void> _loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final savedText = prefs.getString(_draftTextKey) ?? '';
    final savedMood = prefs.getString(_draftMoodKey);
    final savedLoc = LocationAttachment.tryFromJsonString(
      prefs.getString(_draftLocationKey),
    );
    final savedWeather = prefs.getString(_draftWeatherKey);
    if (!mounted) return;
    if (savedText.isNotEmpty ||
        (savedMood != null && savedMood.isNotEmpty) ||
        savedLoc != null ||
        (savedWeather != null && savedWeather.isNotEmpty)) {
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
        if (savedLoc != null ||
            (savedWeather != null && savedWeather.isNotEmpty)) {
          _media = _media.copyWith(location: savedLoc, weatherId: savedWeather);
        }
      });
    }
    if (_media.location == null && !_userTouchedLocation) {
      unawaited(_autoDetectLocation());
    }
  }

  Future<void> _autoDetectLocation() async {
    final detected = await LocationService.tryDetectCurrentLocation();
    if (!mounted ||
        detected == null ||
        _userTouchedLocation ||
        _media.location != null) {
      return;
    }
    setState(() => _media = _media.copyWith(location: detected));
    _scheduleDraftSave();
  }

  void _updateMediaDraft(MediaAttachmentDraft next) {
    if (next.location != _media.location) {
      _userTouchedLocation = true;
    }
    setState(() => _media = next);
    _scheduleDraftSave();
  }

  void _scheduleDraftSave() {
    if (_isEditMode || widget.quotedEntryId != null || _draftCleared) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 300), _saveDraftNow);
  }

  Future<void> _saveDraftNow() async {
    if (_isEditMode || widget.quotedEntryId != null || _draftCleared) return;
    final prefs = await SharedPreferences.getInstance();
    final text = _controller.text;
    final hasAnyDraft =
        text.trim().isNotEmpty ||
        _selectedMoodId != null ||
        _media.location != null ||
        (_media.weatherId != null && _media.weatherId!.isNotEmpty);
    if (!hasAnyDraft) {
      await prefs.remove(_draftTextKey);
      await prefs.remove(_draftMoodKey);
      await prefs.remove(_draftLocationKey);
      await prefs.remove(_draftWeatherKey);
      return;
    }
    await prefs.setString(_draftTextKey, text);
    if (_selectedMoodId != null) {
      await prefs.setString(_draftMoodKey, _selectedMoodId!);
    } else {
      await prefs.remove(_draftMoodKey);
    }
    if (_media.location != null) {
      await prefs.setString(_draftLocationKey, _media.location!.toJsonString());
    } else {
      await prefs.remove(_draftLocationKey);
    }
    if (_media.weatherId != null && _media.weatherId!.isNotEmpty) {
      await prefs.setString(_draftWeatherKey, _media.weatherId!);
    } else {
      await prefs.remove(_draftWeatherKey);
    }
  }

  Future<void> _clearDraft() async {
    _draftCleared = true;
    _draftTimer?.cancel();
    if (widget.quotedEntryId != null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTextKey);
    await prefs.remove(_draftMoodKey);
    await prefs.remove(_draftLocationKey);
    await prefs.remove(_draftWeatherKey);
  }

  @override
  void dispose() {
    _draftTimer?.cancel();
    _controller.removeListener(_scheduleDraftSave);
    _controller.dispose();
    super.dispose();
  }

  void _wrapSelection(String prefix, String suffix, String placeholder) {
    wrapMarkdownSelection(_controller, prefix, suffix, placeholder);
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

  Future<void> _openPhotobooth() async {
    if (_media.imagePaths.length >= _maxPhotos) return;
    final stripPath = await PhotoboothStripSheet.show(
      context,
      initialPhotoPaths: _media.imagePaths,
      allowAttach: true,
    );
    if (stripPath != null && mounted) {
      final next = [..._media.imagePaths, stripPath].take(_maxPhotos).toList();
      setState(() => _media = _media.copyWith(imagePaths: next));
      DaeriToast.show(context, message: 'photobooth strip attached');
    }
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
                'lock this daets like a sealed envelope until your chosen date.',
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
                          initialDate:
                              _unlockAt ?? now.add(const Duration(days: 30)),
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
    if (!mounted) return;
    final body = _controller.text.trim();
    if (body.isEmpty && !_media.hasAny) {
      return;
    }

    if (_isEditMode) {
      final editing = _editingEntry;
      if (editing == null) {
        context.pop();
        return;
      }
      if (!_hasEditChanges(body)) {
        context.pop();
        return;
      }
      await context.read<JournalProvider>().updateEntry(
        editing.id,
        body,
        moodId: _selectedMoodId,
        imagePaths: List<String>.from(_media.imagePaths),
        videoPaths: List<String>.from(_media.videoPaths),
        tags: _extractTags(body),
        voiceNotePath: _media.voiceNotePath,
        voiceNoteDurationMs: _media.voiceNoteDurationMs,
        songTitle: _media.song?.title,
        songArtist: _media.song?.artist,
        songArtworkUrl: _media.song?.artworkUrl,
        songPreviewUrl: _media.song?.previewUrl,
        songStartMs: _media.song?.startMs ?? 0,
        songEndMs: _media.song?.endMs,
        unlockAt: _unlockAt,
        location: _media.location,
        weatherId: _media.weatherId,
      );
      if (mounted) {
        DaeriToast.show(context, message: 'daets updated');
        context.pop();
      }
      return;
    }

    await context.read<JournalProvider>().addEntry(
      body,
      moodId: _selectedMoodId,
      imagePaths: List<String>.from(_media.imagePaths),
      videoPaths: List<String>.from(_media.videoPaths),
      tags: _extractTags(body),
      quotedEntryId: widget.quotedEntryId,
      voiceNotePath: _media.voiceNotePath,
      voiceNoteDurationMs: _media.voiceNoteDurationMs,
      songTitle: _media.song?.title,
      songArtist: _media.song?.artist,
      songArtworkUrl: _media.song?.artworkUrl,
      songPreviewUrl: _media.song?.previewUrl,
      songStartMs: _media.song?.startMs ?? 0,
      songEndMs: _media.song?.endMs,
      unlockAt: _unlockAt,
      location: _media.location,
      weatherId: _media.weatherId,
    );

    await _clearDraft();

    if (mounted) {
      await trackBounty(context, BountyType.journalEntry);
      final hasMediaAttachment =
          _media.imagePaths.isNotEmpty ||
          _media.videoPaths.isNotEmpty ||
          _media.voiceNotePath != null ||
          _media.song != null;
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
            : 'daets posted',
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final journal = context.watch<JournalProvider>();
    final quotedId = _effectiveQuotedEntryId;
    final quotedEntry = quotedId != null
        ? journal.getEntryById(quotedId)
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
        title: Text(
          _isEditMode
              ? 'edit daets'
              : (widget.quotedEntryId != null ? 'quote echo' : 'new daets'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (_, val, _) {
                final canPost = val.text.trim().isNotEmpty || _media.hasAny;
                return ElevatedButton(
                  onPressed: canPost ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(_isEditMode ? 'save' : 'post'),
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
                          _isPreview ? Icons.edit_rounded : CupertinoIcons.eye,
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
                          : Builder(
                              builder: (_) {
                                final stripped = DaetLinkParser.stripLinks(
                                  _controller.text,
                                );
                                if (stripped.isEmpty) {
                                  return Text(
                                    'linked daets preview below',
                                    style: AppTextStyles.captionOf(context),
                                  );
                                }
                                return SimpleMarkdownText(content: stripped);
                              },
                            ),
                    )
                  else
                    TextField(
                      controller: _controller,
                      maxLines: 7,
                      minLines: 5,
                      autofocus: true,
                      style: AppTextStyles.daetBodyOf(context),
                      decoration: InputDecoration(
                        hintText: _hintPrompt,
                        hintStyle: AppTextStyles.daetBodyOf(context).copyWith(
                          color: context.daeriColors.textHint,
                          fontWeight: FontWeight.w600,
                        ),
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

                  // Unified Attachment Previews (photos, video, voice, song, location, weather)
                  if (_media.hasAny) ...[
                    const SizedBox(height: 12),
                    MediaAttachmentPreviewList(
                      draft: _media,
                      onChanged: _updateMediaDraft,
                    ),
                  ],

                  // Quoted Echo Preview
                  if (quotedId != null) ...[
                    const SizedBox(height: 12),
                    QuotedEntryPreview(
                      quotedEntry: quotedEntry,
                      displayName: settings.displayName,
                      nickname: settings.nickname,
                      avatarImagePath: settings.avatarImagePath,
                    ),
                  ],

                  // Live Linked Daets Preview (pasted daeri://daets/<id> links)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (_, val, _) {
                      final linkedIds = DaetLinkParser.extractIds(val.text)
                          .where((id) => id != quotedId)
                          .toList(growable: false);
                      if (linkedIds.isEmpty) return const SizedBox.shrink();
                      return Column(
                        children: [
                          for (final id in linkedIds) ...[
                            const SizedBox(height: 10),
                            QuotedEntryPreview(
                              quotedEntry: journal.getEntryById(id),
                              displayName: settings.displayName,
                              nickname: settings.nickname,
                              avatarImagePath: settings.avatarImagePath,
                              missingLabel:
                                  'linked daets is no longer available.',
                              onRemove: () {
                                final cleaned = DaetLinkParser.removeLink(
                                  _controller.text,
                                  id,
                                );
                                _controller.value = TextEditingValue(
                                  text: cleaned,
                                  selection: TextSelection.collapsed(
                                    offset: cleaned.length,
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 8),

                  // Scrollable Media Attachment Strip + Fixed Markdown Toolbar
                  MediaAttachmentToolbar(
                    draft: _media,
                    maxPhotos: _maxPhotos,
                    onChanged: _updateMediaDraft,
                    onWrapMarkdown: _isPreview ? null : _wrapSelection,
                    onOpenPhotobooth: _openPhotobooth,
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
                  Text('mood', style: AppTextStyles.titleMedium),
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
