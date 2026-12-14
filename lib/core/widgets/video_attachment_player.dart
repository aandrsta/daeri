import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../sync/sync_provider.dart';
import '../theme/theme.dart';
import '../utils/platform_helper.dart';
import 'daeri_toast.dart';

class VideoAttachmentPlayer extends StatefulWidget {
  const VideoAttachmentPlayer({
    super.key,
    required this.videoPath,
    this.height = 200,
    this.onRemove,
  });

  final String videoPath;
  final double height;
  final VoidCallback? onRemove;

  static Future<void> openFullscreen(BuildContext context, String videoPath) {
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => _FullscreenVideoPlayer(videoPath: videoPath),
      ),
    );
  }

  @override
  State<VideoAttachmentPlayer> createState() => _VideoAttachmentPlayerState();
}

class _VideoAttachmentPlayerState extends State<VideoAttachmentPlayer> {
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _muted = false;
  bool _error = false;
  bool _missingLocally = false;
  bool _downloadingFromCloud = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    final file = File(widget.videoPath);
    if (!file.existsSync()) {
      if (mounted) {
        setState(() {
          _missingLocally = true;
          _error = true;
        });
      }
      return;
    }
    try {
      final c = VideoPlayerController.file(file);
      await c.initialize();
      c.setLooping(true);
      if (!mounted) {
        c.dispose();
        return;
      }
      setState(() {
        _ctrl = c;
        _initialized = true;
        _missingLocally = false;
        _error = false;
      });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  Future<void> _downloadFromCloud() async {
    if (_downloadingFromCloud) return;
    SyncProvider? sync;
    try {
      sync = context.read<SyncProvider>();
    } on ProviderNotFoundException {
      sync = null;
    }
    if (sync == null || !sync.isSignedIn) return;

    setState(() => _downloadingFromCloud = true);
    try {
      final ok = await sync.ensureMediaDownloaded(widget.videoPath);
      if (!mounted) return;
      setState(() => _downloadingFromCloud = false);
      if (ok) {
        await _initController();
      } else {
        DaeriToast.show(
          context,
          message: 'could not download video from drive',
          type: DaeriToastType.error,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _downloadingFromCloud = false);
      DaeriToast.show(
        context,
        message: 'could not download video from drive',
        type: DaeriToastType.error,
      );
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Future<void> _saveToGallery() async {
    try {
      final saved = await PlatformHelper.saveVideoToDevice(widget.videoPath);
      if (saved && mounted) {
        DaeriToast.show(
          context,
          message:
              PlatformHelper.isDesktop ? 'video saved' : 'video saved to gallery',
        );
      }
    } catch (_) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'could not save video',
          type: DaeriToastType.error,
        );
      }
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      final c = context.daeriColors;
      SyncProvider? sync;
      try {
        sync = context.watch<SyncProvider>();
      } on ProviderNotFoundException {
        sync = null;
      }
      final canFetchFromDrive = _missingLocally && (sync?.isSignedIn ?? false);
      return Container(
        height: 84,
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.divider),
        ),
        child: Center(
          child: canFetchFromDrive
              ? TextButton.icon(
                  onPressed: _downloadingFromCloud ? null : _downloadFromCloud,
                  icon: _downloadingFromCloud
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(CupertinoIcons.cloud_download, size: 17),
                  label: Text(
                    _downloadingFromCloud
                        ? 'downloading video...'
                        : 'download video from drive',
                  ),
                )
              : Text(
                  'video unavailable',
                  style: AppTextStyles.captionOf(context),
                ),
        ),
      );
    }

    final ctrl = _ctrl;
    final isPlaying = ctrl?.value.isPlaying ?? false;

    return GestureDetector(
      onLongPress: _saveToGallery,
      onTap: () {
        if (!_initialized || ctrl == null) return;
        setState(() {
          if (ctrl.value.isPlaying) {
            ctrl.pause();
          } else {
            ctrl.play();
          }
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: widget.height,
          width: double.infinity,
          color: const Color(0xFF1E1A22),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_initialized && ctrl != null)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: ctrl.value.size.width,
                    height: ctrl.value.size.height,
                    child: VideoPlayer(ctrl),
                  ),
                )
              else
                const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white70,
                ),
              if (!isPlaying && _initialized)
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(135),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.play_fill,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              // Bottom controls overlay
              if (_initialized && ctrl != null)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 8,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(140),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _formatDuration(ctrl.value.duration),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _muted = !_muted;
                            ctrl.setVolume(_muted ? 0 : 1);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(140),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _muted
                                ? CupertinoIcons.volume_off
                                : CupertinoIcons.volume_up,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          ctrl.pause();
                          VideoAttachmentPlayer.openFullscreen(
                            context,
                            widget.videoPath,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(140),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            CupertinoIcons.fullscreen,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (widget.onRemove != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: widget.onRemove,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(155),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        CupertinoIcons.xmark,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FullscreenVideoPlayer extends StatefulWidget {
  const _FullscreenVideoPlayer({required this.videoPath});
  final String videoPath;

  @override
  State<_FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<_FullscreenVideoPlayer> {
  VideoPlayerController? _ctrl;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final c = VideoPlayerController.file(File(widget.videoPath));
    await c.initialize();
    c.setLooping(true);
    await c.play();
    if (!mounted) {
      c.dispose();
      return;
    }
    setState(() {
      _ctrl = c;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _ctrl;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.arrow_down_to_line),
            onPressed: () async {
              try {
                final saved =
                    await PlatformHelper.saveVideoToDevice(widget.videoPath);
                if (saved && context.mounted) {
                  DaeriToast.show(
                    context,
                    message: PlatformHelper.isDesktop
                        ? 'video saved'
                        : 'video saved to gallery',
                  );
                }
              } catch (_) {}
            },
          ),
        ],
      ),
      body: Center(
        child: _initialized && ctrl != null
            ? GestureDetector(
                onTap: () => setState(() {
                  ctrl.value.isPlaying ? ctrl.pause() : ctrl.play();
                }),
                child: AspectRatio(
                  aspectRatio: ctrl.value.aspectRatio,
                  child: VideoPlayer(ctrl),
                ),
              )
            : const CircularProgressIndicator(color: Colors.white),
      ),
    );
  }
}
