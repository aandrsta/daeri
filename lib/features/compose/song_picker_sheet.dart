import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/theme.dart';

class SongSelection {
  final String title;
  final String artist;
  final String? artworkUrl;
  final String? previewUrl;
  final int startMs;

  const SongSelection({
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
    this.startMs = 0,
  });

  SongSelection copyWith({int? startMs}) => SongSelection(
    title: title,
    artist: artist,
    artworkUrl: artworkUrl,
    previewUrl: previewUrl,
    startMs: startMs ?? this.startMs,
  );
}

class SongPickerSheet extends StatefulWidget {
  const SongPickerSheet({super.key, this.initialTrimSong});

  final SongSelection? initialTrimSong;

  static Future<SongSelection?> show(BuildContext context) {
    return showModalBottomSheet<SongSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const SongPickerSheet(),
    );
  }

  /// Opens directly into the Instagram-style start-second trimmer for an
  /// already attached song that has a preview URL.
  static Future<SongSelection?> editStartTime(
    BuildContext context,
    SongSelection song,
  ) {
    return showModalBottomSheet<SongSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SongPickerSheet(initialTrimSong: song),
    );
  }

  @override
  State<SongPickerSheet> createState() => _SongPickerSheetState();
}

class _SongPickerSheetState extends State<SongPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _artistCtrl = TextEditingController();
  final _dio = Dio();

  Timer? _debounce;
  int _searchSeq = 0;
  bool _isLoading = false;
  bool _manualMode = false;
  String? _error;
  List<SongSelection> _results = [];

  AudioPlayer? _previewPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  int? _playingIndex;
  bool _isPreviewPlaying = false;
  bool _isPreviewLoading = false;

  // Clip trimmer state (Instagram-style start second picker)
  SongSelection? _trimmingSong;
  int _trimTotalMs = 30000;
  int _trimStartMs = 0;
  int _trimCurrentPosMs = 0;
  bool _isDraggingTrim = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialTrimSong != null) {
      _trimmingSong = widget.initialTrimSong;
      _trimStartMs = widget.initialTrimSong!.startMs;
      _trimCurrentPosMs = _trimStartMs;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _trimmingSong?.previewUrl != null) {
          _startTrimAudition(_trimmingSong!.previewUrl!, _trimStartMs);
        }
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _playerSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _previewPlayer?.dispose();
    _searchCtrl.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _dio.close();
    super.dispose();
  }

  void _ensurePlayerListeners() {
    _previewPlayer ??= AudioPlayer();
    _playerSub ??= _previewPlayer!.playerStateStream.listen((s) {
      if (!mounted) return;
      if (s.processingState == ProcessingState.completed) {
        if (_trimmingSong != null) {
          // Loop preview from chosen start second like Instagram Music Picker.
          final target = Duration(milliseconds: _trimStartMs);
          _previewPlayer?.seek(target);
          _previewPlayer?.play();
        } else {
          _previewPlayer?.seek(Duration.zero);
          _previewPlayer?.pause();
          setState(() {
            _isPreviewPlaying = false;
            _isPreviewLoading = false;
          });
        }
      } else {
        setState(() {
          _isPreviewPlaying = s.playing;
          _isPreviewLoading =
              s.processingState == ProcessingState.loading ||
              s.processingState == ProcessingState.buffering;
        });
      }
    });
    _posSub ??= _previewPlayer!.positionStream.listen((pos) {
      if (!mounted || _trimmingSong == null || _isDraggingTrim) return;
      setState(() {
        _trimCurrentPosMs = pos.inMilliseconds.clamp(0, _trimTotalMs);
      });
    });
    _durSub ??= _previewPlayer!.durationStream.listen((dur) {
      if (!mounted || dur == null || dur.inMilliseconds <= 0) return;
      setState(() {
        _trimTotalMs = dur.inMilliseconds;
        final maxStart = _maxStartMs;
        if (_trimStartMs > maxStart) {
          _trimStartMs = maxStart;
        }
      });
    });
  }

  int get _maxStartMs => (_trimTotalMs - 3000).clamp(0, _trimTotalMs);

  String _formatSec(int ms) {
    final totalSec = (ms / 1000).round().clamp(0, 5999);
    final m = totalSec ~/ 60;
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _onSearchChanged(String q) {
    _debounce?.cancel();
    final trimmed = q.trim();
    if (trimmed.isEmpty) {
      _stopPreview();
      setState(() {
        _results = [];
        _error = null;
        _isLoading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () {
      _searchSongs(trimmed);
    });
  }

  Future<void> _stopPreview() async {
    await _previewPlayer?.stop();
    if (mounted) {
      setState(() {
        _playingIndex = null;
        _isPreviewPlaying = false;
        _isPreviewLoading = false;
      });
    }
  }

  Future<void> _togglePreview(int index, String previewUrl) async {
    if (_playingIndex == index && _isPreviewPlaying) {
      await _previewPlayer?.pause();
      return;
    }
    if (_playingIndex == index && !_isPreviewPlaying && !_isPreviewLoading) {
      await _previewPlayer?.play();
      return;
    }

    _ensurePlayerListeners();

    setState(() {
      _playingIndex = index;
      _isPreviewLoading = true;
      _isPreviewPlaying = false;
    });

    try {
      await _previewPlayer!.setUrl(previewUrl);
      await _previewPlayer!.play();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _playingIndex = null;
        _isPreviewLoading = false;
        _isPreviewPlaying = false;
      });
    }
  }

  Future<void> _enterTrimMode(SongSelection song) async {
    if (song.previewUrl == null || song.previewUrl!.isEmpty) {
      await _stopPreview();
      if (mounted) Navigator.pop(context, song);
      return;
    }
    await _stopPreview();
    if (!mounted) return;
    setState(() {
      _trimmingSong = song;
      _trimStartMs = song.startMs;
      _trimCurrentPosMs = song.startMs;
      _trimTotalMs = 30000;
    });
    await _startTrimAudition(song.previewUrl!, song.startMs);
  }

  Future<void> _startTrimAudition(String url, int startMs) async {
    _ensurePlayerListeners();
    setState(() {
      _isPreviewLoading = true;
      _isPreviewPlaying = false;
    });
    try {
      final loadedDur = await _previewPlayer!.setUrl(url);
      if (!mounted) return;
      if (loadedDur != null && loadedDur.inMilliseconds > 0) {
        _trimTotalMs = loadedDur.inMilliseconds;
      }
      final clamped = startMs.clamp(0, _maxStartMs);
      _trimStartMs = clamped;
      _trimCurrentPosMs = clamped;
      await _previewPlayer!.seek(Duration(milliseconds: clamped));
      await _previewPlayer!.play();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isPreviewLoading = false;
        _isPreviewPlaying = false;
      });
    }
  }

  Future<void> _seekTrimStart(int newStartMs) async {
    final clamped = newStartMs.clamp(0, _maxStartMs);
    setState(() {
      _trimStartMs = clamped;
      _trimCurrentPosMs = clamped;
    });
    if (_previewPlayer == null) return;
    try {
      await _previewPlayer!.seek(Duration(milliseconds: clamped));
      if (!_isPreviewPlaying) {
        await _previewPlayer!.play();
      }
    } catch (_) {}
  }

  Future<void> _toggleTrimPlayPause() async {
    if (_previewPlayer == null) {
      final url = _trimmingSong?.previewUrl;
      if (url != null) {
        await _startTrimAudition(url, _trimStartMs);
      }
      return;
    }
    if (_isPreviewPlaying) {
      await _previewPlayer!.pause();
    } else {
      if (_trimCurrentPosMs < _trimStartMs ||
          _trimCurrentPosMs >= _trimTotalMs) {
        await _previewPlayer!.seek(Duration(milliseconds: _trimStartMs));
      }
      await _previewPlayer!.play();
    }
  }

  Future<List<SongSelection>> _fetchItunes(String query) async {
    // iTunes returns text/javascript instead of application/json, so decode manually.
    final res = await _dio.get<String>(
      'https://itunes.apple.com/search',
      queryParameters: {'term': query, 'entity': 'song', 'limit': 15},
      options: Options(responseType: ResponseType.plain),
    );
    final decoded = jsonDecode(res.data ?? '{}') as Map<String, dynamic>;
    final raw = (decoded['results'] as List?) ?? const [];
    return raw.map((item) {
      final map = item as Map<String, dynamic>;
      return SongSelection(
        title: (map['trackName'] as String?) ?? 'unknown',
        artist: (map['artistName'] as String?) ?? 'unknown',
        artworkUrl: map['artworkUrl100'] as String?,
        previewUrl: map['previewUrl'] as String?,
      );
    }).toList();
  }

  Future<List<SongSelection>> _fetchDeezer(String query) async {
    final res = await _dio.get<Map<String, dynamic>>(
      'https://api.deezer.com/search',
      queryParameters: {'q': query, 'limit': 15},
    );
    final raw = (res.data?['data'] as List?) ?? const [];
    return raw.map((item) {
      final map = item as Map<String, dynamic>;
      final artistMap = map['artist'] as Map<String, dynamic>?;
      final albumMap = map['album'] as Map<String, dynamic>?;
      return SongSelection(
        title: (map['title'] as String?) ?? 'unknown',
        artist: (artistMap?['name'] as String?) ?? 'unknown',
        artworkUrl: albumMap?['cover_medium'] as String?,
        previewUrl: map['preview'] as String?,
      );
    }).toList();
  }

  Future<void> _searchSongs(String query) async {
    final seq = ++_searchSeq;
    await _stopPreview();
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      List<SongSelection> songs;
      try {
        songs = await _fetchItunes(query);
      } catch (_) {
        songs = await _fetchDeezer(query);
      }
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = songs;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _isLoading = false;
        _error = 'could not search right now — try manual input';
      });
    }
  }

  List<double> _waveformHeights(String seedText) {
    final seed = seedText.codeUnits.fold<int>(17, (a, b) => a * 31 + b);
    final rng = Random(seed);
    return List<double>.generate(36, (i) {
      final wave = 0.35 + 0.3 * sin(i * 0.45).abs();
      return (wave + rng.nextDouble() * 0.35).clamp(0.22, 1.0);
    });
  }

  Widget _buildTrimmerView(BuildContext context) {
    final song = _trimmingSong!;
    final bars = _waveformHeights('${song.title}-${song.artist}');
    final maxStartSec = (_maxStartMs / 1000).floor().clamp(0, 30);
    final startSec = (_trimStartMs / 1000).round().clamp(0, maxStartSec);
    final totalSec = (_trimTotalMs / 1000).round().clamp(1, 60);
    final progressRatio = _trimTotalMs > 0
        ? (_trimCurrentPosMs / _trimTotalMs).clamp(0.0, 1.0)
        : 0.0;
    final startRatio = _trimTotalMs > 0
        ? (_trimStartMs / _trimTotalMs).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: AppColors.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Row(
          children: [
            if (widget.initialTrimSong == null)
              IconButton(
                onPressed: () async {
                  await _stopPreview();
                  if (!mounted) return;
                  setState(() => _trimmingSong = null);
                },
                icon: const Icon(CupertinoIcons.back, size: 20),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
              ),
            Expanded(
              child: Text(
                'choose start time 🎵',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.lavender.withAlpha(70),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'starts at ${_formatSec(startSec * 1000)}',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.lavenderDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Selected song card
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: song.artworkUrl != null
                    ? Image.network(
                        song.artworkUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _ArtworkFallback(),
                      )
                    : _ArtworkFallback(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title.toLowerCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist.toLowerCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _toggleTrimPlayPause,
                icon: _isPreviewLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.lavenderDark,
                        ),
                      )
                    : Icon(
                        _isPreviewPlaying
                            ? CupertinoIcons.pause_circle_fill
                            : CupertinoIcons.play_circle_fill,
                        color: AppColors.lavenderDark,
                        size: 32,
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Instagram-style waveform + draggable start indicator
        Container(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
          decoration: BoxDecoration(
            color: AppColors.lavender.withAlpha(32),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.lavender.withAlpha(110)),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 54,
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (d) {
                        final ratio = (d.localPosition.dx / constraints.maxWidth)
                            .clamp(0.0, 1.0);
                        final sec = ((ratio * _trimTotalMs) / 1000)
                            .round()
                            .clamp(0, maxStartSec);
                        _seekTrimStart(sec * 1000);
                      },
                      onHorizontalDragStart: (_) =>
                          setState(() => _isDraggingTrim = true),
                      onHorizontalDragUpdate: (d) {
                        final ratio = (d.localPosition.dx / constraints.maxWidth)
                            .clamp(0.0, 1.0);
                        final sec = ((ratio * _trimTotalMs) / 1000)
                            .round()
                            .clamp(0, maxStartSec);
                        setState(() {
                          _trimStartMs = sec * 1000;
                          _trimCurrentPosMs = _trimStartMs;
                        });
                      },
                      onHorizontalDragEnd: (_) {
                        setState(() => _isDraggingTrim = false);
                        _seekTrimStart(_trimStartMs);
                      },
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(bars.length, (i) {
                          final barRatio = i / (bars.length - 1);
                          final isAfterStart = barRatio >= startRatio;
                          final isPlayed =
                              barRatio >= startRatio &&
                              barRatio <= progressRatio;
                          final barColor = isPlayed
                              ? AppColors.roseDark
                              : isAfterStart
                              ? AppColors.lavenderDark.withAlpha(155)
                              : AppColors.divider;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            width: 4.2,
                            height: 12 + (bars[i] * 38),
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  activeTrackColor: AppColors.lavenderDark,
                  inactiveTrackColor: AppColors.divider,
                  thumbColor: AppColors.roseDark,
                  overlayColor: AppColors.dustyRose.withAlpha(70),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 8,
                  ),
                ),
                child: Slider(
                  value: startSec.toDouble(),
                  min: 0,
                  max: maxStartSec > 0 ? maxStartSec.toDouble() : 1,
                  divisions: maxStartSec > 0 ? maxStartSec : 1,
                  onChangeStart: (_) => setState(() => _isDraggingTrim = true),
                  onChanged: (v) {
                    final sec = v.round().clamp(0, maxStartSec);
                    setState(() {
                      _trimStartMs = sec * 1000;
                      _trimCurrentPosMs = _trimStartMs;
                    });
                  },
                  onChangeEnd: (v) {
                    setState(() => _isDraggingTrim = false);
                    _seekTrimStart(v.round() * 1000);
                  },
                ),
              ),
              Row(
                children: [
                  Text(
                    '0:00',
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  _StepSecondChip(
                    label: '-1s',
                    onTap: startSec > 0
                        ? () => _seekTrimStart((startSec - 1) * 1000)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatSec(startSec * 1000)} / ${_formatSec(totalSec * 1000)}',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StepSecondChip(
                    label: '+1s',
                    onTap: startSec < maxStartSec
                        ? () => _seekTrimStart((startSec + 1) * 1000)
                        : null,
                  ),
                  const Spacer(),
                  Text(
                    _formatSec(totalSec * 1000),
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'slide or tap the bars to pick which second the song starts from',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () {
            _previewPlayer?.stop();
            Navigator.pop(
              context,
              song.copyWith(startMs: startSec * 1000),
            );
          },
          style: ElevatedButton.styleFrom(
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(
            startSec > 0
                ? 'attach from ${_formatSec(startSec * 1000)}'
                : 'attach from beginning',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    if (_trimmingSong != null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 22),
        child: _buildTrimmerView(context),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  'add song 🎵',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _manualMode = !_manualMode),
                  child: Text(
                    _manualMode ? 'search online' : 'enter manually',
                    style: const TextStyle(color: AppColors.roseDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_manualMode) ...[
              TextField(
                controller: _titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'song title...'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _artistCtrl,
                decoration: const InputDecoration(hintText: 'artist name...'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  final t = _titleCtrl.text.trim();
                  final a = _artistCtrl.text.trim();
                  if (t.isEmpty) return;
                  Navigator.pop(
                    context,
                    SongSelection(
                      title: t,
                      artist: a.isEmpty ? 'unknown artist' : a,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('attach song'),
              ),
            ] else ...[
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: const InputDecoration(
                  hintText: 'search song or artist...',
                  prefixIcon: Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: AppColors.textHint,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          style: AppTextStyles.caption,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : _results.isEmpty
                    ? Center(
                        child: Text(
                          _searchCtrl.text.trim().isEmpty
                              ? 'type a song or artist to search ✨'
                              : 'no songs found',
                          style: AppTextStyles.caption,
                        ),
                      )
                    : ListView.separated(
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (_, i) {
                          final song = _results[i];
                          final hasPreview =
                              song.previewUrl != null &&
                              song.previewUrl!.isNotEmpty;
                          final isThisRow = _playingIndex == i;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            tileColor: AppColors.scaffoldBg,
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: song.artworkUrl != null
                                  ? Image.network(
                                      song.artworkUrl!,
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _ArtworkFallback(),
                                    )
                                  : _ArtworkFallback(),
                            ),
                            title: Text(
                              song.title.toLowerCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.labelLarge,
                            ),
                            subtitle: Text(
                              song.artist.toLowerCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption,
                            ),
                            trailing: hasPreview
                                ? IconButton(
                                    onPressed: () =>
                                        _togglePreview(i, song.previewUrl!),
                                    icon: isThisRow && _isPreviewLoading
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.lavenderDark,
                                            ),
                                          )
                                        : Icon(
                                            isThisRow && _isPreviewPlaying
                                                ? CupertinoIcons
                                                      .pause_circle_fill
                                                : CupertinoIcons
                                                      .play_circle_fill,
                                            color: AppColors.lavenderDark,
                                            size: 26,
                                          ),
                                    visualDensity: VisualDensity.compact,
                                  )
                                : null,
                            onTap: () => _enterTrimMode(song),
                          );
                        },
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepSecondChip extends StatelessWidget {
  const _StepSecondChip({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: onTap != null
              ? AppColors.cardBg
              : AppColors.cardBg.withAlpha(110),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: onTap != null ? AppColors.lavenderDark : AppColors.divider,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: onTap != null ? AppColors.lavenderDark : AppColors.textHint,
          ),
        ),
      ),
    );
  }
}

class _ArtworkFallback extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      color: AppColors.lavender.withAlpha(80),
      child: const Icon(
        CupertinoIcons.music_note_2,
        size: 18,
        color: AppColors.lavenderDark,
      ),
    );
  }
}
