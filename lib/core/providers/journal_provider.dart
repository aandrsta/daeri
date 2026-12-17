import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';

const _uuid = Uuid();
class JournalProvider extends ChangeNotifier {
  JournalProvider({
    this.inMemoryOnly = false,
    List<EntryModel>? initialEntries,
    Map<String, List<EntryReply>>? initialReplies,
    List<DaetAlbum>? initialAlbums,
    Map<String, List<String>>? initialAlbumEntryIds,
    Map<String, List<String>>? initialAlbumReplyIds,
  }) {
    if (initialEntries != null) {
      _entries = List<EntryModel>.from(initialEntries);
    }
    if (initialReplies != null) {
      _replies = initialReplies.map(
        (k, v) => MapEntry(k, List<EntryReply>.from(v)),
      );
    }
    if (initialAlbums != null) {
      _albums = List<DaetAlbum>.from(initialAlbums);
    }
    if (initialAlbumEntryIds != null) {
      _albumEntryIds = initialAlbumEntryIds.map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      );
    }
    if (initialAlbumReplyIds != null) {
      _albumReplyIds = initialAlbumReplyIds.map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      );
    }
  }

  final bool inMemoryOnly;
  final _db = DatabaseHelper();
  List<EntryModel> _entries = [];
  Map<String, List<EntryReply>> _replies = {};
  List<DaetAlbum> _albums = [];
  Map<String, List<String>> _albumEntryIds = {};
  Map<String, List<String>> _albumReplyIds = {};
  bool _isLoading = false;

  List<EntryModel> get entries => _entries;
  List<DaetAlbum> get albums => List.unmodifiable(_albums);
  bool get isLoading => _isLoading;

  /// All replies whose parent daets is unlocked, sorted newest-first.
  List<EntryReply> get allPickableReplies {
    final lockedIds = {
      for (final e in _entries)
        if (e.isLockedCapsule) e.id,
    };
    final out = <EntryReply>[];
    for (final list in _replies.values) {
      for (final r in list) {
        if (!lockedIds.contains(r.entryId)) {
          out.add(r);
        }
      }
    }
    out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return out;
  }

  List<EntryModel> entriesForAlbum(String albumId) {
    final ids = _albumEntryIds[albumId];
    if (ids == null || ids.isEmpty) return const [];
    final idSet = ids.toSet();
    final matched = _entries.where((e) => idSet.contains(e.id)).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return matched;
  }

  List<EntryReply> repliesForAlbum(String albumId) {
    final ids = _albumReplyIds[albumId];
    if (ids == null || ids.isEmpty) return const [];
    final idSet = ids.toSet();
    final matched = <EntryReply>[];
    for (final list in _replies.values) {
      for (final r in list) {
        if (idSet.contains(r.id)) matched.add(r);
      }
    }
    matched.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return matched;
  }

  /// Combined chronological pages (main daets + replies) for a Scrapbook Album.
  List<ScrapbookItem> itemsForAlbum(String albumId) {
    final items = <ScrapbookItem>[
      for (final e in entriesForAlbum(albumId)) ScrapbookItem.entry(e),
      for (final r in repliesForAlbum(albumId))
        ScrapbookItem.reply(r, parentEntry: getEntryById(r.entryId)),
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  int entryCountForAlbum(String albumId) => itemsForAlbum(albumId).length;

  bool isEntryInAlbum(String albumId, String entryId) =>
      _albumEntryIds[albumId]?.contains(entryId) ?? false;

  bool isReplyInAlbum(String albumId, String replyId) =>
      _albumReplyIds[albumId]?.contains(replyId) ?? false;

  List<DaetAlbum> albumsForEntry(String entryId) => _albums
      .where((a) => isEntryInAlbum(a.id, entryId))
      .toList(growable: false);

  EntryModel? getEntryById(String id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<EntryReply> repliesFor(String entryId) => _replies[entryId] ?? const [];
  int replyCountFor(String entryId) => _replies[entryId]?.length ?? 0;

  EntryReply? getReplyById(String entryId, String replyId) {
    final list = _replies[entryId];
    if (list == null) return null;
    for (final r in list) {
      if (r.id == replyId) return r;
    }
    return null;
  }

  void _sortEntries() {
    _entries.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      final aTime = a.isRetweeted ? (a.echoedAt ?? a.createdAt) : a.createdAt;
      final bTime = b.isRetweeted ? (b.echoedAt ?? b.createdAt) : b.createdAt;
      return bTime.compareTo(aTime);
    });
  }

  List<EntryModel> get onThisDayEntries {
    final now = DateTime.now();
    return _entries
        .where(
          (e) =>
              e.createdAt.month == now.month &&
              e.createdAt.day == now.day &&
              e.createdAt.year < now.year,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> loadEntries() async {
    _isLoading = true;
    notifyListeners();
    final db = await _db.database;
    final maps = await db.query('entries', orderBy: 'created_at DESC');
    _entries = maps.map(EntryModel.fromMap).toList();
    _sortEntries();

    final replyMaps = await db.query(
      'entry_replies',
      orderBy: 'created_at ASC',
    );
    final grouped = <String, List<EntryReply>>{};
    for (final r in replyMaps) {
      final reply = EntryReply.fromMap(r);
      grouped.putIfAbsent(reply.entryId, () => []).add(reply);
    }
    _replies = grouped;

    final albumMaps = await db.query('daet_albums', orderBy: 'created_at DESC');
    _albums = albumMaps.map(DaetAlbum.fromMap).toList();

    final linkMaps = await db.query(
      'daet_album_entries',
      orderBy: 'added_at ASC',
    );
    final albumLinks = <String, List<String>>{};
    for (final row in linkMaps) {
      final albumId = row['album_id'] as String;
      final entryId = row['entry_id'] as String;
      albumLinks.putIfAbsent(albumId, () => []).add(entryId);
    }
    _albumEntryIds = albumLinks;

    final replyLinkMaps = await db.query(
      'daet_album_replies',
      orderBy: 'added_at ASC',
    );
    final albumReplyLinks = <String, List<String>>{};
    for (final row in replyLinkMaps) {
      final albumId = row['album_id'] as String;
      final replyId = row['reply_id'] as String;
      albumReplyLinks.putIfAbsent(albumId, () => []).add(replyId);
    }
    _albumReplyIds = albumReplyLinks;

    _isLoading = false;
    notifyListeners();
  }

  Future<EntryModel> addEntry(
    String body, {
    String? moodId,
    List<String> imagePaths = const [],
    List<String> videoPaths = const [],
    List<String> tags = const [],
    String? quotedEntryId,
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
    DateTime? unlockAt,
    LocationAttachment? location,
    String? weatherId,
  }) async {
    final now = DateTime.now();
    final entry = EntryModel(
      id: _uuid.v4(),
      body: body,
      moodId: moodId,
      imagePaths: imagePaths,
      videoPaths: videoPaths,
      tags: tags,
      quotedEntryId: quotedEntryId,
      voiceNotePath: voiceNotePath,
      voiceNoteDurationMs: voiceNoteDurationMs,
      songTitle: songTitle,
      songArtist: songArtist,
      songArtworkUrl: songArtworkUrl,
      songPreviewUrl: songPreviewUrl,
      songStartMs: songStartMs,
      songEndMs: songEndMs,
      unlockAt: unlockAt,
      locationName: location?.name,
      locationAddress: location?.address,
      locationLat: location?.lat,
      locationLng: location?.lng,
      weatherId: weatherId,
      createdAt: now,
      updatedAt: now,
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('entries', entry.toMap());
    }
    _entries.insert(0, entry);
    _sortEntries();
    notifyListeners();
    return entry;
  }

  Future<EntryModel?> updateEntry(
    String id,
    String body, {
    String? moodId,
    List<String> imagePaths = const [],
    List<String> videoPaths = const [],
    List<String> tags = const [],
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
    DateTime? unlockAt,
    LocationAttachment? location,
    String? weatherId,
  }) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    final current = _entries[idx];
    if (current.isLockedCapsule) return null;
    final now = DateTime.now();
    final hasSong = songTitle != null && songTitle.trim().isNotEmpty;
    final hasVoice = voiceNotePath != null && voiceNotePath.trim().isNotEmpty;
    final hasWeather = weatherId != null && weatherId.trim().isNotEmpty;
    final updated = current.copyWith(
      body: body,
      moodId: moodId,
      clearMoodId: moodId == null || moodId.isEmpty,
      imagePaths: List<String>.from(imagePaths),
      videoPaths: List<String>.from(videoPaths),
      tags: List<String>.from(tags),
      voiceNotePath: hasVoice ? voiceNotePath : null,
      voiceNoteDurationMs: hasVoice ? voiceNoteDurationMs : null,
      clearVoiceNote: !hasVoice,
      songTitle: hasSong ? songTitle : null,
      songArtist: hasSong ? songArtist : null,
      songArtworkUrl: hasSong ? songArtworkUrl : null,
      songPreviewUrl: hasSong ? songPreviewUrl : null,
      songStartMs: hasSong ? songStartMs : 0,
      songEndMs: hasSong ? songEndMs : null,
      clearSong: !hasSong,
      unlockAt: unlockAt,
      clearUnlockAt: unlockAt == null,
      locationName: location?.name,
      locationAddress: location?.address,
      locationLat: location?.lat,
      locationLng: location?.lng,
      clearLocation: location == null,
      weatherId: hasWeather ? weatherId : null,
      clearWeatherId: !hasWeather,
      editedAt: now,
      updatedAt: now,
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.update(
        'entries',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    _entries[idx] = updated;
    notifyListeners();
    return updated;
  }

  Future<void> deleteEntry(String id) async {
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete('entries', where: 'id = ?', whereArgs: [id]);
    }
    _entries.removeWhere((e) => e.id == id);
    _replies.remove(id);
    notifyListeners();
  }

  Future<void> addReply(
    String entryId,
    String body, {
    List<String> imagePaths = const [],
    List<String> videoPaths = const [],
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
    LocationAttachment? location,
    String? weatherId,
  }) async {
    final reply = EntryReply(
      id: _uuid.v4(),
      entryId: entryId,
      body: body.trim(),
      imagePaths: imagePaths,
      videoPaths: videoPaths,
      voiceNotePath: voiceNotePath,
      voiceNoteDurationMs: voiceNoteDurationMs,
      songTitle: songTitle,
      songArtist: songArtist,
      songArtworkUrl: songArtworkUrl,
      songPreviewUrl: songPreviewUrl,
      songStartMs: songStartMs,
      songEndMs: songEndMs,
      locationName: location?.name,
      locationAddress: location?.address,
      locationLat: location?.lat,
      locationLng: location?.lng,
      weatherId: weatherId,
      createdAt: DateTime.now(),
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('entry_replies', reply.toMap());
    }
    _replies.putIfAbsent(entryId, () => []).add(reply);
    notifyListeners();
  }

  Future<EntryReply?> updateReply(
    String entryId,
    String replyId, {
    required String body,
    List<String> imagePaths = const [],
    List<String> videoPaths = const [],
    String? voiceNotePath,
    int? voiceNoteDurationMs,
    String? songTitle,
    String? songArtist,
    String? songArtworkUrl,
    String? songPreviewUrl,
    int songStartMs = 0,
    int? songEndMs,
    LocationAttachment? location,
    String? weatherId,
  }) async {
    final parent = getEntryById(entryId);
    if (parent == null || parent.isLockedCapsule) return null;
    final list = _replies[entryId];
    if (list == null) return null;
    final idx = list.indexWhere((r) => r.id == replyId);
    if (idx < 0) return null;

    final trimmedBody = body.trim();
    final hasSong = songTitle != null && songTitle.trim().isNotEmpty;
    final hasVoice = voiceNotePath != null && voiceNotePath.trim().isNotEmpty;
    final hasWeather = weatherId != null && weatherId.trim().isNotEmpty;
    final hasAnyAttachment =
        imagePaths.isNotEmpty ||
        videoPaths.isNotEmpty ||
        hasVoice ||
        hasSong ||
        location != null ||
        hasWeather;
    if (trimmedBody.isEmpty && !hasAnyAttachment) return null;

    final updated = list[idx].copyWith(
      body: trimmedBody,
      imagePaths: List<String>.from(imagePaths),
      videoPaths: List<String>.from(videoPaths),
      voiceNotePath: hasVoice ? voiceNotePath : null,
      voiceNoteDurationMs: hasVoice ? voiceNoteDurationMs : null,
      clearVoiceNote: !hasVoice,
      songTitle: hasSong ? songTitle : null,
      songArtist: hasSong ? songArtist : null,
      songArtworkUrl: hasSong ? songArtworkUrl : null,
      songPreviewUrl: hasSong ? songPreviewUrl : null,
      songStartMs: hasSong ? songStartMs : 0,
      songEndMs: hasSong ? songEndMs : null,
      clearSong: !hasSong,
      locationName: location?.name,
      locationAddress: location?.address,
      locationLat: location?.lat,
      locationLng: location?.lng,
      clearLocation: location == null,
      weatherId: hasWeather ? weatherId : null,
      clearWeatherId: !hasWeather,
      editedAt: DateTime.now(),
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.update(
        'entry_replies',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [replyId],
      );
    }
    list[idx] = updated;
    notifyListeners();
    return updated;
  }

  Future<void> deleteReply(String entryId, String replyId) async {
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete('entry_replies', where: 'id = ?', whereArgs: [replyId]);
    }
    _replies[entryId]?.removeWhere((r) => r.id == replyId);
    notifyListeners();
  }

  /// Recent unique locations used across unlocked Daets and Replies (newest first).
  List<LocationAttachment> get recentLocations {
    final collected = <({LocationAttachment loc, DateTime at})>[];
    final lockedIds = {
      for (final e in _entries)
        if (e.isLockedCapsule) e.id,
    };
    for (final e in _entries) {
      if (e.isLockedCapsule) continue;
      final loc = e.location;
      if (loc != null) collected.add((loc: loc, at: e.createdAt));
    }
    for (final list in _replies.values) {
      for (final r in list) {
        if (lockedIds.contains(r.entryId)) continue;
        final loc = r.location;
        if (loc != null) collected.add((loc: loc, at: r.createdAt));
      }
    }
    collected.sort((a, b) => b.at.compareTo(a.at));
    final seen = <String>{};
    final out = <LocationAttachment>[];
    for (final item in collected) {
      final key = item.loc.name.trim().toLowerCase();
      if (seen.add(key)) {
        out.add(item.loc);
      }
    }
    return out;
  }

  /// Memories grouped by normalized place name for the Memory Pinboard.
  List<PlaceMemoryGroup> get placeMemoryGroups {
    final lockedIds = {
      for (final e in _entries)
        if (e.isLockedCapsule) e.id,
    };
    final groupedItems = <String, List<ScrapbookItem>>{};
    final bestLoc = <String, LocationAttachment>{};

    void record(LocationAttachment loc, ScrapbookItem item) {
      final key = loc.name.trim().toLowerCase();
      groupedItems.putIfAbsent(key, () => []).add(item);
      final existing = bestLoc[key];
      if (existing == null ||
          (!existing.hasCoordinates && loc.hasCoordinates) ||
          ((existing.address == null || existing.address!.isEmpty) &&
              loc.address != null &&
              loc.address!.isNotEmpty)) {
        bestLoc[key] = loc;
      }
    }

    for (final e in _entries) {
      if (e.isLockedCapsule) continue;
      final loc = e.location;
      if (loc != null) record(loc, ScrapbookItem.entry(e));
    }
    for (final list in _replies.values) {
      for (final r in list) {
        if (lockedIds.contains(r.entryId)) continue;
        final loc = r.location;
        if (loc != null) {
          record(
            loc,
            ScrapbookItem.reply(r, parentEntry: getEntryById(r.entryId)),
          );
        }
      }
    }

    final groups = <PlaceMemoryGroup>[];
    for (final entry in groupedItems.entries) {
      final items = entry.value
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final photos = <String>[];
      for (final item in items) {
        for (final p in item.imagePaths) {
          if (p.isNotEmpty) photos.add(p);
        }
      }
      groups.add(
        PlaceMemoryGroup(
          key: entry.key,
          location: bestLoc[entry.key]!,
          items: items,
          photoPaths: photos,
          lastVisitedAt: items.first.createdAt,
        ),
      );
    }
    groups.sort((a, b) => b.lastVisitedAt.compareTo(a.lastVisitedAt));
    return groups;
  }

  /// Playable soundtrack queue extracted from unlocked Daets & Replies.
  List<MixtapeTrack> get mixtapeTracks {
    final lockedIds = {
      for (final e in _entries)
        if (e.isLockedCapsule) e.id,
    };
    final tracks = <MixtapeTrack>[];
    for (final e in _entries) {
      if (e.isLockedCapsule) continue;
      if (e.songTitle != null && e.songTitle!.trim().isNotEmpty) {
        tracks.add(
          MixtapeTrack(
            id: 'entry_${e.id}',
            entryId: e.id,
            isReply: false,
            title: e.songTitle!.trim(),
            artist: (e.songArtist ?? 'unknown artist').trim(),
            artworkUrl: e.songArtworkUrl,
            previewUrl: e.songPreviewUrl,
            startMs: e.songStartMs,
            endMs: e.songEndMs,
            body: e.body,
            moodId: e.moodId,
            locationName: e.locationName,
            weatherId: e.weatherId,
            createdAt: e.createdAt,
          ),
        );
      }
    }
    for (final list in _replies.values) {
      for (final r in list) {
        if (lockedIds.contains(r.entryId)) continue;
        if (r.songTitle != null && r.songTitle!.trim().isNotEmpty) {
          final parent = getEntryById(r.entryId);
          tracks.add(
            MixtapeTrack(
              id: 'reply_${r.id}',
              entryId: r.entryId,
              isReply: true,
              title: r.songTitle!.trim(),
              artist: (r.songArtist ?? 'unknown artist').trim(),
              artworkUrl: r.songArtworkUrl,
              previewUrl: r.songPreviewUrl,
              startMs: r.songStartMs,
              endMs: r.songEndMs,
              body: r.body.isNotEmpty ? r.body : (parent?.body ?? ''),
              moodId: parent?.moodId,
              locationName: r.locationName ?? parent?.locationName,
              weatherId: r.weatherId ?? parent?.weatherId,
              createdAt: r.createdAt,
            ),
          );
        }
      }
    }
    tracks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tracks;
  }

  Future<void> toggleLike(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final updated = _entries[idx].copyWith(isLiked: !_entries[idx].isLiked);
    _entries[idx] = updated;
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {'is_liked': updated.isLiked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleRetweet(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final current = _entries[idx];
    final nextRetweeted = !current.isRetweeted;
    final nextCount = (current.retweetCount + (nextRetweeted ? 1 : -1)).clamp(
      0,
      999999,
    );
    final now = DateTime.now();
    final updated = current.copyWith(
      isRetweeted: nextRetweeted,
      retweetCount: nextCount,
      echoedAt: nextRetweeted ? now : null,
      clearEchoedAt: !nextRetweeted,
    );
    _entries[idx] = updated;
    _sortEntries();
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {
        'is_retweeted': nextRetweeted ? 1 : 0,
        'retweet_count': nextCount,
        'echoed_at': nextRetweeted ? now.millisecondsSinceEpoch : null,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> toggleSave(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final updated = _entries[idx].copyWith(isSaved: !_entries[idx].isSaved);
    _entries[idx] = updated;
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {'is_saved': updated.isSaved ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> togglePin(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    final updated = _entries[idx].copyWith(isPinned: !_entries[idx].isPinned);
    _entries[idx] = updated;
    _sortEntries();
    notifyListeners();
    final db = await _db.database;
    await db.update(
      'entries',
      {'is_pinned': updated.isPinned ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── Daet Scrapbook Albums ─────────────────────────────────────────────────
  Future<String?> _persistAlbumCover(String? sourcePath) async {
    final trimmed = sourcePath?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (inMemoryOnly) return trimmed;
    final src = File(trimmed);
    if (!src.existsSync()) return trimmed;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final targetDir = Directory(p.join(docsDir.path, 'album_covers'));
      if (!targetDir.existsSync()) {
        targetDir.createSync(recursive: true);
      }
      if (p.isWithin(targetDir.path, trimmed)) {
        return trimmed;
      }
      final ext = p.extension(trimmed).isEmpty ? '.jpg' : p.extension(trimmed);
      final uniq = _uuid.v4().substring(0, 6);
      final fileName =
          'album_cover_${DateTime.now().millisecondsSinceEpoch}_$uniq$ext';
      final dest = File(p.join(targetDir.path, fileName));
      await src.copy(dest.path);
      return dest.path;
    } catch (_) {
      return trimmed;
    }
  }

  Future<void> _deleteManagedAlbumCoverIfUnused(String? path) async {
    if (inMemoryOnly || path == null || path.isEmpty) return;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final managedDir = p.join(docsDir.path, 'album_covers');
      if (!p.isWithin(managedDir, path)) return;
      final stillReferenced = _albums.any((a) => a.coverImagePath == path);
      if (!stillReferenced) {
        final f = File(path);
        if (f.existsSync()) await f.delete();
      }
    } catch (_) {}
  }

  Future<DaetAlbum?> createAlbum({
    required String title,
    String? description,
    String? coverImagePath,
    int? color,
    String paperTheme = 'cream',
  }) async {
    final clean = title.trim().toLowerCase();
    if (clean.isEmpty) return null;
    final albumColor =
        color ??
        AppColors
            .pastelSwatches[_albums.length % AppColors.pastelSwatches.length]
            .toARGB32();
    final persistedCover = await _persistAlbumCover(coverImagePath);
    final album = DaetAlbum(
      id: _uuid.v4(),
      title: clean,
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim().toLowerCase(),
      coverImagePath: persistedCover,
      color: albumColor,
      paperTheme: paperTheme,
      createdAt: DateTime.now(),
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('daet_albums', album.toMap());
    }
    _albums.insert(0, album);
    _albumEntryIds[album.id] = [];
    notifyListeners();
    return album;
  }

  Future<void> updateAlbum(DaetAlbum updated) async {
    final idx = _albums.indexWhere((a) => a.id == updated.id);
    if (idx < 0) return;
    final cleanTitle = updated.title.trim().toLowerCase();
    if (cleanTitle.isEmpty) return;
    final previous = _albums[idx];
    final cleanDesc = updated.description?.trim().isEmpty == true
        ? null
        : updated.description?.trim().toLowerCase();
    final persistedCover = updated.coverImagePath == previous.coverImagePath
        ? updated.coverImagePath
        : await _persistAlbumCover(updated.coverImagePath);
    final normalized = updated.copyWith(
      title: cleanTitle,
      description: cleanDesc,
      clearDescription: cleanDesc == null,
      coverImagePath: persistedCover,
      clearCoverImage: persistedCover == null,
    );
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.update(
        'daet_albums',
        normalized.toMap(),
        where: 'id = ?',
        whereArgs: [normalized.id],
      );
    }
    _albums[idx] = normalized;
    notifyListeners();
    if (previous.coverImagePath != null &&
        previous.coverImagePath != normalized.coverImagePath) {
      await _deleteManagedAlbumCoverIfUnused(previous.coverImagePath);
    }
  }

  Future<void> deleteAlbum(String albumId) async {
    final existing = _albums.where((a) => a.id == albumId).firstOrNull;
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete('daet_albums', where: 'id = ?', whereArgs: [albumId]);
    }
    _albums.removeWhere((a) => a.id == albumId);
    _albumEntryIds.remove(albumId);
    _albumReplyIds.remove(albumId);
    notifyListeners();
    await _deleteManagedAlbumCoverIfUnused(existing?.coverImagePath);
  }

  Future<void> addEntryToAlbum(String albumId, String entryId) async {
    final list = _albumEntryIds.putIfAbsent(albumId, () => []);
    if (list.contains(entryId)) return;
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('daet_album_entries', {
        'album_id': albumId,
        'entry_id': entryId,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    list.add(entryId);
    notifyListeners();
  }

  Future<void> removeEntryFromAlbum(String albumId, String entryId) async {
    final list = _albumEntryIds[albumId];
    if (list == null || !list.contains(entryId)) return;
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete(
        'daet_album_entries',
        where: 'album_id = ? AND entry_id = ?',
        whereArgs: [albumId, entryId],
      );
    }
    list.remove(entryId);
    notifyListeners();
  }

  Future<void> addReplyToAlbum(String albumId, String replyId) async {
    final list = _albumReplyIds.putIfAbsent(albumId, () => []);
    if (list.contains(replyId)) return;
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.insert('daet_album_replies', {
        'album_id': albumId,
        'reply_id': replyId,
        'added_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    list.add(replyId);
    notifyListeners();
  }

  Future<void> removeReplyFromAlbum(String albumId, String replyId) async {
    final list = _albumReplyIds[albumId];
    if (list == null || !list.contains(replyId)) return;
    if (!inMemoryOnly) {
      final db = await _db.database;
      await db.delete(
        'daet_album_replies',
        where: 'album_id = ? AND reply_id = ?',
        whereArgs: [albumId, replyId],
      );
    }
    list.remove(replyId);
    notifyListeners();
  }
}

