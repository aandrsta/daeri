import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/theme/theme.dart';

class SongSelection {
  final String title;
  final String artist;
  final String? artworkUrl;
  final String? previewUrl;

  const SongSelection({
    required this.title,
    required this.artist,
    this.artworkUrl,
    this.previewUrl,
  });
}

class SongPickerSheet extends StatefulWidget {
  const SongPickerSheet({super.key});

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
  int? _playingIndex;
  bool _isPreviewPlaying = false;
  bool _isPreviewLoading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _playerSub?.cancel();
    _previewPlayer?.dispose();
    _searchCtrl.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _dio.close();
    super.dispose();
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

    _previewPlayer ??= AudioPlayer();
    _playerSub ??= _previewPlayer!.playerStateStream.listen((s) {
      if (!mounted) return;
      if (s.processingState == ProcessingState.completed) {
        _previewPlayer?.seek(Duration.zero);
        _previewPlayer?.pause();
        setState(() {
          _isPreviewPlaying = false;
          _isPreviewLoading = false;
        });
      } else {
        setState(() {
          _isPreviewPlaying = s.playing;
          _isPreviewLoading =
              s.processingState == ProcessingState.loading ||
              s.processingState == ProcessingState.buffering;
        });
      }
    });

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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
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
                                      errorBuilder: (_, _, _) => Container(
                                        width: 44,
                                        height: 44,
                                        color: AppColors.lavender.withAlpha(80),
                                        child: const Icon(
                                          CupertinoIcons.music_note_2,
                                          size: 18,
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 44,
                                      height: 44,
                                      color: AppColors.lavender.withAlpha(80),
                                      child: const Icon(
                                        CupertinoIcons.music_note_2,
                                        size: 18,
                                      ),
                                    ),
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
                            onTap: () {
                              _previewPlayer?.stop();
                              Navigator.pop(context, song);
                            },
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
