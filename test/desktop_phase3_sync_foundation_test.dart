import 'dart:convert';
import 'dart:io';

import 'package:daeri/core/database/db_platform_init.dart';
import 'package:daeri/core/utils/media_storage.dart';
import 'package:daeri/core/utils/sync_snapshot_builder.dart';
import 'package:daeri/core/utils/video_compressor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  setUpAll(() {
    initDatabaseForPlatform();
  });

  group('Phase 3 — MediaStorage content-addressed deduplication', () {
    test('persists by SHA-256 short hash and deduplicates identical content',
        () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_media_test_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      final src1 = File(p.join(tmp.path, 'cam_a.jpg'))
        ..writeAsBytesSync(utf8.encode('same-photo-bytes-12345'));
      final src2 = File(p.join(tmp.path, 'cam_b.JPG'))
        ..writeAsBytesSync(utf8.encode('same-photo-bytes-12345'));
      final src3 = File(p.join(tmp.path, 'clip.mp4'))
        ..writeAsBytesSync(utf8.encode('video-bytes-999'));

      final res1 = await MediaStorage.persistFile(src1.path, baseDirOverride: tmp);
      final res2 = await MediaStorage.persistFile(src2.path, baseDirOverride: tmp);
      final res3 = await MediaStorage.persistFile(src3.path, baseDirOverride: tmp);

      expect(res1.deduplicated, isFalse);
      expect(res2.deduplicated, isTrue);
      expect(res1.path, res2.path);
      expect(res1.sha256, res2.sha256);
      expect(res1.kind, MediaKind.image);
      expect(res1.extension, '.jpg');

      expect(res3.deduplicated, isFalse);
      expect(res3.kind, MediaKind.video);
      expect(p.basename(res3.path), '${res3.shortHash}.mp4');
    });
  });

  group('Phase 3 — SyncSnapshotBuilder cross-OS snapshot & path remapping', () {
    test('exports DB snapshot, remaps all media columns, and isolates device-local prefs',
        () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_snap_test_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      // Simulated Android source media files
      final androidDir = Directory(p.join(tmp.path, 'android_docs'))
        ..createSync(recursive: true);
      final photoFile = File(p.join(androidDir.path, 'img_1.jpg'))
        ..writeAsBytesSync(utf8.encode('photo-content'));
      final videoFile = File(p.join(androidDir.path, 'vid_1.mp4'))
        ..writeAsBytesSync(utf8.encode('video-content'));
      final vnFile = File(p.join(androidDir.path, 'vn_1.m4a'))
        ..writeAsBytesSync(utf8.encode('audio-content'));
      final coverFile = File(p.join(androidDir.path, 'cover_1.png'))
        ..writeAsBytesSync(utf8.encode('cover-content'));

      // Create a real on-disk SQLite DB with all media-referencing tables
      final dbFile = File(p.join(tmp.path, 'daeri.db'));
      final db = await openDatabase(
        dbFile.path,
        version: 20,
        onCreate: (d, _) async {
          await d.execute('''
            CREATE TABLE entries (
              id TEXT PRIMARY KEY,
              body TEXT NOT NULL,
              image_path TEXT,
              video_paths TEXT,
              voice_note_path TEXT,
              created_at INTEGER NOT NULL,
              updated_at INTEGER NOT NULL
            )
          ''');
          await d.execute('''
            CREATE TABLE entry_replies (
              id TEXT PRIMARY KEY,
              entry_id TEXT NOT NULL,
              body TEXT NOT NULL,
              image_path TEXT,
              video_paths TEXT,
              voice_note_path TEXT,
              created_at INTEGER NOT NULL
            )
          ''');
          await d.execute('''
            CREATE TABLE media_entries (
              id TEXT PRIMARY KEY,
              cover_url TEXT
            )
          ''');
          await d.execute('''
            CREATE TABLE settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await d.execute('''
            CREATE TABLE rollcalls (
              id TEXT PRIMARY KEY,
              photo_path TEXT,
              photo_paths TEXT,
              selfie_path TEXT
            )
          ''');
          await d.execute('''
            CREATE TABLE daet_albums (
              id TEXT PRIMARY KEY,
              cover_image_path TEXT
            )
          ''');
        },
      );

      await db.insert('entries', {
        'id': 'e1',
        'body': 'hello desktop',
        'image_path': jsonEncode([photoFile.path]),
        'video_paths': jsonEncode([videoFile.path]),
        'voice_note_path': vnFile.path,
        'created_at': 1000,
        'updated_at': 1000,
      });
      await db.insert('entry_replies', {
        'id': 'r1',
        'entry_id': 'e1',
        'body': 'reply media',
        'image_path': photoFile.path,
        'video_paths': jsonEncode([videoFile.path]),
        'voice_note_path': vnFile.path,
        'created_at': 1001,
      });
      await db.insert('media_entries', {
        'id': 'm1',
        'cover_url': coverFile.path,
      });
      await db.insert('settings', {
        'key': 'avatar_image_path',
        'value': photoFile.path,
      });
      await db.insert('rollcalls', {
        'id': 'rc1',
        'photo_path': photoFile.path,
        'photo_paths': jsonEncode([photoFile.path, coverFile.path]),
        'selfie_path': coverFile.path,
      });
      await db.insert('daet_albums', {
        'id': 'alb1',
        'cover_image_path': coverFile.path,
      });

      // Seed SharedPreferences with both syncable and device-local keys
      SharedPreferences.setMockInitialValues({
        'rpg_gold': 420,
        'plant_water_streak': 7,
        'desktop_window_width': 1280.0,
        'sync_local_media_wifi_only': true,
        'sync_oauth_refresh_token': 'secret-device-token',
      });
      final prefs = await SharedPreferences.getInstance();

      final bundle = await SyncSnapshotBuilder.buildSyncSnapshot(
        dbOverride: db,
        dbFileOverride: dbFile,
        prefsOverride: prefs,
      );

      // Validate SQLite bytes & gzip roundtrip
      expect(SyncSnapshotBuilder.isValidSqliteBytes(bundle.dbBytes), isTrue);
      final gz = SyncSnapshotBuilder.gzipCompress(bundle.dbBytes);
      expect(SyncSnapshotBuilder.gzipDecompress(gz), bundle.dbBytes);

      // 4 distinct referenced files deduplicated across 6 tables
      expect(bundle.mediaRefs.length, 4);
      expect(bundle.originalPathToMediaKey.length, 4);

      // Device-local keys excluded from exported prefs
      final decodedPrefs =
          jsonDecode(utf8.decode(bundle.prefsJsonBytes)) as Map<String, dynamic>;
      final exportedPrefs = decodedPrefs['prefs'] as Map<String, dynamic>;
      expect(exportedPrefs.containsKey('rpg_gold'), isTrue);
      expect(exportedPrefs.containsKey('plant_water_streak'), isTrue);
      expect(exportedPrefs.containsKey('desktop_window_width'), isFalse);
      expect(exportedPrefs.containsKey('sync_local_media_wifi_only'), isFalse);
      expect(exportedPrefs.containsKey('sync_oauth_refresh_token'), isFalse);

      // Simulate receiving snapshot on Windows with its own device-local settings
      SharedPreferences.setMockInitialValues({
        'rpg_gold': 10,
        'desktop_window_width': 1440.0,
        'sync_local_media_wifi_only': false,
      });
      final winPrefs = await SharedPreferences.getInstance();
      await SyncSnapshotBuilder.importPrefsMap(
        exportedPrefs,
        prefsOverride: winPrefs,
        preserveDeviceLocal: true,
      );
      expect(winPrefs.getInt('rpg_gold'), 420);
      expect(winPrefs.getInt('plant_water_streak'), 7);
      expect(winPrefs.getDouble('desktop_window_width'), 1440.0);
      expect(winPrefs.getBool('sync_local_media_wifi_only'), isFalse);

      // Remap paths in DB to simulated Windows daeri_media directory
      final winDocs = Directory(p.join(tmp.path, 'windows_docs'))
        ..createSync(recursive: true);
      final remap = await SyncSnapshotBuilder.buildLocalRemapForMediaKeys(
        bundle.originalPathToMediaKey,
        baseDirOverride: winDocs,
      );
      await SyncSnapshotBuilder.remapDbPaths(db, remap);

      final expectedPhotoPath = remap[photoFile.path]!;
      final expectedVideoPath = remap[videoFile.path]!;
      final expectedVnPath = remap[vnFile.path]!;
      final expectedCoverPath = remap[coverFile.path]!;
      expect(expectedPhotoPath, contains(p.join('windows_docs', 'daeri_media')));

      final entryRow = (await db.query('entries')).first;
      expect(jsonDecode(entryRow['image_path'] as String), [expectedPhotoPath]);
      expect(jsonDecode(entryRow['video_paths'] as String), [expectedVideoPath]);
      expect(entryRow['voice_note_path'], expectedVnPath);

      final replyRow = (await db.query('entry_replies')).first;
      expect(replyRow['image_path'], expectedPhotoPath);
      expect(jsonDecode(replyRow['video_paths'] as String), [expectedVideoPath]);
      expect(replyRow['voice_note_path'], expectedVnPath);

      final mediaRow = (await db.query('media_entries')).first;
      expect(mediaRow['cover_url'], expectedCoverPath);

      final avatarRow = (await db.query('settings')).first;
      expect(avatarRow['value'], expectedPhotoPath);

      final rollcallRow = (await db.query('rollcalls')).first;
      expect(rollcallRow['photo_path'], expectedPhotoPath);
      expect(
        jsonDecode(rollcallRow['photo_paths'] as String),
        [expectedPhotoPath, expectedCoverPath],
      );
      expect(rollcallRow['selfie_path'], expectedCoverPath);

      final albumRow = (await db.query('daet_albums')).first;
      expect(albumRow['cover_image_path'], expectedCoverPath);

      await db.close();
    });
  });

  group('Phase 3 — VideoCompressor policy', () {
    test('never compresses photos, voice notes, or original-mode videos',
        () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_vc_test_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      final photo = File(p.join(tmp.path, 'p.jpg'))
        ..writeAsBytesSync(List<int>.filled(4096, 1));
      final audio = File(p.join(tmp.path, 'v.m4a'))
        ..writeAsBytesSync(List<int>.filled(2048, 2));
      final video = File(p.join(tmp.path, 'clip.mp4'))
        ..writeAsBytesSync(List<int>.filled(8192, 3));

      var transcoderCalls = 0;
      Future<File?> spyTranscoder(File input, File output) async {
        transcoderCalls++;
        return null;
      }

      final rPhoto = await VideoCompressor.prepareForUpload(
        photo.path,
        quality: SyncMediaQuality.balanced,
        transcoderOverride: spyTranscoder,
        tempDirOverride: tmp,
      );
      final rAudio = await VideoCompressor.prepareForUpload(
        audio.path,
        quality: SyncMediaQuality.balanced,
        transcoderOverride: spyTranscoder,
        tempDirOverride: tmp,
      );
      final rOrigVideo = await VideoCompressor.prepareForUpload(
        video.path,
        quality: SyncMediaQuality.original,
        transcoderOverride: spyTranscoder,
        tempDirOverride: tmp,
      );

      expect(transcoderCalls, 0);
      expect(rPhoto.wasCompressed, isFalse);
      expect(rAudio.wasCompressed, isFalse);
      expect(rOrigVideo.wasCompressed, isFalse);
    });

    test('compresses balanced-mode video when smaller and falls back on error',
        () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_vc_bal_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      final video = File(p.join(tmp.path, 'big.mp4'))
        ..writeAsBytesSync(List<int>.filled(10000, 7));

      final compressed = await VideoCompressor.prepareForUpload(
        video.path,
        quality: SyncMediaQuality.balanced,
        tempDirOverride: tmp,
        transcoderOverride: (input, output) async {
          await output.writeAsBytes(List<int>.filled(2500, 9), flush: true);
          return output;
        },
      );
      expect(compressed.wasCompressed, isTrue);
      expect(compressed.isTemporaryFile, isTrue);
      expect(compressed.sizeBytes, 2500);

      // Failure fallback never blocks upload
      final fallback = await VideoCompressor.prepareForUpload(
        video.path,
        quality: SyncMediaQuality.balanced,
        tempDirOverride: tmp,
        transcoderOverride: (input, output) async =>
            throw Exception('encoder missing'),
      );
      expect(fallback.wasCompressed, isFalse);
      expect(fallback.path, video.path);
      expect(fallback.sizeBytes, 10000);
    });
  });
}
