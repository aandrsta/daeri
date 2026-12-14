import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../database/database_helper.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import 'media_storage.dart';
import 'platform_helper.dart';
import 'sync_snapshot_builder.dart';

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

  /// Exports SQLite DB, SharedPreferences, and referenced local media to a `.zip`.
  static Future<File> createBackupZip() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;

    final archive = Archive();

    // 1. Checkpoint WAL & add SQLite database
    final dbBytes = await SyncSnapshotBuilder.checkpointAndReadDbBytes(
      dbOverride: db,
    );
    archive.addFile(ArchiveFile('daeri.db', dbBytes.length, dbBytes));

    // 2. Dump syncable SharedPreferences losslessly
    final prefsMap = await SyncSnapshotBuilder.exportPrefsMap(
      includeDeviceLocal: false,
    );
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
    final referencedPaths =
        await SyncSnapshotBuilder.collectReferencedMediaPaths(db);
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

  /// Creates and shares (mobile) or saves (desktop) the `.zip` backup.
  static Future<File> exportAndShareBackup() async {
    final zipFile = await createBackupZip();
    await PlatformHelper.shareOrSaveFile(
      zipFile.path,
      text: 'daeri backup',
      dialogTitle: 'save daeri backup',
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
    if (!SyncSnapshotBuilder.isValidSqliteBytes(dbContent)) {
      return const RestoreResult(
        success: false,
        message: 'invalid backup: corrupted database header',
      );
    }

    // Close active DB before overwriting
    final dbHelper = DatabaseHelper();
    await dbHelper.close();

    final dbDir = await PlatformHelper.resolveDatabaseDirectory();
    final dbFile = File(p.join(dbDir, 'daeri.db'));
    await dbFile.writeAsBytes(dbContent, flush: true);

    // Restore media files into canonical daeri_media directory
    final restoredMediaDir = await MediaStorage.resolveMediaDirectory();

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
      await SyncSnapshotBuilder.remapDbPaths(db, pathRemap);
    }

    // Restore SharedPreferences (preserving device-local desktop/sync settings)
    final prefsEntry = archive.findFile('prefs_backup.json');
    if (prefsEntry != null) {
      try {
        final decoded =
            jsonDecode(utf8.decode(prefsEntry.content as List<int>))
                as Map<String, dynamic>;
        final rawPrefs = decoded['prefs'] as Map<String, dynamic>?;
        if (rawPrefs != null) {
          await SyncSnapshotBuilder.importPrefsMap(
            rawPrefs,
            preserveDeviceLocal: true,
          );
        }
      } catch (_) {}
    }

    // Reload all providers without restarting the app
    if (context.mounted) {
      await reloadAllProviders(context);
    }

    return const RestoreResult(
      success: true,
      message: 'backup restored',
    );
  }

  static Future<void> reloadAllProviders(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final journal = context.read<JournalProvider>();
    final habits = context.read<HabitProvider>();
    final media = context.read<MediaProvider>();
    final todos = context.read<TodoProvider>();
    final cycle = context.read<CycleProvider>();
    final plant = context.read<PlantProvider>();
    final badges = context.read<BadgeProvider>();
    final rpg = context.read<RpgProvider>();
    T? tryRead<T>() {
      try {
        return context.read<T>();
      } on ProviderNotFoundException {
        return null;
      }
    }

    final codex = tryRead<CodexProvider>();
    final rollcall = tryRead<RollcallProvider>();
    final planEvents = tryRead<PlanEventProvider>();
    final expenses = tryRead<ExpenseProvider>();
    final healthTags = tryRead<HealthTagProvider>();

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
      if (planEvents != null) planEvents.loadEvents(),
      if (expenses != null) expenses.load(),
      if (healthTags != null) healthTags.load(),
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
    final referenced =
        await SyncSnapshotBuilder.collectReferencedMediaPaths(db);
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

    await PlatformHelper.shareOrSaveFile(
      file.path,
      text: 'daeri cycle summary',
      dialogTitle: 'save cycle summary',
    );
  }
}
