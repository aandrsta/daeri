import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../providers/providers.dart';

class OrphanScanResult {
  final List<File> files;
  final int totalBytes;

  const OrphanScanResult({required this.files, required this.totalBytes});

  String get formattedSize {
    if (totalBytes < 1024) return '$totalBytes b';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} kb';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} mb';
  }
}

class RestoreResult {
  final bool cancelled;
  final bool success;
  final String message;

  const RestoreResult({
    this.cancelled = false,
    required this.success,
    required this.message,
  });
}

class BackupService {
  static const _sqliteHeader = 'SQLite format 3\u0000';
  static const _mediaExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.heic',
    '.m4a',
    '.aac',
    '.mp3',
    '.wav',
    '.ogg',
    '.mp4',
    '.mov',
  };

  static void _addPathOrJsonList(Set<String> paths, String? raw) {
    if (raw == null || raw.isEmpty) return;
    if (raw.startsWith('[')) {
      try {
        final list = List<String>.from(jsonDecode(raw));
        for (final item in list) {
          if (item.isNotEmpty && !item.startsWith('http')) {
            paths.add(item);
          }
        }
      } catch (_) {}
      return;
    }
    if (!raw.startsWith('http')) {
      paths.add(raw);
    }
  }

  /// Collects all local file paths referenced in SQLite tables.
  static Future<Set<String>> _collectReferencedMediaPaths(Database db) async {
    final paths = <String>{};

    final entries = await db.query(
      'entries',
      columns: ['image_path', 'video_paths', 'voice_note_path'],
    );
    for (final row in entries) {
      _addPathOrJsonList(paths, row['image_path'] as String?);
      _addPathOrJsonList(paths, row['video_paths'] as String?);
      _addPathOrJsonList(paths, row['voice_note_path'] as String?);
    }

    final replies = await db.query(
      'entry_replies',
      columns: ['image_path', 'video_paths', 'voice_note_path'],
    );
    for (final row in replies) {
      _addPathOrJsonList(paths, row['image_path'] as String?);
      _addPathOrJsonList(paths, row['video_paths'] as String?);
      _addPathOrJsonList(paths, row['voice_note_path'] as String?);
    }

    final media = await db.query('media_entries', columns: ['cover_url']);
    for (final row in media) {
      final cover = row['cover_url'] as String?;
      if (cover != null && cover.isNotEmpty && !cover.startsWith('http')) {
        paths.add(cover);
      }
    }

    final settingsRows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['avatar_image_path'],
    );
    for (final row in settingsRows) {
      final val = row['value'] as String?;
      if (val != null && val.isNotEmpty && !val.startsWith('http')) {
        paths.add(val);
      }
    }

    try {
      final rollcallRows = await db.query('rollcalls');
      for (final row in rollcallRows) {
        _addPathOrJsonList(paths, row['photo_path'] as String?);
        _addPathOrJsonList(paths, row['photo_paths'] as String?);
        _addPathOrJsonList(paths, row['selfie_path'] as String?);
      }
    } catch (_) {}

    try {
      final albumRows = await db.query(
        'daet_albums',
        columns: ['cover_image_path'],
      );
      for (final row in albumRows) {
        _addPathOrJsonList(paths, row['cover_image_path'] as String?);
      }
    } catch (_) {}

    return paths;
  }

  /// Exports SQLite DB, SharedPreferences, and referenced local media to a `.zip`.
  static Future<File> createBackupZip() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    final dbDir = await getDatabasesPath();
    final dbFile = File(p.join(dbDir, 'daeri.db'));
    if (!dbFile.existsSync()) {
      throw Exception('database file not found');
    }

    final archive = Archive();

    // 1. Add SQLite database
    final dbBytes = await dbFile.readAsBytes();
    archive.addFile(ArchiveFile('daeri.db', dbBytes.length, dbBytes));

    // 2. Dump SharedPreferences losslessly
    final prefs = await SharedPreferences.getInstance();
    final prefsMap = <String, Map<String, dynamic>>{};
    for (final key in prefs.getKeys()) {
      final val = prefs.get(key);
      if (val is bool) {
        prefsMap[key] = {'t': 'bool', 'v': val};
      } else if (val is int) {
        prefsMap[key] = {'t': 'int', 'v': val};
      } else if (val is double) {
        prefsMap[key] = {'t': 'double', 'v': val};
      } else if (val is String) {
        prefsMap[key] = {'t': 'string', 'v': val};
      } else if (val is List<String>) {
        prefsMap[key] = {'t': 'stringList', 'v': val};
      }
    }
    final prefsJson = utf8.encode(
      jsonEncode({
        'version': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'prefs': prefsMap,
      }),
    );
    archive.addFile(
      ArchiveFile('prefs_backup.json', prefsJson.length, prefsJson),
    );

    // 3. Pack local media files
    final referencedPaths = await _collectReferencedMediaPaths(db);
    final mediaMap = <String, String>{};
    final usedNames = <String>{};
    var idx = 0;

    for (final origPath in referencedPaths) {
      final file = File(origPath);
      if (!file.existsSync()) continue;
      var baseName = p.basename(origPath);
      if (usedNames.contains(baseName)) {
        baseName = '${idx}_$baseName';
      }
      usedNames.add(baseName);
      idx++;
      final zipEntryPath = 'media/$baseName';
      final bytes = await file.readAsBytes();
      archive.addFile(ArchiveFile(zipEntryPath, bytes.length, bytes));
      mediaMap[origPath] = zipEntryPath;
    }

    final manifestBytes = utf8.encode(
      jsonEncode({
        'app': 'daeri',
        'version': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'mediaFiles': mediaMap,
      }),
    );
    archive.addFile(
      ArchiveFile('manifest.json', manifestBytes.length, manifestBytes),
    );

    final zipBytes = ZipEncoder().encode(archive);
    final tempDir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final outFile = File(p.join(tempDir.path, 'daeri_backup_$stamp.zip'));
    await outFile.writeAsBytes(zipBytes, flush: true);
    return outFile;
  }

  /// Creates and shares the `.zip` backup via system share sheet.
  static Future<File> exportAndShareBackup() async {
    final zipFile = await createBackupZip();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(zipFile.path)],
        text: 'daeri backup',
      ),
    );
    return zipFile;
  }

  /// Picks a `.zip` backup, validates it, restores DB + prefs + media, and reloads providers.
  static Future<RestoreResult> pickAndRestoreBackup(BuildContext context) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['zip'],
    );
    if (picked.isEmpty) {
      return const RestoreResult(
        cancelled: true,
        success: false,
        message: 'restore cancelled',
      );
    }

    final file = picked.first;
    final bytes = file.path != null
        ? await File(file.path!).readAsBytes()
        : null;
    if (bytes == null || bytes.isEmpty) {
      return const RestoreResult(
        success: false,
        message: 'could not read backup file',
      );
    }

    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return const RestoreResult(
        success: false,
        message: 'invalid zip archive',
      );
    }

    final dbEntry = archive.findFile('daeri.db');
    if (dbEntry == null) {
      return const RestoreResult(
        success: false,
        message: 'invalid backup: daeri.db not found',
      );
    }

    final dbContent = dbEntry.content as List<int>;
    if (dbContent.length < 16 ||
        utf8.decode(dbContent.sublist(0, 16), allowMalformed: true) !=
            _sqliteHeader) {
      return const RestoreResult(
        success: false,
        message: 'invalid backup: corrupted database header',
      );
    }

    // Close active DB before overwriting
    final dbHelper = DatabaseHelper();
    await dbHelper.close();

    final dbDir = await getDatabasesPath();
    final dbFile = File(p.join(dbDir, 'daeri.db'));
    await dbFile.writeAsBytes(dbContent, flush: true);

    // Restore media files into application documents directory
    final docsDir = await getApplicationDocumentsDirectory();
    final restoredMediaDir = Directory(p.join(docsDir.path, 'restored_media'));
    if (!restoredMediaDir.existsSync()) {
      restoredMediaDir.createSync(recursive: true);
    }

    final pathRemap = <String, String>{};
    final manifestEntry = archive.findFile('manifest.json');
    Map<String, String> origToZip = {};
    if (manifestEntry != null) {
      try {
        final decoded =
            jsonDecode(utf8.decode(manifestEntry.content as List<int>))
                as Map<String, dynamic>;
        final rawMap = decoded['mediaFiles'] as Map<String, dynamic>?;
        if (rawMap != null) {
          origToZip = rawMap.map((k, v) => MapEntry(k, v.toString()));
        }
      } catch (_) {}
    }

    final zipToNewPath = <String, String>{};
    for (final entry in archive.files) {
      if (!entry.isFile || !entry.name.startsWith('media/')) continue;
      final fileName = p.basename(entry.name);
      final target = File(p.join(restoredMediaDir.path, fileName));
      await target.writeAsBytes(entry.content as List<int>, flush: true);
      zipToNewPath[entry.name] = target.path;
    }

    for (final e in origToZip.entries) {
      final newPath = zipToNewPath[e.value];
      if (newPath != null) {
        pathRemap[e.key] = newPath;
      }
    }

    // Remap paths inside restored SQLite DB if needed
    if (pathRemap.isNotEmpty) {
      final db = await dbHelper.database;
      await _remapDbPaths(db, pathRemap);
    }

    // Restore SharedPreferences
    final prefsEntry = archive.findFile('prefs_backup.json');
    if (prefsEntry != null) {
      try {
        final decoded =
            jsonDecode(utf8.decode(prefsEntry.content as List<int>))
                as Map<String, dynamic>;
        final rawPrefs = decoded['prefs'] as Map<String, dynamic>?;
        if (rawPrefs != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
          for (final entry in rawPrefs.entries) {
            final item = entry.value;
            if (item is! Map<String, dynamic>) continue;
            final type = item['t'];
            final val = item['v'];
            if (type == 'bool' && val is bool) {
              await prefs.setBool(entry.key, val);
            } else if (type == 'int' && val is int) {
              await prefs.setInt(entry.key, val);
            } else if (type == 'double' && val is num) {
              await prefs.setDouble(entry.key, val.toDouble());
            } else if (type == 'string' && val is String) {
              await prefs.setString(entry.key, val);
            } else if (type == 'stringList' && val is List) {
              await prefs.setStringList(
                entry.key,
                val.map((e) => e.toString()).toList(),
              );
            }
          }
        }
      } catch (_) {}
    }

    // Reload all providers without restarting the app
    if (context.mounted) {
      await _reloadAllProviders(context);
    }

    return const RestoreResult(
      success: true,
      message: 'backup restored',
    );
  }

  static Future<void> _remapDbPaths(
    Database db,
    Map<String, String> remap,
  ) async {
    final entries = await db.query(
      'entries',
      columns: ['id', 'image_paths', 'voice_note_path'],
    );
    for (final row in entries) {
      final id = row['id'] as String;
      var changed = false;
      String? nextImages = row['image_paths'] as String?;
      String? nextVn = row['voice_note_path'] as String?;

      if (nextImages != null && nextImages.isNotEmpty) {
        try {
          final list = List<String>.from(jsonDecode(nextImages));
          final mapped = list.map((path) {
            if (remap.containsKey(path)) {
              changed = true;
              return remap[path]!;
            }
            return path;
          }).toList();
          nextImages = jsonEncode(mapped);
        } catch (_) {}
      }
      if (nextVn != null && remap.containsKey(nextVn)) {
        nextVn = remap[nextVn];
        changed = true;
      }
      if (changed) {
        await db.update(
          'entries',
          {'image_paths': nextImages, 'voice_note_path': nextVn},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }

    final replies = await db.query(
      'entry_replies',
      columns: ['id', 'image_path'],
    );
    for (final row in replies) {
      final img = row['image_path'] as String?;
      if (img != null && remap.containsKey(img)) {
        await db.update(
          'entry_replies',
          {'image_path': remap[img]},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }

    final media = await db.query(
      'media_entries',
      columns: ['id', 'cover_url'],
    );
    for (final row in media) {
      final cover = row['cover_url'] as String?;
      if (cover != null && remap.containsKey(cover)) {
        await db.update(
          'media_entries',
          {'cover_url': remap[cover]},
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }

    final settingsRows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['avatar_image_path'],
    );
    for (final row in settingsRows) {
      final val = row['value'] as String?;
      if (val != null && remap.containsKey(val)) {
        await db.update(
          'settings',
          {'value': remap[val]},
          where: 'key = ?',
          whereArgs: ['avatar_image_path'],
        );
      }
    }

    try {
      final rollcalls = await db.query('rollcalls');
      for (final row in rollcalls) {
        final updates = <String, Object?>{};
        final photo = row['photo_path'] as String?;
        final photoListRaw = row['photo_paths'] as String?;
        final selfie = row['selfie_path'] as String?;
        if (photo != null && remap.containsKey(photo)) {
          updates['photo_path'] = remap[photo];
        }
        if (photoListRaw != null && photoListRaw.startsWith('[')) {
          try {
            final list = List<String>.from(jsonDecode(photoListRaw));
            var listChanged = false;
            final mapped = list.map((path) {
              if (remap.containsKey(path)) {
                listChanged = true;
                return remap[path]!;
              }
              return path;
            }).toList();
            if (listChanged) {
              updates['photo_paths'] = jsonEncode(mapped);
            }
          } catch (_) {}
        }
        if (selfie != null && remap.containsKey(selfie)) {
          updates['selfie_path'] = remap[selfie];
        }
        if (updates.isNotEmpty) {
          await db.update(
            'rollcalls',
            updates,
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    } catch (_) {}

    try {
      final albums = await db.query(
        'daet_albums',
        columns: ['id', 'cover_image_path'],
      );
      for (final row in albums) {
        final cover = row['cover_image_path'] as String?;
        if (cover != null && remap.containsKey(cover)) {
          await db.update(
            'daet_albums',
            {'cover_image_path': remap[cover]},
            where: 'id = ?',
            whereArgs: [row['id']],
          );
        }
      }
    } catch (_) {}
  }

  static Future<void> _reloadAllProviders(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final journal = context.read<JournalProvider>();
    final habits = context.read<HabitProvider>();
    final media = context.read<MediaProvider>();
    final todos = context.read<TodoProvider>();
    final cycle = context.read<CycleProvider>();
    final plant = context.read<PlantProvider>();
    final badges = context.read<BadgeProvider>();
    final rpg = context.read<RpgProvider>();
    CodexProvider? codex;
    try {
      codex = context.read<CodexProvider>();
    } on ProviderNotFoundException {
      codex = null;
    }
    RollcallProvider? rollcall;
    try {
      rollcall = context.read<RollcallProvider>();
    } on ProviderNotFoundException {
      rollcall = null;
    }

    await Future.wait([
      settings.load(),
      journal.loadEntries(),
      habits.loadHabits(),
      media.loadMedia(),
      todos.loadTodos(),
      cycle.loadLogs(),
      plant.load(),
      badges.load(),
      rpg.load(),
      if (codex != null) codex.load(),
      if (rollcall != null) rollcall.load(),
    ]);
    if (codex != null) {
      await codex.syncFromExistingData(
        harvests: plant.harvests,
        gear: rpg.gear,
        starShards: rpg.starShards,
        dungeonKeys: rpg.dungeonKeys,
        raidKeys: rpg.raidKeys,
        fertilizerTickets: plant.fertilizerTickets,
        starPrisms: rpg.starPrisms,
      );
    }
    rpg.updatePassiveBonuses(
      unlockedSpeciesCount: plant.unlockedSpeciesCount,
      unlockedBadgesCount: badges.unlockedCount,
    );
  }

  /// Scans app documents directory for unreferenced media files.
  static Future<OrphanScanResult> scanOrphanMedia() async {
    final db = await DatabaseHelper().database;
    final referenced = await _collectReferencedMediaPaths(db);
    final docsDir = await getApplicationDocumentsDirectory();

    final orphans = <File>[];
    var totalBytes = 0;

    if (docsDir.existsSync()) {
      await for (final entity in docsDir.list(recursive: true)) {
        if (entity is! File) continue;
        final ext = p.extension(entity.path).toLowerCase();
        if (!_mediaExtensions.contains(ext)) continue;
        if (!referenced.contains(entity.path)) {
          orphans.add(entity);
          totalBytes += await entity.length();
        }
      }
    }

    return OrphanScanResult(files: orphans, totalBytes: totalBytes);
  }

  /// Deletes the given orphan files and returns bytes freed.
  static Future<int> cleanOrphanMedia(List<File> files) async {
    var freed = 0;
    for (final file in files) {
      if (!file.existsSync()) continue;
      try {
        final len = await file.length();
        await file.delete();
        freed += len;
      } catch (_) {}
    }
    return freed;
  }

  /// Formats cycle history summary as lowercase Markdown text.
  static String buildCycleSummaryMarkdown(
    List<CycleLog> logs, {
    double? avgCycleLength,
    DateTime? nextPredicted,
  }) {
    final buf = StringBuffer();
    buf.writeln('# daeri cycle summary');
    buf.writeln();
    if (avgCycleLength != null) {
      buf.writeln('- average cycle length: ${avgCycleLength.round()} days');
    }
    if (nextPredicted != null) {
      buf.writeln(
        '- next predicted period: ${DateFormat('MMM d, yyyy').format(nextPredicted).toLowerCase()}',
      );
    }
    buf.writeln('- total logged cycles: ${logs.length}');
    buf.writeln();
    buf.writeln('## history');
    for (final log in logs) {
      final startDt = DateTime.tryParse(log.startDate);
      final endDt = log.endDate != null ? DateTime.tryParse(log.endDate!) : null;
      final start = startDt != null
          ? DateFormat('MMM d, yyyy').format(startDt).toLowerCase()
          : log.startDate;
      final end = endDt != null
          ? DateFormat('MMM d, yyyy').format(endDt).toLowerCase()
          : (log.endDate ?? 'ongoing');
      final dur = (startDt != null && endDt != null)
          ? '${endDt.difference(startDt).inDays + 1}d'
          : '-';
      final flow = (log.flow ?? 'not set').toLowerCase();
      buf.writeln('- **$start → $end** ($dur) · flow: $flow');
      if (log.symptoms.isNotEmpty) {
        buf.writeln('  - symptoms: ${log.symptoms.join(', ').toLowerCase()}');
      }
      if ((log.notes ?? '').trim().isNotEmpty) {
        buf.writeln('  - notes: ${log.notes!.trim().toLowerCase()}');
      }
    }
    return buf.toString();
  }

  /// Exports cycle summary as a shareable `.md` or `.json` file.
  static Future<void> shareCycleSummary({
    required List<CycleLog> logs,
    double? avgCycleLength,
    DateTime? nextPredicted,
    bool asJson = false,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
    final ext = asJson ? 'json' : 'md';
    final file = File(p.join(tempDir.path, 'daeri_cycle_$stamp.$ext'));

    if (asJson) {
      final payload = {
        'exportedAt': DateTime.now().toIso8601String(),
        'averageCycleLength': avgCycleLength,
        'nextPredicted': nextPredicted?.toIso8601String(),
        'logs': logs.map((l) => l.toMap()).toList(),
      };
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );
    } else {
      await file.writeAsString(
        buildCycleSummaryMarkdown(
          logs,
          avgCycleLength: avgCycleLength,
          nextPredicted: nextPredicted,
        ),
      );
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'daeri cycle summary',
      ),
    );
  }
}
