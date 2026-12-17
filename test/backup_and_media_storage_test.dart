import 'dart:convert';
import 'dart:io';

import 'package:daeri/core/utils/backup_snapshot_helper.dart';
import 'package:daeri/core/utils/media_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'test_db_helper.dart';

void main() {
  setUpAll(() {
    initTestDatabase();
  });

  group('MediaStorage content-addressed deduplication', () {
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

      final res1 =
          await MediaStorage.persistFile(src1.path, baseDirOverride: tmp);
      final res2 =
          await MediaStorage.persistFile(src2.path, baseDirOverride: tmp);
      final res3 =
          await MediaStorage.persistFile(src3.path, baseDirOverride: tmp);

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

  group('BackupSnapshotHelper cross-OS snapshot & path remapping', () {
    test('exports DB bytes, remaps all media columns, and isolates device-local prefs',
        () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_snap_test_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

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

      final dbFile = File(p.join(tmp.path, 'daeri.db'));
      final db = await openDatabase(
        dbFile.path,
        version: 22,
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

      final dbBytes = await BackupSnapshotHelper.checkpointAndReadDbBytes(
        dbOverride: db,
        dbFileOverride: dbFile,
      );
      expect(BackupSnapshotHelper.isValidSqliteBytes(dbBytes), isTrue);

      final referenced =
          await BackupSnapshotHelper.collectReferencedMediaPaths(db);
      expect(referenced.length, 4);
      expect(referenced, contains(photoFile.path));
      expect(referenced, contains(videoFile.path));
      expect(referenced, contains(vnFile.path));
      expect(referenced, contains(coverFile.path));

      // Seed SharedPreferences and verify lossless export/import roundtrip
      SharedPreferences.setMockInitialValues({
        'rpg_gold': 420,
        'plant_water_streak': 7,
      });
      final prefs = await SharedPreferences.getInstance();
      final exportedPrefs = await BackupSnapshotHelper.exportPrefsMap(
        prefsOverride: prefs,
      );
      expect(exportedPrefs.containsKey('rpg_gold'), isTrue);
      expect(exportedPrefs.containsKey('plant_water_streak'), isTrue);

      // Restore prefs onto a fresh device
      SharedPreferences.setMockInitialValues({'rpg_gold': 10});
      final targetPrefs = await SharedPreferences.getInstance();
      await BackupSnapshotHelper.importPrefsMap(
        exportedPrefs,
        prefsOverride: targetPrefs,
      );
      expect(targetPrefs.getInt('rpg_gold'), 420);
      expect(targetPrefs.getInt('plant_water_streak'), 7);

      // Remap paths in DB to restored daeri_media directory
      final restoredMedia = Directory(p.join(tmp.path, 'restored_docs', 'daeri_media'))
        ..createSync(recursive: true);
      final remap = {
        photoFile.path: p.join(restoredMedia.path, 'img_1.jpg'),
        videoFile.path: p.join(restoredMedia.path, 'vid_1.mp4'),
        vnFile.path: p.join(restoredMedia.path, 'vn_1.m4a'),
        coverFile.path: p.join(restoredMedia.path, 'cover_1.png'),
      };
      await BackupSnapshotHelper.remapDbPaths(db, remap);

      final entryRow = (await db.query('entries')).first;
      expect(jsonDecode(entryRow['image_path'] as String), [remap[photoFile.path]]);
      expect(jsonDecode(entryRow['video_paths'] as String), [remap[videoFile.path]]);
      expect(entryRow['voice_note_path'], remap[vnFile.path]);

      final replyRow = (await db.query('entry_replies')).first;
      expect(replyRow['image_path'], remap[photoFile.path]);
      expect(jsonDecode(replyRow['video_paths'] as String), [remap[videoFile.path]]);
      expect(replyRow['voice_note_path'], remap[vnFile.path]);

      final mediaRow = (await db.query('media_entries')).first;
      expect(mediaRow['cover_url'], remap[coverFile.path]);

      final avatarRow = (await db.query('settings')).first;
      expect(avatarRow['value'], remap[photoFile.path]);

      final rollcallRow = (await db.query('rollcalls')).first;
      expect(rollcallRow['photo_path'], remap[photoFile.path]);
      expect(
        jsonDecode(rollcallRow['photo_paths'] as String),
        [remap[photoFile.path], remap[coverFile.path]],
      );
      expect(rollcallRow['selfie_path'], remap[coverFile.path]);

      final albumRow = (await db.query('daet_albums')).first;
      expect(albumRow['cover_image_path'], remap[coverFile.path]);

      await db.close();
    });
  });
}
