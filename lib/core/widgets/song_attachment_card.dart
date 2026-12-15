import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/media_storage.dart';
import 'daeri_cached_image.dart';

/// Compact pastel song card used in compose preview, feed cards, and daets detail.
class SongAttachmentCard extends StatefulWidget {
  const SongAttachmentCard({
    super.key,
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
    this.startMs = 0,
    this.endMs,
    this.onEditStart,
    this.onRemove,
  });

  final String title;
  final String artist;
  final String? artworkUrl;
  final String? previewUrl;
  final int startMs;
  final int? endMs;
  final VoidCallback? onEditStart;
  final VoidCallback? onRemove;

  @override
  State<SongAttachmentCard> createState() => _SongAttachmentCardState();
}

class _SongAttachmentCardState extends State<SongAttachmentCard> {
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _sub;
  StreamSubscription<Duration>? _posSub;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _loaded = false;

  @override
  void didUpdateWidget(covariant SongAttachmentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.previewUrl != widget.previewUrl ||
        oldWidget.startMs != widget.startMs ||
        oldWidget.endMs != widget.endMs) {
      _player?.stop();
      _loaded = false;
      _isPlaying = false;
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _posSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    final url = widget.previewUrl;
    if (url == null || url.isEmpty) return;

    _player ??= AudioPlayer();
    _sub ??= _player!.playerStateStream.listen((s) {
      if (!mounted) return;
      if (s.processingState == ProcessingState.completed) {
        _player!.seek(Duration(milliseconds: widget.startMs));
        _player!.pause();
        setState(() {
          _isPlaying = false;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isPlaying = s.playing;
          _isLoading =
              s.processingState == ProcessingState.loading ||
              s.processingState == ProcessingState.buffering;
        });
      }
    });

    _posSub ??= _player!.positionStream.listen((pos) {
      final end = widget.endMs;
      if (end != null && end > widget.startMs && pos.inMilliseconds >= end) {
        _player!.seek(Duration(milliseconds: widget.startMs));
        _player!.pause();
        if (mounted) {
          setState(() {
            _isPlaying = false;
            _isLoading = false;
          });
        }
      }
    });

    try {
      if (!_loaded) {
        setState(() => _isLoading = true);
        if (MediaStorage.isRemoteUrl(url)) {
          await _player!.setUrl(url);
        } else {
          await _player!.setFilePath(url);
        }
        if (widget.startMs > 0) {
          await _player!.seek(Duration(milliseconds: widget.startMs));
        }
        _loaded = true;
      }
      if (_isPlaying) {
        await _player!.pause();
      } else {
        await _player!.play();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isPlaying = false;
      });
    }
  }

  String _formatStart(int ms) {
    final totalSec = (ms / 1000).round().clamp(0, 5999);
    final m = totalSec ~/ 60;
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final hasArtwork =
        widget.artworkUrl != null && widget.artworkUrl!.isNotEmpty;
    final hasPreview =
        widget.previewUrl != null && widget.previewUrl!.isNotEmpty;
    final hasRange = widget.endMs != null && widget.endMs! > widget.startMs;
    final subtitleText = hasRange
        ? '${widget.artist.toLowerCase()} · ${_formatStart(widget.startMs)} - ${_formatStart(widget.endMs!)}'
        : (widget.startMs > 0
              ? '${widget.artist.toLowerCase()} · from ${_formatStart(widget.startMs)}'
              : widget.artist.toLowerCase());

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.lavender.withAlpha(42),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.lavender.withAlpha(120)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: hasArtwork
                ? DaeriCachedImage(
                    source: widget.artworkUrl!,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    placeholder: _ArtworkPlaceholder(),
                  )
                : _ArtworkPlaceholder(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.title.toLowerCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: context.daeriColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (hasPreview && widget.onEditStart != null)
            IconButton(
              onPressed: () {
                _player?.stop();
                widget.onEditStart!();
              },
              tooltip: 'change start second',
              icon: const Icon(
                CupertinoIcons.slider_horizontal_3,
                size: 18,
                color: AppColors.lavenderDark,
              ),
              visualDensity: VisualDensity.compact,
            ),
          if (hasPreview)
            IconButton(
              onPressed: _togglePlay,
              icon: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.lavenderDark,
                      ),
                    )
                  : Icon(
                      _isPlaying
                          ? CupertinoIcons.pause_circle_fill
                          : CupertinoIcons.play_circle_fill,
                      color: AppColors.lavenderDark,
                      size: 28,
                    ),
              visualDensity: VisualDensity.compact,
            ),
          if (widget.onRemove != null)
            IconButton(
              onPressed: () {
                _player?.stop();
                widget.onRemove!();
              },
              icon: Icon(
                CupertinoIcons.xmark_circle_fill,
                size: 18,
                color: context.daeriColors.textHint,
              ),
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}

class _ArtworkPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      color: AppColors.lavender.withAlpha(90),
      child: const Icon(
        CupertinoIcons.music_note_2,
        color: AppColors.lavenderDark,
        size: 20,
      ),
    );
  }
}
