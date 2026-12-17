import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/media_storage.dart';
import '../../core/widgets/tweet_card.dart';
import '../../core/widgets/widgets.dart';

/// Automatic nostalgic cassette mixtape built from all songs attached to
/// Daets and Replies, respecting each song's dynamic trimmed range.
class MixtapeScreen extends StatefulWidget {
  const MixtapeScreen({super.key});

  @override
  State<MixtapeScreen> createState() => _MixtapeScreenState();
}

class _MixtapeScreenState extends State<MixtapeScreen> {
  AudioPlayer? _player;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<PlayerState>? _stateSub;

  String? _monthFilter; // null = all time, else 'yyyy-MM'
  int _activeIdx = 0;
  bool _isPlaying = false;
  bool _isLoadingTrack = false;
  int _positionMs = 0;
  int _clipDurationMs = 15000;
  List<MixtapeTrack> _currentQueue = const [];

  AudioPlayer _ensurePlayer() {
    if (_player != null) return _player!;
    final p = AudioPlayer();
    _player = p;
    _stateSub = p.playerStateStream.listen((state) {
      if (!mounted) return;
      final playing = state.playing &&
          state.processingState != ProcessingState.completed;
      if (state.processingState == ProcessingState.completed) {
        _advanceTrack();
        return;
      }
      setState(() => _isPlaying = playing);
    });
    _posSub = p.positionStream.listen((pos) {
      if (!mounted || _currentQueue.isEmpty) return;
      final safeIdx = _activeIdx.clamp(0, _currentQueue.length - 1);
      final track = _currentQueue[safeIdx];
      final startMs = track.startMs;
      final endMs = track.endMs;
      final elapsed = (pos.inMilliseconds - startMs).clamp(0, _clipDurationMs);
      if (endMs != null && pos.inMilliseconds >= endMs && _isPlaying) {
        _advanceTrack();
        return;
      }
      setState(() => _positionMs = elapsed);
    });
    return p;
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _stateSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _playTrackAt(List<MixtapeTrack> queue, int index) async {
    if (queue.isEmpty) return;
    final targetIdx = index.clamp(0, queue.length - 1);
    final track = queue[targetIdx];
    _currentQueue = queue;

    if (!track.hasPlayablePreview) {
      setState(() {
        _activeIdx = targetIdx;
        _isPlaying = false;
        _isLoadingTrack = false;
        _positionMs = 0;
      });
      await _player?.stop();
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'this song has no audio preview',
          type: DaeriToastType.info,
        );
      }
      return;
    }

    setState(() {
      _activeIdx = targetIdx;
      _isLoadingTrack = true;
      _positionMs = 0;
    });

    try {
      final player = _ensurePlayer();
      await player.stop();
      final totalDur = MediaStorage.isRemoteUrl(track.previewUrl)
          ? await player.setUrl(track.previewUrl!)
          : await player.setFilePath(track.previewUrl!);
      final totalMs = totalDur?.inMilliseconds ?? 30000;
      final startMs =
          track.startMs.clamp(0, math.max(0, totalMs - 1000)).toInt();
      final endMs =
          (track.endMs ?? totalMs).clamp(startMs + 1000, totalMs).toInt();
      if (!mounted) return;
      setState(() {
        _clipDurationMs = math.max(1000, endMs - startMs);
        _isLoadingTrack = false;
      });
      await player.seek(Duration(milliseconds: startMs));
      await player.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingTrack = false;
          _isPlaying = false;
        });
        DaeriToast.show(
          context,
          message: MediaStorage.isRemoteUrl(track.previewUrl)
              ? 'could not stream preview — check internet connection'
              : 'could not play local audio file',
          type: DaeriToastType.info,
        );
      }
    }
  }

  Future<void> _togglePlay(List<MixtapeTrack> queue) async {
    if (queue.isEmpty) return;
    if (_isPlaying) {
      await _player?.pause();
      return;
    }
    final safeIdx = _activeIdx.clamp(0, queue.length - 1);
    final player = _player;
    if (player != null &&
        _currentQueue.isNotEmpty &&
        safeIdx < _currentQueue.length &&
        _currentQueue[safeIdx].id == queue[safeIdx].id &&
        player.processingState != ProcessingState.idle &&
        player.processingState != ProcessingState.completed) {
      await player.play();
    } else {
      await _playTrackAt(queue, safeIdx);
    }
  }

  Future<void> _advanceTrack({int delta = 1}) async {
    if (_currentQueue.isEmpty) return;
    final len = _currentQueue.length;
    for (var step = 1; step <= len; step++) {
      final nextIdx = (_activeIdx + (delta * step) + len * 2) % len;
      if (_currentQueue[nextIdx].hasPlayablePreview) {
        await _playTrackAt(_currentQueue, nextIdx);
        return;
      }
    }
    await _player?.stop();
    if (mounted) setState(() => _isPlaying = false);
  }

  String _formatMs(int ms) {
    final secs = (ms / 1000).floor().clamp(0, 3600);
    final m = secs ~/ 60;
    final s = secs % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final c = context.daeriColors;
    final allTracks = journal.mixtapeTracks;

    final months = <String>[];
    for (final t in allTracks) {
      final key = DateFormat('yyyy-MM').format(t.createdAt);
      if (!months.contains(key)) months.add(key);
    }

    final filtered = _monthFilter == null
        ? allTracks
        : allTracks
            .where((t) => DateFormat('yyyy-MM').format(t.createdAt) == _monthFilter)
            .toList(growable: false);

    final safeIdx = filtered.isEmpty
        ? 0
        : _activeIdx.clamp(0, filtered.length - 1);
    final activeTrack = filtered.isEmpty ? null : filtered[safeIdx];
    final progress = _clipDurationMs > 0
        ? (_positionMs / _clipDurationMs).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('daeri mixtape'),
      ),
      body: allTracks.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: DaeriEmptyState(
                  emoji: '📼',
                  title: 'your mixtape is empty',
                  subtitle:
                      'attach songs to your daets or replies and they will automatically collect here as a playable soundtrack.',
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              children: [
                // Month filter strip
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DaeriFilterChip(
                        label: 'all time (${allTracks.length})',
                        selected: _monthFilter == null,
                        onTap: () => setState(() {
                          _monthFilter = null;
                          _activeIdx = 0;
                        }),
                      ),
                      const SizedBox(width: 6),
                      for (final m in months) ...[
                        DaeriFilterChip(
                          label: DateFormat('MMM yyyy')
                              .format(DateTime.parse('$m-01'))
                              .toLowerCase(),
                          selected: _monthFilter == m,
                          onTap: () => setState(() {
                            _monthFilter = m;
                            _activeIdx = 0;
                          }),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (activeTrack != null) ...[
                  // Cozy Cassette Deck Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: c.isDark
                            ? [AppColors.darkCard, AppColors.darkSurfaceAlt]
                            : [AppColors.mixtapeBlushStart, AppColors.cream],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.dustyRose.withAlpha(c.isDark ? 95 : 170),
                        width: 1.3,
                      ),
                    ),
                    child: Column(
                      children: [
                        // Retro Cassette Visual
                        SizedBox(
                          height: 112,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _CassettePainter(
                              isDark: c.isDark,
                              progress: progress,
                              isPlaying: _isPlaying,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'side a · track ${safeIdx + 1}/${filtered.length}',
                                        style: AppTextStyles.caption.copyWith(
                                          color: c.roseText,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        DateFormat('d MMM yyyy')
                                            .format(activeTrack.createdAt)
                                            .toLowerCase(),
                                        style: AppTextStyles.caption.copyWith(
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    activeTrack.title.toLowerCase(),
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    activeTrack.artist.toLowerCase(),
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 5,
                            backgroundColor: c.divider,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.roseDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatMs(_positionMs),
                              style: AppTextStyles.caption,
                            ),
                            Text(
                              activeTrack.endMs != null
                                  ? 'clip ${_formatMs(activeTrack.startMs)} - ${_formatMs(activeTrack.endMs!)}'
                                  : _formatMs(_clipDurationMs),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: filtered.length > 1
                                  ? () {
                                      _currentQueue = filtered;
                                      _advanceTrack(delta: -1);
                                    }
                                  : null,
                              icon: const Icon(CupertinoIcons.backward_fill),
                            ),
                            const SizedBox(width: 12),
                            GestureDetector(
                              onTap: _isLoadingTrack
                                  ? null
                                  : () => _togglePlay(filtered),
                              child: Container(
                                width: 54,
                                height: 54,
                                decoration: const BoxDecoration(
                                  color: AppColors.roseDark,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: _isLoadingTrack
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        _isPlaying
                                            ? CupertinoIcons.pause_fill
                                            : CupertinoIcons.play_fill,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              onPressed: filtered.length > 1
                                  ? () {
                                      _currentQueue = filtered;
                                      _advanceTrack(delta: 1);
                                    }
                                  : null,
                              icon: const Icon(CupertinoIcons.forward_fill),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Accompanying Daet memory snippet
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              context.push('/tweet/${activeTrack.entryId}'),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: c.cardBg.withAlpha(c.isDark ? 190 : 225),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: c.divider),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (findMoodMeta(activeTrack.moodId) !=
                                        null) ...[
                                      Text(
                                        findMoodMeta(activeTrack.moodId)!.emoji,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    Expanded(
                                      child: Text(
                                        activeTrack.body.isEmpty
                                            ? '(song memory)'
                                            : activeTrack.body,
                                        style: AppTextStyles.bodyMedium,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      CupertinoIcons.chevron_right,
                                      size: 14,
                                      color: c.textHint,
                                    ),
                                  ],
                                ),
                                if (activeTrack.locationName != null &&
                                    activeTrack.locationName!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  LocationBadgePill(
                                    location: LocationAttachment(
                                      name: activeTrack.locationName!,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'tracks (${filtered.length})',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...filtered.asMap().entries.map((indexed) {
                    final idx = indexed.key;
                    final track = indexed.value;
                    final isCurrent = idx == safeIdx;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _playTrackAt(filtered, idx),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? AppColors.dustyRose.withAlpha(
                                    c.isDark ? 45 : 70,
                                  )
                                : c.cardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isCurrent ? AppColors.roseDark : c.divider,
                            ),
                          ),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: track.artworkUrl != null &&
                                          track.artworkUrl!.isNotEmpty
                                      ? DaeriCachedImage(
                                          source: track.artworkUrl!,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          color: AppColors.lavender.withAlpha(80),
                                          alignment: Alignment.center,
                                          child: const Icon(
                                            CupertinoIcons.music_note_2,
                                            size: 18,
                                            color: AppColors.lavenderDark,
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
                                      track.title.toLowerCase(),
                                      style: AppTextStyles.labelLarge.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${track.artist.toLowerCase()} · ${DateFormat('d MMM').format(track.createdAt).toLowerCase()}',
                                      style: AppTextStyles.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (!track.hasPlayablePreview)
                                DaeriChip(
                                  label: 'text only',
                                  color: c.surfaceAlt,
                                  textColor: c.textHint,
                                )
                              else
                                Icon(
                                  isCurrent && _isPlaying
                                      ? CupertinoIcons.waveform
                                      : CupertinoIcons.play_circle,
                                  size: 20,
                                  color: isCurrent
                                      ? AppColors.roseDark
                                      : c.textHint,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}

class _CassettePainter extends CustomPainter {
  const _CassettePainter({
    required this.isDark,
    required this.progress,
    required this.isPlaying,
  });

  final bool isDark;
  final double progress;
  final bool isPlaying;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()..color = isDark ? AppColors.mixtapeBodyDark : Colors.white.withAlpha(220),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = AppColors.dustyRose.withAlpha(isDark ? 95 : 170)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Bottom tape spool window
    final windowRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.22, size.height - 34, size.width * 0.56, 22),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      windowRect,
      Paint()
        ..color = isDark
            ? AppColors.mixtapeWindowDark
            : AppColors.dustyRose.withAlpha(65),
    );

    final reelPaint = Paint()
      ..color = isPlaying ? AppColors.roseDark : AppColors.textHint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final leftCenter = Offset(size.width * 0.34, size.height - 23);
    final rightCenter = Offset(size.width * 0.66, size.height - 23);
    canvas.drawCircle(leftCenter, 7, reelPaint);
    canvas.drawCircle(rightCenter, 7, reelPaint);

    // Spoke angle responds to playback progress
    final angle = progress * math.pi * 8;
    for (final center in [leftCenter, rightCenter]) {
      for (var i = 0; i < 3; i++) {
        final a = angle + (i * math.pi * 2 / 3);
        canvas.drawLine(
          center,
          Offset(center.dx + math.cos(a) * 5.5, center.dy + math.sin(a) * 5.5),
          reelPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CassettePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.isDark != isDark;
}
