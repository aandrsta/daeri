import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../features/compose/location_picker_sheet.dart';
import '../../features/compose/song_picker_sheet.dart';
import '../models/models.dart';
import '../theme/theme.dart';
import '../utils/media_storage.dart';
import '../utils/platform_helper.dart';
import 'daeri_toast.dart';
import 'location_weather_widgets.dart';
import 'attachment_photo_editor.dart';
import 'song_attachment_card.dart';
import 'video_attachment_player.dart';
import 'voice_note_player.dart';

/// Unified attachment state shared by ComposeScreen and Reply Composer.
class MediaAttachmentDraft {
  const MediaAttachmentDraft({
    this.imagePaths = const [],
    this.videoPaths = const [],
    this.voiceNotePath,
    this.voiceNoteDurationMs,
    this.song,
    this.location,
    this.weatherId,
  });

  final List<String> imagePaths;
  final List<String> videoPaths;
  final String? voiceNotePath;
  final int? voiceNoteDurationMs;
  final SongSelection? song;
  final LocationAttachment? location;
  final String? weatherId;

  bool get hasAny =>
      imagePaths.isNotEmpty ||
      videoPaths.isNotEmpty ||
      voiceNotePath != null ||
      song != null ||
      location != null ||
      (weatherId != null && weatherId!.isNotEmpty);

  MediaAttachmentDraft copyWith({
    List<String>? imagePaths,
    List<String>? videoPaths,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    bool clearVoiceNote = false,
    SongSelection? song,
    bool clearSong = false,
    LocationAttachment? location,
    bool clearLocation = false,
    String? weatherId,
    bool clearWeatherId = false,
  }) => MediaAttachmentDraft(
    imagePaths: imagePaths ?? this.imagePaths,
    videoPaths: videoPaths ?? this.videoPaths,
    voiceNotePath: clearVoiceNote
        ? null
        : (voiceNotePath ?? this.voiceNotePath),
    voiceNoteDurationMs: clearVoiceNote
        ? null
        : (voiceNoteDurationMs ?? this.voiceNoteDurationMs),
    song: clearSong ? null : (song ?? this.song),
    location: clearLocation ? null : (location ?? this.location),
    weatherId: clearWeatherId ? null : (weatherId ?? this.weatherId),
  );
}

/// Reusable media attachment + markdown pill toolbar shared by Compose & Replies.
class MediaAttachmentToolbar extends StatefulWidget {
  const MediaAttachmentToolbar({
    super.key,
    required this.draft,
    required this.onChanged,
    this.maxPhotos = 4,
    this.compact = false,
    this.onWrapMarkdown,
    this.onOpenPhotobooth,
  });

  final MediaAttachmentDraft draft;
  final ValueChanged<MediaAttachmentDraft> onChanged;
  final int maxPhotos;
  final bool compact;
  final void Function(String prefix, String suffix, String placeholder)?
  onWrapMarkdown;
  final VoidCallback? onOpenPhotobooth;

  @override
  State<MediaAttachmentToolbar> createState() => _MediaAttachmentToolbarState();
}

class _MediaAttachmentToolbarState extends State<MediaAttachmentToolbar> {
  AudioRecorder? _recorder;
  bool _isRecording = false;
  DateTime? _recordStart;

  @override
  void dispose() {
    _recorder?.dispose();
    super.dispose();
  }

  Future<String> _persistMediaFile(String srcPath, String prefix) async {
    try {
      final saved = await MediaStorage.persistFile(srcPath);
      return saved.path;
    } catch (_) {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(dir.path, MediaStorage.mediaFolderName));
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final ext = p.extension(srcPath).isEmpty ? '.bin' : p.extension(srcPath);
      final dest = p.join(
        folder.path,
        '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      await File(srcPath).copy(dest);
      return dest;
    }
  }

  Future<void> _pickGalleryPhotos() async {
    final remaining = widget.maxPhotos - widget.draft.imagePaths.length;
    if (remaining <= 0) return;
    final picked = await ImagePicker().pickMultiImage(
      imageQuality: 85,
      maxWidth: 2048,
      limit: remaining,
    );
    if (picked.isEmpty || !mounted) return;
    final next = List<String>.from(widget.draft.imagePaths);
    for (final file in picked) {
      if (next.length < widget.maxPhotos) {
        final saved = await _persistMediaFile(file.path, 'img');
        next.add(saved);
      }
    }
    widget.onChanged(widget.draft.copyWith(imagePaths: next));
  }

  Future<void> _pickGalleryVideo() async {
    if (widget.draft.videoPaths.isNotEmpty) {
      DaeriToast.show(
        context,
        message: 'only 1 video per post',
        type: DaeriToastType.info,
      );
      return;
    }
    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 2),
    );
    if (picked == null || !mounted) return;
    final saved = await _persistMediaFile(picked.path, 'vid');
    widget.onChanged(widget.draft.copyWith(videoPaths: [saved]));
  }

  Future<void> _openCameraOptions() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  CupertinoIcons.camera,
                  color: AppColors.roseDark,
                ),
                title: const Text('take photo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (widget.draft.imagePaths.length >= widget.maxPhotos) {
                    return;
                  }
                  final file = await ImagePicker().pickImage(
                    source: ImageSource.camera,
                    imageQuality: 85,
                    maxWidth: 2048,
                  );
                  if (file == null || !mounted) return;
                  try {
                    await PlatformHelper.saveImageToDevice(file.path);
                  } catch (_) {}
                  final saved = await _persistMediaFile(file.path, 'cam');
                  final next = [...widget.draft.imagePaths, saved];
                  widget.onChanged(widget.draft.copyWith(imagePaths: next));
                },
              ),
              ListTile(
                leading: const Icon(
                  CupertinoIcons.videocam,
                  color: AppColors.lavenderDark,
                ),
                title: const Text('record video'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (widget.draft.videoPaths.isNotEmpty) return;
                  final file = await ImagePicker().pickVideo(
                    source: ImageSource.camera,
                    maxDuration: const Duration(minutes: 2),
                  );
                  if (file == null || !mounted) return;
                  try {
                    await PlatformHelper.saveVideoToDevice(file.path);
                  } catch (_) {}
                  final saved = await _persistMediaFile(file.path, 'vid');
                  widget.onChanged(widget.draft.copyWith(videoPaths: [saved]));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleVoiceRecord() async {
    final recorder = _recorder ??= AudioRecorder();
    if (_isRecording) {
      final path = await recorder.stop();
      final elapsed = _recordStart != null
          ? DateTime.now().difference(_recordStart!).inMilliseconds
          : 0;
      setState(() => _isRecording = false);
      if (path != null && mounted) {
        widget.onChanged(
          widget.draft.copyWith(
            voiceNotePath: path,
            voiceNoteDurationMs: elapsed,
          ),
        );
      }
      return;
    }

    try {
      if (!await recorder.hasPermission()) {
        if (mounted) {
          DaeriToast.show(
            context,
            message: 'microphone permission needed',
            type: DaeriToastType.info,
          );
        }
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory(p.join(dir.path, 'daeri_media'));
      if (!folder.existsSync()) folder.createSync(recursive: true);
      final path = p.join(
        folder.path,
        'vn_${DateTime.now().millisecondsSinceEpoch}.m4a',
      );
      await recorder.start(const RecordConfig(), path: path);
      if (mounted) {
        setState(() {
          _isRecording = true;
          _recordStart = DateTime.now();
        });
      }
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not start microphone recording',
          type: DaeriToastType.error,
        );
      }
    }
  }

  Future<void> _pickSong() async {
    final selected = await SongPickerSheet.show(context);
    if (selected != null && mounted) {
      widget.onChanged(widget.draft.copyWith(song: selected));
    }
  }

  Future<void> _pickLocation() async {
    final result = await LocationPickerSheet.showResult(
      context,
      initial: widget.draft.location,
    );
    if (result == null || !mounted) return;
    if (result.cleared) {
      widget.onChanged(widget.draft.copyWith(clearLocation: true));
    } else if (result.location != null) {
      widget.onChanged(widget.draft.copyWith(location: result.location));
    }
  }

  Future<void> _pickWeather() async {
    final picked = await showWeatherPickerSheet(
      context,
      currentWeatherId: widget.draft.weatherId,
    );
    if (picked == null || !mounted) return;
    if (picked.isEmpty) {
      widget.onChanged(widget.draft.copyWith(clearWeatherId: true));
    } else {
      widget.onChanged(widget.draft.copyWith(weatherId: picked));
    }
  }

  Widget _pillButton({
    required String tooltip,
    required IconData icon,
    required bool enabled,
    required bool highlighted,
    bool isDanger = false,
    String? badge,
    VoidCallback? onTap,
  }) {
    final c = context.daeriColors;
    final bgColor = isDanger
        ? AppColors.error.withAlpha(35)
        : !enabled
        ? c.scaffoldBg
        : highlighted
        ? AppColors.dustyRose.withAlpha(90)
        : AppColors.dustyRose.withAlpha(60);
    final borderColor = isDanger
        ? AppColors.error
        : enabled
        ? AppColors.dustyRose
        : c.divider;
    final fgColor = isDanger
        ? AppColors.error
        : enabled
        ? AppColors.roseDark
        : c.textHint;

    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fgColor),
              if (badge != null) ...[
                const SizedBox(width: 5),
                Text(
                  badge,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _mdButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          child: Icon(icon, size: 16, color: context.daeriColors.textSecondary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final canAddPhoto = widget.draft.imagePaths.length < widget.maxPhotos;
    final canAddVideo = widget.draft.videoPaths.isEmpty;
    final weatherMeta = findWeatherMeta(widget.draft.weatherId);

    return Row(
      children: [
        Expanded(
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0.0, 0.90, 1.0],
            ).createShader(bounds),
            blendMode: BlendMode.dstIn,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                children: [
                  _pillButton(
                    tooltip: 'camera',
                    icon: CupertinoIcons.camera,
                    enabled: canAddPhoto || canAddVideo,
                    highlighted: false,
                    onTap: _openCameraOptions,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: 'add video',
                    icon: CupertinoIcons.videocam_fill,
                    enabled: canAddVideo,
                    highlighted: !canAddVideo,
                    onTap: _pickGalleryVideo,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: 'add photo',
                    icon: CupertinoIcons.photo_on_rectangle,
                    enabled: canAddPhoto,
                    highlighted: widget.draft.imagePaths.isNotEmpty,
                    badge: widget.draft.imagePaths.isNotEmpty
                        ? '${widget.draft.imagePaths.length}/${widget.maxPhotos}'
                        : null,
                    onTap: _pickGalleryPhotos,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: _isRecording ? 'stop recording' : 'voice note',
                    icon: _isRecording
                        ? CupertinoIcons.stop_fill
                        : CupertinoIcons.mic,
                    enabled: true,
                    highlighted: widget.draft.voiceNotePath != null,
                    isDanger: _isRecording,
                    onTap: _toggleVoiceRecord,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: 'add song',
                    icon: CupertinoIcons.music_note_2,
                    enabled: true,
                    highlighted: widget.draft.song != null,
                    onTap: _pickSong,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: 'add location',
                    icon: CupertinoIcons.placemark_fill,
                    enabled: true,
                    highlighted: widget.draft.location != null,
                    onTap: _pickLocation,
                  ),
                  const SizedBox(width: 6),
                  _pillButton(
                    tooltip: 'weather stamp',
                    icon: weatherMeta?.icon ?? CupertinoIcons.cloud_sun_fill,
                    enabled: true,
                    highlighted: weatherMeta != null,
                    onTap: _pickWeather,
                  ),
                  if (widget.onOpenPhotobooth != null) ...[
                    const SizedBox(width: 6),
                    _pillButton(
                      tooltip: '4-cut photobooth',
                      icon: CupertinoIcons.film,
                      enabled: canAddPhoto,
                      highlighted: false,
                      onTap: widget.onOpenPhotobooth,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (widget.onWrapMarkdown != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: c.surfaceAlt,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.divider),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _mdButton(
                  icon: CupertinoIcons.bold,
                  tooltip: 'bold (**text**)',
                  onTap: () => widget.onWrapMarkdown!('**', '**', 'bold'),
                ),
                _mdButton(
                  icon: CupertinoIcons.italic,
                  tooltip: 'italic (*text*)',
                  onTap: () => widget.onWrapMarkdown!('*', '*', 'italic'),
                ),
                _mdButton(
                  icon: CupertinoIcons.underline,
                  tooltip: 'underline (__text__)',
                  onTap: () => widget.onWrapMarkdown!('__', '__', 'underline'),
                ),
                _mdButton(
                  icon: CupertinoIcons.strikethrough,
                  tooltip: 'strikethrough (~~text~~)',
                  onTap: () => widget.onWrapMarkdown!('~~', '~~', 'strike'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Reusable preview stack for photos, videos, voice note, and song attachments.
class MediaAttachmentPreviewList extends StatefulWidget {
  const MediaAttachmentPreviewList({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  final MediaAttachmentDraft draft;
  final ValueChanged<MediaAttachmentDraft> onChanged;

  @override
  State<MediaAttachmentPreviewList> createState() =>
      _MediaAttachmentPreviewListState();
}

class _MediaAttachmentPreviewListState
    extends State<MediaAttachmentPreviewList> {
  MediaAttachmentDraft get draft => widget.draft;
  ValueChanged<MediaAttachmentDraft> get onChanged => widget.onChanged;

  @override
  Widget build(BuildContext context) {
    if (!draft.hasAny) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (draft.imagePaths.isNotEmpty) ...[
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: draft.imagePaths.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final path = draft.imagePaths[i];
                return Stack(
                  children: [
                    Semantics(
                      label: 'preview photo ${i + 1}',
                      button: true,
                      child: GestureDetector(
                        onTap: () async {
                          final result = await AttachmentPhotoEditor.open(
                            context,
                            path,
                          );
                          if (!mounted ||
                              result == null ||
                              i >= draft.imagePaths.length ||
                              draft.imagePaths[i] != path) {
                            return;
                          }
                          final next = List<String>.of(draft.imagePaths)
                            ..[i] = result;
                          onChanged(draft.copyWith(imagePaths: next));
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.file(
                            File(path),
                            width: 86,
                            height: 86,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.square(
                              dimension: 86,
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Semantics(
                        label: 'remove photo ${i + 1}',
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            final next = List<String>.of(draft.imagePaths)
                              ..removeAt(i);
                            onChanged(draft.copyWith(imagePaths: next));
                          },
                          child: const Padding(
                            padding: EdgeInsets.all(7),
                            child: CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                CupertinoIcons.xmark,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (draft.videoPaths.isNotEmpty) ...[
          VideoAttachmentPlayer(
            videoPath: draft.videoPaths.first,
            height: 170,
            onRemove: () => onChanged(draft.copyWith(videoPaths: const [])),
          ),
          const SizedBox(height: 8),
        ],
        if (draft.voiceNotePath != null) ...[
          VoiceNotePlayer(
            filePath: draft.voiceNotePath!,
            durationMs: draft.voiceNoteDurationMs,
            onRemove: () => onChanged(draft.copyWith(clearVoiceNote: true)),
          ),
          const SizedBox(height: 8),
        ],
        if (draft.song != null) ...[
          SongAttachmentCard(
            title: draft.song!.title,
            artist: draft.song!.artist,
            artworkUrl: draft.song!.artworkUrl,
            previewUrl: draft.song!.previewUrl,
            startMs: draft.song!.startMs,
            endMs: draft.song!.endMs,
            onEditStart: draft.song!.previewUrl != null
                ? () async {
                    final edited = await SongPickerSheet.editStartTime(
                      context,
                      draft.song!,
                    );
                    if (edited != null) {
                      onChanged(draft.copyWith(song: edited));
                    }
                  }
                : null,
            onRemove: () => onChanged(draft.copyWith(clearSong: true)),
          ),
          const SizedBox(height: 8),
        ],
        if (draft.location != null ||
            (draft.weatherId != null && draft.weatherId!.isNotEmpty)) ...[
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (draft.location != null)
                LocationBadgePill(
                  location: draft.location!,
                  showAddress: true,
                  compact: false,
                  onTap: () async {
                    final res = await LocationPickerSheet.showResult(
                      context,
                      initial: draft.location,
                    );
                    if (res == null) return;
                    if (res.cleared) {
                      onChanged(draft.copyWith(clearLocation: true));
                    } else if (res.location != null) {
                      onChanged(draft.copyWith(location: res.location));
                    }
                  },
                  onRemove: () =>
                      onChanged(draft.copyWith(clearLocation: true)),
                ),
              if (draft.weatherId != null && draft.weatherId!.isNotEmpty)
                WeatherStampBadge(
                  weatherId: draft.weatherId!,
                  compact: false,
                  onTap: () async {
                    final picked = await showWeatherPickerSheet(
                      context,
                      currentWeatherId: draft.weatherId,
                    );
                    if (picked == null) return;
                    if (picked.isEmpty) {
                      onChanged(draft.copyWith(clearWeatherId: true));
                    } else {
                      onChanged(draft.copyWith(weatherId: picked));
                    }
                  },
                  onRemove: () =>
                      onChanged(draft.copyWith(clearWeatherId: true)),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
