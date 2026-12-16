import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../theme/app_colors.dart';
import '../theme/responsive.dart';
import '../utils/daeri_cache.dart';
import '../utils/notification_service.dart';
import '../utils/video_compressor.dart';

export 'badge_provider.dart';
export 'codex_provider.dart';
export 'cycle_provider.dart';
export 'expense_provider.dart';
export 'plan_event_provider.dart';
export 'plant_provider.dart';
export 'rollcall_provider.dart';
export 'rpg_provider.dart';
export 'todo_provider.dart';

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

// ─────────────────────────────────────────────────────────────────────────────
// Journal Provider
// ─────────────────────────────────────────────────────────────────────────────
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

// ─────────────────────────────────────────────────────────────────────────────
// Habit Provider
// ─────────────────────────────────────────────────────────────────────────────
class HabitProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<HabitModel> _habits = [];
  List<String> _inactiveHabitIds = [];
  Map<String, bool> _todayStatus = {};
  Map<String, int> _todayProgress = {};
  Map<String, bool> _todayFrozen = {};
  // habitId → sorted list of completed date strings 'yyyy-MM-dd'
  Map<String, List<String>> _completedDates = {};
  // habitId → set of frozen/rest date strings 'yyyy-MM-dd'
  Map<String, Set<String>> _frozenDates = {};

  List<HabitModel> get habits => _habits;
  List<String> get inactiveHabitIds => _inactiveHabitIds;
  Map<String, bool> get todayStatus => _todayStatus;
  Map<String, int> get todayProgress => _todayProgress;
  Map<String, bool> get todayFrozen => _todayFrozen;

  int progressToday(String habitId) => _todayProgress[habitId] ?? 0;
  bool isFrozenToday(String habitId) => _todayFrozen[habitId] ?? false;

  int get completedToday => _todayStatus.values.where((v) => v).length;
  int get totalToday => _habits
      .where((h) => h.isActive && h.isScheduledOn(DateTime.now()))
      .length;

  HabitModel? _findHabit(String habitId) {
    for (final h in _habits) {
      if (h.id == habitId) return h;
    }
    return null;
  }

  /// Current streak (consecutive scheduled days ending today or yesterday,
  /// bridging over rest/freeze days and unscheduled days).
  int currentStreak(String habitId) {
    final completedSet = (_completedDates[habitId] ?? const []).toSet();
    final frozenSet = _frozenDates[habitId] ?? const <String>{};
    if (completedSet.isEmpty) return 0;

    final habit = _findHabit(habitId);
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    int streak = 0;

    // Allow starting from yesterday if today isn't completed yet
    final todayKey = _dateKey(cursor);
    if (!completedSet.contains(todayKey) && !frozenSet.contains(todayKey)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    for (int i = 0; i < 3650; i++) {
      final key = _dateKey(cursor);
      if (completedSet.contains(key)) {
        streak++;
      } else if (frozenSet.contains(key)) {
        // Freeze/rest day preserves streak without adding to count
      } else if (habit != null && !habit.isScheduledOn(cursor)) {
        // Unscheduled day preserves streak
      } else {
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// All-time longest streak
  int longestStreak(String habitId) {
    final dates = _completedDates[habitId] ?? [];
    if (dates.isEmpty) return 0;
    final frozenSet = _frozenDates[habitId] ?? const <String>{};
    final habit = _findHabit(habitId);
    final sorted = [...dates]..sort();
    int longest = 1, current = 1;
    for (int i = 1; i < sorted.length; i++) {
      final prev = DateTime.parse(sorted[i - 1]);
      final curr = DateTime.parse(sorted[i]);
      final gap = curr.difference(prev).inDays;
      if (gap == 1) {
        current++;
      } else if (gap > 1) {
        // Check if all days in between were frozen or unscheduled
        var allBridged = true;
        for (int d = 1; d < gap; d++) {
          final mid = prev.add(Duration(days: d));
          final midKey = _dateKey(mid);
          final isFrozen = frozenSet.contains(midKey);
          final isOff = habit != null && !habit.isScheduledOn(mid);
          if (!isFrozen && !isOff) {
            allBridged = false;
            break;
          }
        }
        current = allBridged ? current + 1 : 1;
      }
      if (current > longest) longest = current;
    }
    return longest;
  }

  /// All completed dates for a habit (for the mini calendar)
  List<String> completedDatesFor(String habitId) =>
      _completedDates[habitId] ?? [];

  Set<String> frozenDatesFor(String habitId) =>
      _frozenDates[habitId] ?? const <String>{};

  Future<void> loadHabits() async {
    final db = await _db.database;
    final maps = await db.query(
      'habits',
      where: 'is_active = 1',
      orderBy: 'created_at ASC',
    );
    _habits = maps.map(HabitModel.fromMap).toList();
    final inactiveRows = await db.query(
      'habits',
      columns: ['id'],
      where: 'is_active = 0',
    );
    _inactiveHabitIds = [
      for (final row in inactiveRows)
        if (row['id'] is String) row['id'] as String,
    ];
    await _loadTodayStatus(db);
    await _loadCompletedDates(db);
    notifyListeners();
  }

  Future<void> _loadTodayStatus(Database db) async {
    final today = _todayKey();
    final logs = await db.query(
      'habit_logs',
      where: 'date = ?',
      whereArgs: [today],
    );
    _todayStatus = {};
    _todayProgress = {};
    _todayFrozen = {};
    for (final l in logs) {
      final hid = l['habit_id'] as String;
      final completed = (l['completed'] as int? ?? 0) == 1;
      final progress = l['progress'] as int? ?? (completed ? 1 : 0);
      final status = l['status'] as String? ?? (completed ? 'done' : 'none');
      _todayStatus[hid] = completed;
      _todayProgress[hid] = progress;
      _todayFrozen[hid] = status == 'freeze';
    }
  }

  Future<void> _loadCompletedDates(Database db) async {
    final logs = await db.query(
      'habit_logs',
      where: "completed = 1 OR status = 'freeze'",
      orderBy: 'date ASC',
    );
    final grouped = <String, List<String>>{};
    final frozen = <String, Set<String>>{};
    for (final l in logs) {
      final hid = l['habit_id'] as String;
      final dateStr = l['date'] as String;
      if ((l['completed'] as int? ?? 0) == 1) {
        grouped.putIfAbsent(hid, () => []).add(dateStr);
      }
      if ((l['status'] as String?) == 'freeze') {
        frozen.putIfAbsent(hid, () => <String>{}).add(dateStr);
      }
    }
    _completedDates = grouped;
    _frozenDates = frozen;
  }

  Future<void> addHabit({
    required String name,
    String icon = '✨',
    required int color,
    String category = 'general',
    List<String> tags = const [],
    int targetCount = 1,
    String? unit,
    List<int> scheduledDays = const [1, 2, 3, 4, 5, 6, 7],
    String? reminderTime,
  }) async {
    final now = DateTime.now();
    final trimmedReminder = reminderTime?.trim();
    final habit = HabitModel(
      id: _uuid.v4(),
      name: name,
      icon: icon,
      color: color,
      category: category,
      tags: tags,
      targetCount: targetCount.clamp(1, 999),
      unit: unit?.trim().isEmpty == true ? null : unit?.trim(),
      scheduledDays: scheduledDays.isEmpty
          ? const [1, 2, 3, 4, 5, 6, 7]
          : scheduledDays,
      reminderTime:
          trimmedReminder == null || trimmedReminder.isEmpty
              ? null
              : trimmedReminder,
      createdAt: now,
    );
    final db = await _db.database;
    await db.insert('habits', habit.toMap());
    _habits.add(habit);
    notifyListeners();
    if (habit.reminderTime != null) {
      await NotificationService.scheduleHabitReminder(
        habit,
        requestPermissionIfNeeded: true,
      );
    }
  }

  Future<void> updateHabit(HabitModel updated) async {
    final idx = _habits.indexWhere((h) => h.id == updated.id);
    if (idx < 0) return;
    final db = await _db.database;
    await db.update(
      'habits',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [updated.id],
    );
    _habits[idx] = updated;
    notifyListeners();
    await NotificationService.scheduleHabitReminder(
      updated,
      requestPermissionIfNeeded: updated.reminderTime != null,
    );
  }

  Future<void> deleteHabit(String habitId) async {
    final db = await _db.database;
    await db.update(
      'habits',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [habitId],
    );
    _habits.removeWhere((h) => h.id == habitId);
    if (!_inactiveHabitIds.contains(habitId)) {
      _inactiveHabitIds.add(habitId);
    }
    _todayStatus.remove(habitId);
    _todayProgress.remove(habitId);
    _todayFrozen.remove(habitId);
    _completedDates.remove(habitId);
    _frozenDates.remove(habitId);
    notifyListeners();
    await NotificationService.cancelHabitReminder(habitId);
  }

  /// Toggles habit (if targetCount == 1) or increments progress by +1.
  /// Returns true if the habit just reached completed status today.
  Future<bool> toggleHabit(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit != null && habit.targetCount > 1) {
      return incrementHabit(habitId, delta: 1);
    }
    final current = _todayStatus[habitId] ?? false;
    final newVal = !current;
    final today = _todayKey();
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': newVal ? 1 : 0,
      'progress': newVal ? 1 : 0,
      'status': newVal ? 'done' : 'none',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    _todayStatus[habitId] = newVal;
    _todayProgress[habitId] = newVal ? 1 : 0;
    _todayFrozen[habitId] = false;
    _frozenDates[habitId]?.remove(today);

    final dates = _completedDates.putIfAbsent(habitId, () => []);
    if (newVal) {
      if (!dates.contains(today)) dates.add(today);
    } else {
      dates.remove(today);
    }
    notifyListeners();
    return newVal;
  }

  /// Increments (or decrements) a counter habit for today.
  /// Returns true if this step newly completed the habit today.
  Future<bool> incrementHabit(String habitId, {int delta = 1}) async {
    final habit = _findHabit(habitId);
    final target = habit?.targetCount ?? 1;
    final wasDone = _todayStatus[habitId] ?? false;
    final prev = _todayProgress[habitId] ?? 0;
    final next = (prev + delta).clamp(0, target * 2);
    final isNowDone = next >= target;
    final today = _todayKey();

    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': isNowDone ? 1 : 0,
      'progress': next,
      'status': isNowDone ? 'done' : 'none',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    _todayProgress[habitId] = next;
    _todayStatus[habitId] = isNowDone;
    _todayFrozen[habitId] = false;
    _frozenDates[habitId]?.remove(today);

    final dates = _completedDates.putIfAbsent(habitId, () => []);
    if (isNowDone) {
      if (!dates.contains(today)) dates.add(today);
    } else {
      dates.remove(today);
    }
    notifyListeners();
    return !wasDone && isNowDone;
  }

  /// Marks or unmarks today as a rest/freeze day so the streak stays intact.
  Future<void> toggleFreezeToday(String habitId) async {
    final wasFrozen = _todayFrozen[habitId] ?? false;
    final nextFrozen = !wasFrozen;
    final today = _todayKey();
    final db = await _db.database;
    await db.insert('habit_logs', {
      'id': _uuid.v4(),
      'habit_id': habitId,
      'date': today,
      'completed': 0,
      'progress': 0,
      'status': nextFrozen ? 'freeze' : 'none',
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    _todayFrozen[habitId] = nextFrozen;
    if (nextFrozen) {
      _todayStatus[habitId] = false;
      _todayProgress[habitId] = 0;
      _completedDates[habitId]?.remove(today);
      _frozenDates.putIfAbsent(habitId, () => <String>{}).add(today);
    } else {
      _frozenDates[habitId]?.remove(today);
    }
    notifyListeners();
  }

  String _todayKey() {
    final n = DateTime.now();
    return _dateKey(n);
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Settings & Profile Provider
// ─────────────────────────────────────────────────────────────────────────────
class SettingsProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  String _displayName = 'dini';
  String _nickname = '@dini.diary';
  String _avatarEmoji = '🌸';
  String _avatarImagePath = '';
  String _birthday = '2002-05-14';
  String _zodiac = 'taurus ♉';
  String _bio = 'soft days, warm matcha, and little thoughts kept safe here 🌸';
  List<String> _interests = [
    'journaling',
    'reading',
    'matcha hunting',
    'skincare',
    'stationery',
    'lo-fi playlists',
  ];
  List<String> _musicInterests = ['conan gray', 'niki', 'cozy lo-fi'];
  int _avatarEmojiColorValue = 0xFFF2C4CE; // default dustyRose
  String _themeModeStr = 'light'; // 'light' | 'dark' | 'system'
  UiScalePreset _uiScalePreset = UiScalePreset.cozy;
  bool _appLockEnabled = false;
  String _appLockPin = '';
  bool _biometricEnabled = false;
  bool _allowEditDaets = false;

  // Device-local cloud sync preferences (stored in SharedPreferences under
  // `sync_local_*` so each device keeps its own bandwidth/storage rules).
  static const _kAutoSync = 'sync_local_auto_sync';
  static const _kMediaWifiOnly = 'sync_local_media_wifi_only';
  static const _kVideoOnDemand = 'sync_local_video_on_demand';
  static const _kMediaQuality = 'sync_local_media_quality';

  bool _autoSyncEnabled = true;
  bool _syncMediaWifiOnly = true;
  bool _syncVideoOnDemand = true;
  SyncMediaQuality _syncMediaQuality = SyncMediaQuality.balanced;

  String get displayName => _displayName;
  String get nickname => _nickname;
  String get avatarEmoji => _avatarEmoji;
  String get avatarImagePath => _avatarImagePath;
  int get avatarEmojiColorValue => _avatarEmojiColorValue;
  Color get avatarEmojiColor => Color(_avatarEmojiColorValue);
  String get birthday => _birthday;
  String get zodiac => _zodiac;
  String get bio => _bio;
  List<String> get interests => _interests;
  List<String> get musicInterests => _musicInterests;
  String get themeModeKey => _themeModeStr;
  UiScalePreset get uiScalePreset => _uiScalePreset;
  double get uiScaleFactor => _uiScalePreset.factor;
  bool get appLockEnabled => _appLockEnabled && _appLockPin.length == 4;
  bool get biometricEnabled => _biometricEnabled;
  bool get allowEditDaets => _allowEditDaets;
  bool get autoSyncEnabled => _autoSyncEnabled;
  bool get syncMediaWifiOnly => _syncMediaWifiOnly;
  bool get syncVideoOnDemand => _syncVideoOnDemand;
  SyncMediaQuality get syncMediaQuality => _syncMediaQuality;

  ThemeMode get themeMode => switch (_themeModeStr) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };

  Future<void> load() async {
    final db = await _db.database;
    final rows = await db.query('settings');
    final map = {
      for (final r in rows) r['key'] as String: r['value'] as String,
    };
    _displayName = map['display_name'] ?? 'dini';
    _nickname = map['nickname'] ?? '@dini.diary';
    _avatarEmoji = map['avatar_emoji'] ?? '🌸';
    _avatarImagePath = map['avatar_image_path'] ?? '';
    _birthday = map['birthday'] ?? '2002-05-14';
    _zodiac = map['zodiac'] ?? getZodiacFromBirthday(_birthday);
    _bio =
        map['bio'] ??
        'soft days, warm matcha, and little thoughts kept safe here 🌸';
    final loadedInterests = <String>[];
    if (map['interests'] != null) {
      loadedInterests.addAll(List<String>.from(jsonDecode(map['interests']!)));
    }
    // Seamlessly merge legacy hobbies into interests once so user data is kept.
    if (map['hobbies'] != null && map['hobbies_merged'] != 'true') {
      for (final h in List<String>.from(jsonDecode(map['hobbies']!))) {
        if (!loadedInterests.contains(h)) loadedInterests.add(h);
      }
      await _setSetting('interests', jsonEncode(loadedInterests));
      await _setSetting('hobbies_merged', 'true');
    }
    if (loadedInterests.isNotEmpty || map['interests'] != null) {
      _interests = loadedInterests;
    }
    if (map['music_interests'] != null) {
      _musicInterests = List<String>.from(jsonDecode(map['music_interests']!));
    }
    if (map['avatar_emoji_color'] != null) {
      _avatarEmojiColorValue =
          int.tryParse(map['avatar_emoji_color']!) ?? 0xFFF2C4CE;
    }
    final savedTheme = map['theme_mode'];
    if (savedTheme == 'light' ||
        savedTheme == 'dark' ||
        savedTheme == 'system') {
      _themeModeStr = savedTheme!;
    }
    _uiScalePreset = UiScalePreset.fromKey(map['ui_scale']);
    _appLockEnabled = map['app_lock_enabled'] == 'true';
    _appLockPin = map['app_lock_pin'] ?? '';
    _biometricEnabled = map['biometric_enabled'] == 'true';
    _allowEditDaets = map['allow_edit_daets'] == 'true';
    try {
      final prefs = await SharedPreferences.getInstance();
      _autoSyncEnabled = prefs.getBool(_kAutoSync) ?? true;
      _syncMediaWifiOnly = prefs.getBool(_kMediaWifiOnly) ?? true;
      _syncVideoOnDemand = prefs.getBool(_kVideoOnDemand) ?? true;
      _syncMediaQuality = SyncMediaQuality.fromKey(
        prefs.getString(_kMediaQuality),
      );
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setAutoSyncEnabled(bool enabled) async {
    if (_autoSyncEnabled == enabled) return;
    _autoSyncEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoSync, enabled);
    } catch (_) {}
  }

  Future<void> setSyncMediaWifiOnly(bool enabled) async {
    if (_syncMediaWifiOnly == enabled) return;
    _syncMediaWifiOnly = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kMediaWifiOnly, enabled);
    } catch (_) {}
  }

  Future<void> setSyncVideoOnDemand(bool enabled) async {
    if (_syncVideoOnDemand == enabled) return;
    _syncVideoOnDemand = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kVideoOnDemand, enabled);
    } catch (_) {}
  }

  Future<void> setSyncMediaQuality(SyncMediaQuality quality) async {
    if (_syncMediaQuality == quality) return;
    _syncMediaQuality = quality;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kMediaQuality, quality.key);
    } catch (_) {}
  }

  Future<void> setThemeMode(String mode) async {
    _themeModeStr = mode;
    await _setSetting('theme_mode', mode);
    notifyListeners();
  }

  Future<void> setUiScale(UiScalePreset preset) async {
    if (_uiScalePreset == preset) return;
    _uiScalePreset = preset;
    notifyListeners();
    await _setSetting('ui_scale', preset.key);
  }

  Future<void> setAppLockPin(String pin) async {
    _appLockPin = pin;
    _appLockEnabled = pin.length == 4;
    await _setSetting('app_lock_pin', _appLockPin);
    await _setSetting('app_lock_enabled', _appLockEnabled.toString());
    notifyListeners();
  }

  Future<void> disableAppLock() async {
    _appLockEnabled = false;
    _biometricEnabled = false;
    await _setSetting('app_lock_enabled', 'false');
    await _setSetting('biometric_enabled', 'false');
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    await _setSetting('biometric_enabled', enabled.toString());
    notifyListeners();
  }

  Future<void> setAllowEditDaets(bool enabled, {bool persist = true}) async {
    if (_allowEditDaets == enabled) return;
    _allowEditDaets = enabled;
    notifyListeners();
    if (persist) {
      await _setSetting('allow_edit_daets', enabled.toString());
    }
  }

  bool verifyPin(String pin) => _appLockPin.isNotEmpty && pin == _appLockPin;

  Future<void> updateProfile({
    required String displayName,
    required String nickname,
    String? avatarEmoji,
    int? avatarEmojiColorValue,
    String? avatarImagePath,
    required String birthday,
    required String zodiac,
    required String bio,
    required List<String> interests,
    required List<String> musicInterests,
  }) async {
    _displayName = displayName;
    _nickname = nickname.startsWith('@') ? nickname : '@$nickname';
    if (avatarEmoji != null && avatarEmoji.isNotEmpty) {
      _avatarEmoji = avatarEmoji;
    }
    if (avatarEmojiColorValue != null) {
      _avatarEmojiColorValue = avatarEmojiColorValue;
    }
    if (avatarImagePath != null) {
      _avatarImagePath = avatarImagePath;
    }
    _birthday = birthday;
    _zodiac = zodiac;
    _bio = bio;
    _interests = interests;
    _musicInterests = musicInterests;
    notifyListeners();

    await _setSetting('display_name', _displayName);
    await _setSetting('nickname', _nickname);
    await _setSetting('avatar_emoji', _avatarEmoji);
    await _setSetting('avatar_emoji_color', _avatarEmojiColorValue.toString());
    await _setSetting('avatar_image_path', _avatarImagePath);
    await _setSetting('birthday', _birthday);
    await _setSetting('zodiac', _zodiac);
    await _setSetting('bio', _bio);
    await _setSetting('interests', jsonEncode(_interests));
    await _setSetting('hobbies_merged', 'true');
    await _setSetting('music_interests', jsonEncode(_musicInterests));
  }

  Future<void> updateDisplayName(String name) async {
    _displayName = name;
    await _setSetting('display_name', name);
    notifyListeners();
  }

  static String getZodiacFromBirthday(String birthday) {
    final parts = birthday.split('-');
    if (parts.length != 3) return '';
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (month == null || day == null) return '';

    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return 'Aries ♈';
    }
    if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return 'Taurus ♉';
    }
    if ((month == 5 && day >= 21) || (month == 6 && day <= 20)) {
      return 'Gemini ♊';
    }
    if ((month == 6 && day >= 21) || (month == 7 && day <= 22)) {
      return 'Cancer ♋';
    }
    if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) return 'Leo ♌';
    if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return 'Virgo ♍';
    }
    if ((month == 9 && day >= 23) || (month == 10 && day <= 22)) {
      return 'Libra ♎';
    }
    if ((month == 10 && day >= 23) || (month == 11 && day <= 21)) {
      return 'Scorpio ♏';
    }
    if ((month == 11 && day >= 22) || (month == 12 && day <= 21)) {
      return 'Sagittarius ♐';
    }
    if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return 'Capricorn ♑';
    }
    if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return 'Aquarius ♒';
    }
    return 'Pisces ♓';
  }

  Future<void> _setSetting(String key, String value) async {
    final db = await _db.database;
    await db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Media Provider (Anime / Manga / Film / Book)
// ─────────────────────────────────────────────────────────────────────────────
class MediaProvider extends ChangeNotifier {
  MediaProvider({this.inMemoryOnly = false, List<MediaEntry>? initialItems}) {
    if (initialItems != null) {
      _items = List<MediaEntry>.from(initialItems)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
  }

  final bool inMemoryOnly;
  final _db = DatabaseHelper();
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 12),
      headers: {'Accept': 'application/json'},
    ),
  );

  List<MediaEntry> _items = [];
  bool _isLoading = false;
  String? _lastSearchError;
  final Map<String, Map<String, dynamic>> _detailsCache = {};

  List<MediaEntry> get items => _items;
  bool get isLoading => _isLoading;
  String? get lastSearchError => _lastSearchError;

  List<MediaEntry> byType(String type) =>
      _items.where((m) => m.type == type).toList();

  Future<void> loadMedia() async {
    if (inMemoryOnly) return;
    _isLoading = true;
    notifyListeners();
    final rows = await _db.getMediaEntries();
    _items = rows.map(MediaEntry.fromMap).toList();
    _isLoading = false;
    notifyListeners();
  }

  Future<MediaEntry> addMedia({
    required String title,
    required String type,
    String status = 'plan_to_watch',
    double? rating,
    String? review,
    int progress = 0,
    int? total,
    String? coverUrl,
    int? anilistId,
    List<String> tags = const [],
    bool isRewatch = false,
    int rewatchCount = 0,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) async {
    final now = DateTime.now();
    final entry = MediaEntry(
      id: _uuid.v4(),
      anilistId: anilistId,
      title: title,
      type: type,
      status: status,
      rating: rating,
      review: review,
      progress: progress,
      total: total,
      coverUrl: coverUrl,
      tags: tags,
      isRewatch: isRewatch,
      rewatchCount: rewatchCount,
      startedAt: startedAt ?? (status == 'watching' ? now : null),
      finishedAt: finishedAt ?? (status == 'completed' ? now : null),
      createdAt: now,
      updatedAt: now,
    );
    await _db.insertMediaEntry(entry.toMap());
    _items.insert(0, entry);
    notifyListeners();
    return entry;
  }

  Future<void> updateMedia(MediaEntry updated) async {
    final now = DateTime.now();
    final next = MediaEntry(
      id: updated.id,
      anilistId: updated.anilistId,
      title: updated.title,
      type: updated.type,
      status: updated.status,
      rating: updated.rating,
      review: updated.review,
      progress: updated.progress,
      total: updated.total,
      coverUrl: updated.coverUrl,
      tags: updated.tags,
      isRewatch: updated.isRewatch,
      rewatchCount: updated.rewatchCount,
      startedAt: updated.startedAt,
      finishedAt: updated.status == 'completed'
          ? (updated.finishedAt ?? now)
          : updated.finishedAt,
      createdAt: updated.createdAt,
      updatedAt: now,
    );
    if (!inMemoryOnly) {
      await _db.updateMediaEntry(next.id, next.toMap());
    }
    final idx = _items.indexWhere((m) => m.id == next.id);
    if (idx != -1) {
      _items[idx] = next;
      _items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      notifyListeners();
    }
  }

  Future<void> stepProgress(String id, int delta) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final current = _items[idx];
    var nextProg = (current.progress + delta).clamp(0, 99999);
    if (current.total != null && current.total! > 0) {
      nextProg = nextProg.clamp(0, current.total!);
    }
    var nextStatus = current.status;
    if (current.total != null &&
        current.total! > 0 &&
        nextProg >= current.total!) {
      nextStatus = 'completed';
    } else if (nextProg > 0 && current.status == 'plan_to_watch') {
      nextStatus = 'watching';
    }
    await updateMedia(
      MediaEntry(
        id: current.id,
        anilistId: current.anilistId,
        title: current.title,
        type: current.type,
        status: nextStatus,
        rating: current.rating,
        review: current.review,
        progress: nextProg,
        total: current.total,
        coverUrl: current.coverUrl,
        tags: current.tags,
        isRewatch: current.isRewatch,
        rewatchCount: current.rewatchCount,
        startedAt: current.startedAt,
        finishedAt: current.finishedAt,
        createdAt: current.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> incrementRewatch(String id) async {
    final idx = _items.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    final c = _items[idx];
    await updateMedia(
      MediaEntry(
        id: c.id,
        anilistId: c.anilistId,
        title: c.title,
        type: c.type,
        status: c.status,
        rating: c.rating,
        review: c.review,
        progress: c.progress,
        total: c.total,
        coverUrl: c.coverUrl,
        tags: c.tags,
        isRewatch: true,
        rewatchCount: c.rewatchCount + 1,
        startedAt: c.startedAt,
        finishedAt: c.finishedAt,
        createdAt: c.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> deleteMedia(String id) async {
    await _db.deleteMediaEntry(id);
    _items.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  List<Map<String, dynamic>>? _decodeCachedList(dynamic raw) {
    if (raw is! List) return null;
    final list = raw.whereType<Map<String, dynamic>>().toList();
    return list.isEmpty ? null : list;
  }

  /// Fetch popular/trending Anime or Manga from AniList (with Jikan & offline cache fallback)
  Future<List<Map<String, dynamic>>> fetchPopularAniList(
    String mediaType,
  ) async {
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    final cacheKey = 'media_popular:$gqlType';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 12),
      ),
    );
    if (cached != null) return cached;

    const gql = '''
      query (\$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(type: \$type, sort: TRENDING_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
        return parsed;
      }
    } catch (_) {
      // Fallback to Jikan below
    }
    final jikan = await _fetchJikan(mediaType: gqlType);
    if (jikan.isNotEmpty) {
      await DaeriCacheService.instance.putJson(cacheKey, jikan);
      return jikan;
    }
    final stale = _decodeCachedList(
      await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
    );
    if (stale != null) {
      _lastSearchError = null;
      return stale;
    }
    return [];
  }

  /// Search AniList public GraphQL API for Anime or Manga metadata
  /// Falls back to Jikan (MyAnimeList) API & offline cache if network fails.
  Future<List<Map<String, dynamic>>> searchAniList(
    String query,
    String mediaType,
  ) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final gqlType = mediaType.toUpperCase() == 'MANGA' ? 'MANGA' : 'ANIME';
    final cacheKey = 'media_search:$gqlType:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    const gql = '''
      query (\$search: String, \$type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(search: \$search, type: \$type, sort: POPULARITY_DESC) {
            id
            title { romaji english native }
            episodes
            chapters
            seasonYear
            averageScore
            genres
            description(asHtml: false)
            coverImage { large medium }
          }
        }
      }
    ''';
    try {
      final resp = await _dio.post(
        'https://graphql.anilist.co',
        data: {
          'query': gql,
          'variables': {'search': q, 'type': gqlType},
        },
        options: Options(headers: {'Content-Type': 'application/json'}),
      );
      final parsed = _parseAniListResponse(resp.data, gqlType);
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
        return parsed;
      }
    } catch (_) {
      // Fallback to Jikan below
    }
    final jikan = await _fetchJikan(query: q, mediaType: gqlType);
    if (jikan.isNotEmpty) {
      await DaeriCacheService.instance.putJson(cacheKey, jikan);
      return jikan;
    }
    final stale = _decodeCachedList(
      await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
    );
    if (stale != null) {
      _lastSearchError = null;
      return stale;
    }
    return [];
  }

  List<Map<String, dynamic>> _parseAniListResponse(
    dynamic rawData,
    String gqlType,
  ) {
    final data = rawData is String ? jsonDecode(rawData) : rawData;
    final list = data?['data']?['Page']?['media'] as List<dynamic>? ?? [];
    return list
        .map<Map<String, dynamic>>((item) {
          final titleMap = item['title'] as Map<String, dynamic>? ?? {};
          final coverMap = item['coverImage'] as Map<String, dynamic>? ?? {};
          final total = gqlType == 'MANGA'
              ? item['chapters'] as int?
              : item['episodes'] as int?;
          final english = (titleMap['english'] ?? '').toString().trim();
          final romaji = (titleMap['romaji'] ?? '').toString().trim();
          final native = (titleMap['native'] ?? '').toString().trim();
          final title = english.isNotEmpty
              ? english
              : (romaji.isNotEmpty ? romaji : native);
          final genres = (item['genres'] as List<dynamic>? ?? [])
              .map((g) => g.toString())
              .take(5)
              .toList();
          final rawDesc = (item['description'] ?? '').toString();
          final cleanDesc = rawDesc
              .replaceAll(RegExp(r'<[^>]*>'), '')
              .replaceAll(RegExp(r'\n{3,}'), '\n\n')
              .trim();
          final avgScore = item['averageScore'];
          final score = avgScore is num ? (avgScore / 10.0) : null;
          return {
            'id': item['id'] as int?,
            'title': title,
            'total': total,
            'coverUrl': (coverMap['large'] ?? coverMap['medium'] ?? '')
                .toString(),
            'description': cleanDesc,
            'genres': genres,
            'year': item['seasonYear'] as int?,
            'score': score,
          };
        })
        .where((m) => (m['title'] as String).isNotEmpty)
        .toList();
  }

  Future<List<Map<String, dynamic>>> _fetchJikan({
    String? query,
    required String mediaType,
  }) async {
    final isManga = mediaType == 'MANGA';
    final path = query == null
        ? (isManga ? 'top/manga' : 'top/anime')
        : (isManga ? 'manga' : 'anime');
    try {
      final resp = await _dio.get(
        'https://api.jikan.moe/v4/$path',
        queryParameters: {'q': ?query, 'limit': 10},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['data'] as List<dynamic>? ?? [];
      return list
          .map<Map<String, dynamic>>((item) {
            final images = item['images'] as Map<String, dynamic>? ?? {};
            final jpg = images['jpg'] as Map<String, dynamic>? ?? {};
            final coverUrl = (jpg['large_image_url'] ?? jpg['image_url'] ?? '')
                .toString();
            final title = (item['title_english'] ?? item['title'] ?? '')
                .toString()
                .trim();
            final total = isManga
                ? item['chapters'] as int?
                : item['episodes'] as int?;
            final genres = (item['genres'] as List<dynamic>? ?? [])
                .map((g) => (g['name'] ?? '').toString())
                .where((s) => s.isNotEmpty)
                .take(5)
                .toList();
            final score = item['score'] is num
                ? (item['score'] as num).toDouble()
                : null;
            return {
              'id': item['mal_id'] as int?,
              'title': title,
              'total': total,
              'coverUrl': coverUrl,
              'description': (item['synopsis'] ?? '').toString().trim(),
              'genres': genres,
              'year': item['year'] as int?,
              'score': score,
            };
          })
          .where((m) => (m['title'] as String).isNotEmpty)
          .toList();
    } catch (_) {
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search iTunes public API for Film metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchMovies(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final cacheKey = 'media_movie:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    try {
      final resp = await _dio.get(
        'https://itunes.apple.com/search',
        queryParameters: {
          'term': q,
          'media': 'movie',
          'entity': 'movie',
          'limit': 8,
        },
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['results'] as List<dynamic>? ?? [];
      final parsed = list.map<Map<String, dynamic>>((item) {
        final rawArt = (item['artworkUrl100'] ?? '').toString();
        final coverUrl = rawArt.replaceAll('100x100bb', '600x600bb');
        final millis = item['trackTimeMillis'] as int?;
        final mins = millis != null ? (millis / 60000).round() : null;
        final releaseRaw = (item['releaseDate'] ?? '').toString();
        final year = releaseRaw.length >= 4
            ? int.tryParse(releaseRaw.substring(0, 4))
            : null;
        final genre = (item['primaryGenreName'] ?? '').toString().trim();
        final desc = (item['longDescription'] ?? item['shortDescription'] ?? '')
            .toString()
            .trim();
        final director = (item['artistName'] ?? '').toString().trim();
        return {
          'id': null,
          'title': (item['trackName'] ?? '').toString(),
          'total': mins,
          'coverUrl': coverUrl,
          'description': desc,
          'genres': genre.isNotEmpty ? [genre] : <String>[],
          'year': year,
          'creator': director,
        };
      }).toList();
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
      }
      return parsed;
    } catch (_) {
      final stale = _decodeCachedList(
        await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
      );
      if (stale != null) return stale;
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Search Open Library public API for Book metadata (no API key needed)
  Future<List<Map<String, dynamic>>> searchBooks(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    _lastSearchError = null;
    final cacheKey = 'media_book:${q.toLowerCase()}';
    final cached = _decodeCachedList(
      await DaeriCacheService.instance.getJson(
        cacheKey,
        ttl: const Duration(hours: 24),
      ),
    );
    if (cached != null) return cached;

    try {
      final resp = await _dio.get(
        'https://openlibrary.org/search.json',
        queryParameters: {'q': q, 'limit': 8},
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final list = data?['docs'] as List<dynamic>? ?? [];
      final parsed = list.map<Map<String, dynamic>>((item) {
        final coverId = item['cover_i'];
        final coverUrl = coverId != null
            ? 'https://covers.openlibrary.org/b/id/$coverId-M.jpg'
            : '';
        final pages = item['number_of_pages_median'] as int?;
        final authors = (item['author_name'] as List<dynamic>? ?? [])
            .map((a) => a.toString())
            .take(2)
            .join(', ');
        final subjects = (item['subject'] as List<dynamic>? ?? [])
            .map((s) => s.toString())
            .take(4)
            .toList();
        return {
          'id': null,
          'title': (item['title'] ?? '').toString(),
          'total': pages,
          'coverUrl': coverUrl,
          'description': '',
          'genres': subjects,
          'year': item['first_publish_year'] as int?,
          'creator': authors,
        };
      }).toList();
      if (parsed.isNotEmpty) {
        await DaeriCacheService.instance.putJson(cacheKey, parsed);
      }
      return parsed;
    } catch (_) {
      final stale = _decodeCachedList(
        await DaeriCacheService.instance.getJson(cacheKey, allowStale: true),
      );
      if (stale != null) return stale;
      _lastSearchError = 'could not load data — check your internet connection';
      return [];
    }
  }

  /// Fetch rich metadata (synopsis, genres, year, score, creator) for detail page
  Future<Map<String, dynamic>?> fetchMediaDetails({
    int? id,
    required String title,
    required String type,
  }) async {
    final cacheKey = 'media_detail:$type:${id ?? title.toLowerCase()}';
    if (_detailsCache.containsKey(cacheKey)) {
      return _detailsCache[cacheKey];
    }
    final diskCached = await DaeriCacheService.instance.getJson(
      cacheKey,
      ttl: const Duration(days: 7),
    );
    if (diskCached is Map<String, dynamic>) {
      _detailsCache[cacheKey] = diskCached;
      return diskCached;
    }

    Map<String, dynamic>? result;
    if (type == 'anime' || type == 'manga') {
      final gqlType = type.toUpperCase();
      if (id != null) {
        const gql = '''
          query (\$id: Int, \$type: MediaType) {
            Media(id: \$id, type: \$type) {
              id
              title { romaji english native }
              episodes
              chapters
              seasonYear
              averageScore
              genres
              description(asHtml: false)
              coverImage { large medium }
            }
          }
        ''';
        try {
          final resp = await _dio.post(
            'https://graphql.anilist.co',
            data: {
              'query': gql,
              'variables': {'id': id, 'type': gqlType},
            },
            options: Options(headers: {'Content-Type': 'application/json'}),
          );
          final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
          final item = data?['data']?['Media'] as Map<String, dynamic>?;
          if (item != null) {
            final parsed = _parseAniListResponse({
              'data': {
                'Page': {
                  'media': [item],
                },
              },
            }, gqlType);
            if (parsed.isNotEmpty) result = parsed.first;
          }
        } catch (_) {}
      }
      if (result == null && title.trim().isNotEmpty) {
        final list = await searchAniList(title, type);
        if (list.isNotEmpty) result = list.first;
      }
    } else if (type == 'film') {
      final list = await searchMovies(title);
      if (list.isNotEmpty) result = list.first;
    } else {
      final list = await searchBooks(title);
      if (list.isNotEmpty) result = list.first;
    }

    if (result != null) {
      _detailsCache[cacheKey] = result;
      await DaeriCacheService.instance.putJson(cacheKey, result);
      return result;
    }
    final stale = await DaeriCacheService.instance.getJson(
      cacheKey,
      allowStale: true,
    );
    if (stale is Map<String, dynamic>) {
      _detailsCache[cacheKey] = stale;
      return stale;
    }
    return null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Health Tag Provider (To-Do & Habits)
// ─────────────────────────────────────────────────────────────────────────────
class HealthTagProvider extends ChangeNotifier {
  final _db = DatabaseHelper();
  List<HealthTag> _tags = [];

  List<HealthTag> get tags => List.unmodifiable(_tags);

  HealthTag? tagById(String id) {
    for (final t in _tags) {
      if (t.id == id) return t;
    }
    return null;
  }

  Future<void> load() async {
    final db = await _db.database;
    final rows = await db.query('health_tags', orderBy: 'created_at ASC');
    _tags = rows.map(HealthTag.fromMap).toList();
    notifyListeners();
  }

  Future<HealthTag?> addTag(String name, {int color = 0xFFCBB2E8}) async {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final existing = _tags.where((t) => t.name == normalized).firstOrNull;
    if (existing != null) return existing;

    final tag = HealthTag(
      id: _uuid.v4(),
      name: normalized,
      color: color,
      createdAt: DateTime.now(),
    );
    final db = await _db.database;
    await db.insert(
      'health_tags',
      tag.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    _tags.add(tag);
    notifyListeners();
    return tag;
  }

  Future<void> deleteTag(String id) async {
    final db = await _db.database;
    await db.delete('health_tags', where: 'id = ?', whereArgs: [id]);
    _tags.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}
