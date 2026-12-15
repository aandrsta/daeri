import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Compact pastel voice-note player pill used in compose preview, feed cards,
/// and daets detail.
class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({
    super.key,
    required this.filePath,
    this.durationMs,
    this.onRemove,
  });

  final String filePath;
  final int? durationMs;
  final VoidCallback? onRemove;

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;
  bool _isPlaying = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.durationMs != null && widget.durationMs! > 0) {
      _total = Duration(milliseconds: widget.durationMs!);
    }
    _stateSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        _player.seek(Duration.zero);
        _player.pause();
        setState(() {
          _isPlaying = false;
          _position = Duration.zero;
        });
      } else {
        setState(() => _isPlaying = state.playing);
      }
    });
    _posSub = _player.positionStream.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (!File(widget.filePath).existsSync()) return;
    if (!_loaded) {
      final d = await _player.setFilePath(widget.filePath);
      if (d != null && mounted) {
        setState(() => _total = d);
      }
      _loaded = true;
    }
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  String _fmt(Duration d) {
    final totalSecs = d.inSeconds;
    final mins = totalSecs ~/ 60;
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _total.inMilliseconds > 0
        ? (_position.inMilliseconds / _total.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;
    final displayDuration = _isPlaying || _position > Duration.zero
        ? _position
        : _total;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.dustyRose.withAlpha(38),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.dustyRose.withAlpha(110)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColors.dustyRose,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying
                    ? CupertinoIcons.pause_fill
                    : CupertinoIcons.play_fill,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: AppColors.dustyRose.withAlpha(55),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.roseDark,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.mic_fill,
                      size: 11,
                      color: AppColors.roseDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'voice note · ${_fmt(displayDuration)}',
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: context.daeriColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.onRemove != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () {
                _player.stop();
                widget.onRemove!();
              },
              child: Icon(
                CupertinoIcons.xmark_circle_fill,
                size: 18,
                color: context.daeriColors.textHint,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
