import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../core/theme/theme.dart';
import '../../core/utils/daeri_cache.dart';
import '../../core/utils/media_storage.dart';
import '../../core/widgets/widgets.dart';

enum _SongPickerMode { search, local, manual }

class SongSelection {
  final String title;
  final String artist;
  final String? artworkUrl;
  final String? previewUrl;
  final int startMs;
  final int? endMs;

  const SongSelection({
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
    this.startMs = 0,
    this.endMs,
  });

  SongSelection copyWith({int? startMs, int? endMs}) => SongSelection(
    title: title,
    artist: artist,
    artworkUrl: artworkUrl,
    previewUrl: previewUrl,
    startMs: startMs ?? this.startMs,
    endMs: endMs ?? this.endMs,
  );
}

class SongPickerSheet extends StatefulWidget {
  const SongPickerSheet({super.key, this.initialTrimSong});

  final SongSelection? initialTrimSong;

  static Future<SongSelection?> show(BuildContext context) {
    return showModalBottomSheet<SongSelection>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const SongPickerSheet(),
    );
  }

  /// Extracts a readable `(title, artist)` pair from a local audio file path
  /// such as `Yung Kai - Blue.mp3` or `01 - Laufey - From The Start.m4a`.
  static ({String title, String artist}) parseAudioFileName(String filePath) {
    final normalized = filePath.replaceAll('\\', '/');
    var base = p.posix.basenameWithoutExtension(normalized).trim();
    // Strip common leading track numbers like "01. " or "01 - "
    base = base.replaceFirst(RegExp(r'^\d{1,3}\s*[-._)]\s*'), '').trim();
    base = base.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (base.isEmpty) {
      return (title: 'untitled song', artist: 'local audio');
    }
    final sepIdx = base.indexOf(' - ');
    if (sepIdx > 0 && sepIdx + 3 < base.length) {
      final left = base.substring(0, sepIdx).trim();
      final right = base.substring(sepIdx + 3).trim();
      if (left.isNotEmpty && right.isNotEmpty) {
        return (title: right, artist: left);
      }
    }
    return (title: base, artist: 'local audio');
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
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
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
  _SongPickerMode _mode = _SongPickerMode.search;
  String? _error;
  List<SongSelection> _results = [];

  // Local full-audio import state
  String? _localAudioPath;
  String? _localAudioFileName;
  String? _localArtworkPath;
  bool _importingLocalAudio = false;

  AudioPlayer? _previewPlayer;
  StreamSubscription<PlayerState>? _playerSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration?>? _durSub;
  int? _playingIndex;
  bool _isPreviewPlaying = false;
  bool _isPreviewLoading = false;

  // Dynamic range clip trimmer state (resizable start & end rectangular window)
  static const int _minClipMs = 3000;
  SongSelection? _trimmingSong;
  int _trimTotalMs = 30000;
  int _trimStartMs = 0;
  int _trimEndMs = 15000;
  int _trimCurrentPosMs = 0;
  bool _isDraggingTrim = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialTrimSong != null) {
      _trimmingSong = widget.initialTrimSong;
      _trimStartMs = widget.initialTrimSong!.startMs;
      _trimEndMs = widget.initialTrimSong!.endMs ??
          (_trimStartMs + 15000).clamp(_minClipMs, _trimTotalMs);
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
      final ms = pos.inMilliseconds.clamp(0, _trimTotalMs);
      if (ms >= _trimEndMs && _trimEndMs > _trimStartMs) {
        _previewPlayer?.seek(Duration(milliseconds: _trimStartMs));
        setState(() => _trimCurrentPosMs = _trimStartMs);
        return;
      }
      setState(() {
        _trimCurrentPosMs = ms;
      });
    });
    _durSub ??= _previewPlayer!.durationStream.listen((dur) {
      if (!mounted || dur == null || dur.inMilliseconds <= 0) return;
      setState(() {
        final previousTotal = _trimTotalMs;
        _trimTotalMs = dur.inMilliseconds;
        final defaultSpan = _trimTotalMs > 60000 ? 30000 : 15000;
        final hadNoExplicitEnd = _trimmingSong?.endMs == null &&
            previousTotal == 30000 &&
            _trimTotalMs > 30000;
        if (hadNoExplicitEnd ||
            _trimEndMs > _trimTotalMs ||
            _trimEndMs <= _trimStartMs) {
          _trimEndMs =
              (_trimStartMs + defaultSpan).clamp(_minClipMs, _trimTotalMs);
        }
        final maxStart = (_trimEndMs - _minClipMs).clamp(0, _trimTotalMs);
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
      if (MediaStorage.isRemoteUrl(previewUrl)) {
        await _previewPlayer!.setUrl(previewUrl);
      } else {
        await _previewPlayer!.setFilePath(previewUrl);
      }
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
      _trimTotalMs = 30000;
      _trimEndMs = song.endMs ??
          (song.startMs + 15000).clamp(_minClipMs, _trimTotalMs);
      _trimCurrentPosMs = song.startMs;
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
      final loadedDur = MediaStorage.isRemoteUrl(url)
          ? await _previewPlayer!.setUrl(url)
          : await _previewPlayer!.setFilePath(url);
      if (!mounted) return;
      if (loadedDur != null && loadedDur.inMilliseconds > 0) {
        _trimTotalMs = loadedDur.inMilliseconds;
        final defaultSpan = _trimTotalMs > 60000 ? 30000 : 15000;
        if (_trimmingSong?.endMs == null ||
            _trimEndMs > _trimTotalMs ||
            _trimEndMs <= _trimStartMs) {
          _trimEndMs =
              (startMs + defaultSpan).clamp(_minClipMs, _trimTotalMs);
        }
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

    final cacheKey = 'song_search:${query.trim().toLowerCase()}';
    final cached = await DaeriCacheService.instance.getJson(
      cacheKey,
      ttl: const Duration(hours: 24),
    );
    if (cached is List && cached.isNotEmpty) {
      if (!mounted || seq != _searchSeq) return;
      final songs = cached
          .whereType<Map<String, dynamic>>()
          .map(
            (m) => SongSelection(
              title: (m['title'] as String?) ?? 'unknown',
              artist: (m['artist'] as String?) ?? 'unknown',
              artworkUrl: m['artworkUrl'] as String?,
              previewUrl: m['previewUrl'] as String?,
            ),
          )
          .toList();
      setState(() {
        _results = songs;
        _isLoading = false;
      });
      return;
    }

    try {
      List<SongSelection> songs;
      try {
        songs = await _fetchItunes(query);
      } catch (_) {
        songs = await _fetchDeezer(query);
      }
      if (songs.isNotEmpty) {
        await DaeriCacheService.instance.putJson(
          cacheKey,
          songs
              .map(
                (s) => {
                  'title': s.title,
                  'artist': s.artist,
                  'artworkUrl': s.artworkUrl,
                  'previewUrl': s.previewUrl,
                },
              )
              .toList(),
        );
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

  Future<void> _pickLocalAudioFile() async {
    setState(() => _importingLocalAudio = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['mp3', 'm4a', 'wav', 'aac', 'ogg', 'flac', 'opus'],
      );
      final rawPath = picked.firstOrNull?.path;
      if (rawPath == null || rawPath.isEmpty) {
        if (mounted) setState(() => _importingLocalAudio = false);
        return;
      }
      final persisted = await MediaStorage.persistFile(rawPath);
      final parsed = SongPickerSheet.parseAudioFileName(rawPath);
      if (!mounted) return;
      setState(() {
        _localAudioPath = persisted.path;
        _localAudioFileName = p.basename(rawPath);
        _titleCtrl.text = parsed.title;
        _artistCtrl.text = parsed.artist;
        _importingLocalAudio = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _importingLocalAudio = false);
      DaeriToast.show(
        context,
        message: 'could not import audio file',
        type: DaeriToastType.error,
      );
    }
  }

  Future<void> _pickLocalArtwork() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;
      final persisted = await MediaStorage.persistFile(picked.path);
      if (!mounted) return;
      setState(() => _localArtworkPath = persisted.path);
    } catch (_) {}
  }

  void _shiftTrimRange(int deltaMs) {
    final span = _trimEndMs - _trimStartMs;
    final nextStart = (_trimStartMs + deltaMs).clamp(0, _trimTotalMs - span);
    setState(() {
      _trimStartMs = nextStart;
      _trimEndMs = nextStart + span;
    });
    _seekTrimStart(nextStart);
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
              color: context.daeriColors.divider,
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
                'trim song clip',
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
                '${_formatSec(_trimStartMs)} - ${_formatSec(_trimEndMs)} (${((_trimEndMs - _trimStartMs) / 1000).round()}s)',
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
            color: context.daeriColors.surfaceAlt,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.daeriColors.divider),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: song.artworkUrl != null
                    ? DaeriCachedImage(
                        source: song.artworkUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        placeholder: _ArtworkFallback(),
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

        // Dynamic rectangular range window over waveform:
        // - Drag left/right handles to resize clip duration
        // - Drag inside the rectangle to pan start & end together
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
                height: 62,
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final width = constraints.maxWidth;
                    final total = _trimTotalMs > 0 ? _trimTotalMs : 30000;
                    final endRatio = (_trimEndMs / total).clamp(0.0, 1.0);
                    final leftPx = (startRatio * width).clamp(0.0, width);
                    final rightPx = (endRatio * width).clamp(leftPx + 24, width);
                    final boxWidth = (rightPx - leftPx).clamp(24.0, width);

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Waveform bars
                        Positioned.fill(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(bars.length, (i) {
                              final barRatio = i / (bars.length - 1);
                              final inRange =
                                  barRatio >= startRatio && barRatio <= endRatio;
                              final isPlayed =
                                  inRange && barRatio <= progressRatio;
                              final barColor = isPlayed
                                  ? AppColors.roseDark
                                  : inRange
                                  ? AppColors.lavenderDark.withAlpha(180)
                                  : context.daeriColors.divider;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 90),
                                width: 4.0,
                                height: 12 + (bars[i] * 38),
                                decoration: BoxDecoration(
                                  color: barColor,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              );
                            }),
                          ),
                        ),
                        // Draggable rectangular selection window
                        Positioned(
                          left: leftPx,
                          top: 0,
                          bottom: 0,
                          width: boxWidth,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.lavender.withAlpha(45),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.roseDark,
                                width: 2,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Left resize handle
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onHorizontalDragStart: (_) =>
                                      setState(() => _isDraggingTrim = true),
                                  onHorizontalDragUpdate: (d) {
                                    final deltaMs =
                                        ((d.delta.dx / width) * total).round();
                                    final nextStart = (_trimStartMs + deltaMs)
                                        .clamp(0, _trimEndMs - _minClipMs);
                                    setState(() {
                                      _trimStartMs = nextStart;
                                      _trimCurrentPosMs = nextStart;
                                    });
                                  },
                                  onHorizontalDragEnd: (_) {
                                    setState(() => _isDraggingTrim = false);
                                    _seekTrimStart(_trimStartMs);
                                  },
                                  child: Container(
                                    width: 16,
                                    height: double.infinity,
                                    decoration: const BoxDecoration(
                                      color: AppColors.roseDark,
                                      borderRadius: BorderRadius.horizontal(
                                        left: Radius.circular(8),
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        CupertinoIcons.chevron_left,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                // Center pan area (shifts start & end together)
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onHorizontalDragStart: (_) =>
                                        setState(() => _isDraggingTrim = true),
                                    onHorizontalDragUpdate: (d) {
                                      final deltaMs =
                                          ((d.delta.dx / width) * total).round();
                                      final span = _trimEndMs - _trimStartMs;
                                      final nextStart = (_trimStartMs + deltaMs)
                                          .clamp(0, total - span);
                                      setState(() {
                                        _trimStartMs = nextStart;
                                        _trimEndMs = nextStart + span;
                                        _trimCurrentPosMs = nextStart;
                                      });
                                    },
                                    onHorizontalDragEnd: (_) {
                                      setState(() => _isDraggingTrim = false);
                                      _seekTrimStart(_trimStartMs);
                                    },
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                                // Right resize handle
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onHorizontalDragStart: (_) =>
                                      setState(() => _isDraggingTrim = true),
                                  onHorizontalDragUpdate: (d) {
                                    final deltaMs =
                                        ((d.delta.dx / width) * total).round();
                                    final nextEnd = (_trimEndMs + deltaMs)
                                        .clamp(_trimStartMs + _minClipMs, total);
                                    setState(() {
                                      _trimEndMs = nextEnd;
                                    });
                                  },
                                  onHorizontalDragEnd: (_) {
                                    setState(() => _isDraggingTrim = false);
                                    _seekTrimStart(_trimStartMs);
                                  },
                                  child: Container(
                                    width: 16,
                                    height: double.infinity,
                                    decoration: const BoxDecoration(
                                      color: AppColors.roseDark,
                                      borderRadius: BorderRadius.horizontal(
                                        right: Radius.circular(8),
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        CupertinoIcons.chevron_right,
                                        size: 11,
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
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    '0:00',
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                  const Spacer(),
                  if (_trimTotalMs > 45000) ...[
                    _StepSecondChip(
                      label: '-5s',
                      onTap: _trimStartMs >= 5000
                          ? () => _shiftTrimRange(-5000)
                          : null,
                    ),
                    const SizedBox(width: 5),
                  ],
                  _StepSecondChip(
                    label: '-1s',
                    onTap: _trimStartMs >= 1000
                        ? () => _shiftTrimRange(-1000)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_formatSec(_trimStartMs)} - ${_formatSec(_trimEndMs)}',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: context.daeriColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StepSecondChip(
                    label: '+1s',
                    onTap: _trimEndMs + 1000 <= _trimTotalMs
                        ? () => _shiftTrimRange(1000)
                        : null,
                  ),
                  if (_trimTotalMs > 45000) ...[
                    const SizedBox(width: 5),
                    _StepSecondChip(
                      label: '+5s',
                      onTap: _trimEndMs + 5000 <= _trimTotalMs
                          ? () => _shiftTrimRange(5000)
                          : null,
                    ),
                  ],
                  const Spacer(),
                  Text(
                    _formatSec(totalSec * 1000),
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  if (_trimTotalMs > 30000)
                    _StepSecondChip(
                      label: '30s clip',
                      onTap: () {
                        final end = (_trimStartMs + 30000)
                            .clamp(_minClipMs, _trimTotalMs);
                        setState(() => _trimEndMs = end);
                        _seekTrimStart(_trimStartMs);
                      },
                    ),
                  _StepSecondChip(
                    label: 'full song',
                    onTap: (_trimStartMs != 0 || _trimEndMs != _trimTotalMs)
                        ? () {
                            setState(() {
                              _trimStartMs = 0;
                              _trimEndMs = _trimTotalMs;
                            });
                            _seekTrimStart(0);
                          }
                        : null,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'drag edges to resize clip duration, or drag inside to shift range',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () {
            _previewPlayer?.stop();
            Navigator.pop(
              context,
              song.copyWith(startMs: _trimStartMs, endMs: _trimEndMs),
            );
          },
          style: ElevatedButton.styleFrom(
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(
            (_trimStartMs == 0 && _trimEndMs >= _trimTotalMs)
                ? 'attach full song (${_formatSec(_trimTotalMs)})'
                : 'attach ${_formatSec(startSec * 1000)} - ${_formatSec(_trimEndMs)}',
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
                  color: context.daeriColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  'add song',
                  style: AppTextStyles.titleMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DaeriSegmentBar<_SongPickerMode>(
              options: const [
                DaeriSegmentOption(
                  value: _SongPickerMode.search,
                  label: 'search (30s)',
                ),
                DaeriSegmentOption(
                  value: _SongPickerMode.local,
                  label: 'local full audio',
                ),
                DaeriSegmentOption(
                  value: _SongPickerMode.manual,
                  label: 'manual',
                ),
              ],
              selected: _mode,
              onChanged: (next) {
                if (next != _SongPickerMode.search) _stopPreview();
                setState(() => _mode = next);
              },
            ),
            const SizedBox(height: 12),
            if (_mode == _SongPickerMode.local) ...[
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'pick a full-length mp3, m4a, wav, flac, or ogg from your device — then trim any start & end clip.',
                        style: AppTextStyles.captionOf(context),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed:
                            _importingLocalAudio ? null : _pickLocalAudioFile,
                        icon: _importingLocalAudio
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(CupertinoIcons.music_note_2, size: 17),
                        label: Text(
                          _localAudioFileName != null
                              ? 'change audio (${_localAudioFileName!.toLowerCase()})'
                              : 'choose audio file from device',
                        ),
                      ),
                      if (_localAudioPath != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: _pickLocalArtwork,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _localArtworkPath != null
                                    ? DaeriCachedImage(
                                        source: _localArtworkPath!,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        placeholder: _ArtworkFallback(),
                                      )
                                    : Container(
                                        width: 52,
                                        height: 52,
                                        color: AppColors.lavender.withAlpha(70),
                                        child: const Icon(
                                          CupertinoIcons.photo,
                                          size: 20,
                                          color: AppColors.lavenderDark,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _localArtworkPath != null
                                    ? 'cover photo attached (tap to change)'
                                    : 'optional: tap to add cover artwork',
                                style: AppTextStyles.captionOf(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'song title',
                            hintText: 'song title...',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _artistCtrl,
                          decoration: const InputDecoration(
                            labelText: 'artist name',
                            hintText: 'artist name...',
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            final title = _titleCtrl.text.trim();
                            final artist = _artistCtrl.text.trim();
                            final song = SongSelection(
                              title: title.isEmpty ? 'untitled song' : title,
                              artist: artist.isEmpty ? 'local audio' : artist,
                              artworkUrl: _localArtworkPath,
                              previewUrl: _localAudioPath,
                            );
                            _enterTrimMode(song);
                          },
                          style: ElevatedButton.styleFrom(
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(
                            CupertinoIcons.slider_horizontal_3,
                            size: 17,
                          ),
                          label: const Text('trim & attach'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ] else if (_mode == _SongPickerMode.manual) ...[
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
                decoration: InputDecoration(
                  hintText: 'search song or artist...',
                  prefixIcon: Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: context.daeriColors.textHint,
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
                              ? 'type a song or artist to search'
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
                            tileColor: context.daeriColors.surfaceAlt,
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: song.artworkUrl != null
                                  ? DaeriCachedImage(
                                      source: song.artworkUrl!,
                                      width: 44,
                                      height: 44,
                                      fit: BoxFit.cover,
                                      placeholder: _ArtworkFallback(),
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
    final c = context.daeriColors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: onTap != null ? c.cardBg : c.cardBg.withAlpha(110),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: onTap != null ? c.lavenderText : c.divider,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: onTap != null ? c.lavenderText : c.textHint,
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
