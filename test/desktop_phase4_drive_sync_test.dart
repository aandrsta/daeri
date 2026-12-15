import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:daeri/core/database/db_platform_init.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/sync/drive_sync_client.dart';
import 'package:daeri/core/sync/google_auth_service.dart';
import 'package:daeri/core/sync/sync_engine.dart';
import 'package:daeri/core/sync/sync_models.dart';
import 'package:daeri/core/sync/sync_provider.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/video_compressor.dart';
import 'package:daeri/features/settings/sync_settings_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _FakeAuth implements SyncAuthProvider {
  _FakeAuth({this.account});

  SyncAccountInfo? account;

  @override
  SyncAccountInfo? get currentAccount => account;

  @override
  bool get isSignedIn => account != null;

  @override
  Future<SyncAccountInfo?> restoreSession() async => account;

  @override
  Future<SyncAccountInfo> signIn() async {
    account ??= const SyncAccountInfo(
      email: 'daeri.user@gmail.com',
      displayName: 'dini',
    );
    return account!;
  }

  @override
  Future<String?> getValidAccessToken() async =>
      account != null ? 'fake-access-token' : null;

  @override
  Future<void> signOut() async {
    account = null;
  }
}

class _FakeDrive implements CloudDriveClient {
  int _seq = 1;
  String? _manifestId;
  final Map<String, ({String name, Uint8List bytes, Map<String, String> props})>
  files = {};

  @override
  Future<({String fileId, SyncManifest manifest})?> fetchManifest() async {
    if (_manifestId == null || !files.containsKey(_manifestId)) return null;
    final raw = files[_manifestId]!.bytes;
    final json = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
    return (fileId: _manifestId!, manifest: SyncManifest.fromJson(json));
  }

  @override
  Future<String> uploadManifest(
    SyncManifest manifest, {
    String? existingFileId,
  }) async {
    final id = existingFileId ?? 'file_${_seq++}';
    _manifestId = id;
    files[id] = (
      name: DriveSyncClient.manifestFileName,
      bytes: Uint8List.fromList(utf8.encode(jsonEncode(manifest.toJson()))),
      props: const {'daeriType': 'manifest'},
    );
    return id;
  }

  @override
  Future<String> uploadBytes({
    required String name,
    required Uint8List bytes,
    required String mimeType,
    Map<String, String>? appProperties,
  }) async {
    final id = 'file_${_seq++}';
    files[id] = (
      name: name,
      bytes: Uint8List.fromList(bytes),
      props: Map<String, String>.from(appProperties ?? const {}),
    );
    return id;
  }

  @override
  Future<String> uploadFileResumable({
    required String name,
    required File file,
    required String mimeType,
    Map<String, String>? appProperties,
    void Function(int sent, int total)? onProgress,
  }) async {
    final bytes = await file.readAsBytes();
    onProgress?.call(bytes.length, bytes.length);
    return uploadBytes(
      name: name,
      bytes: bytes,
      mimeType: mimeType,
      appProperties: appProperties,
    );
  }

  @override
  Future<Uint8List> downloadBytes(String fileId) async {
    final entry = files[fileId];
    if (entry == null) throw StateError('missing file $fileId');
    return Uint8List.fromList(entry.bytes);
  }

  @override
  Future<void> downloadToFile(
    String fileId,
    File destination, {
    void Function(int received, int total)? onProgress,
  }) async {
    final bytes = await downloadBytes(fileId);
    if (!destination.parent.existsSync()) {
      await destination.parent.create(recursive: true);
    }
    await destination.writeAsBytes(bytes, flush: true);
    onProgress?.call(bytes.length, bytes.length);
  }

  @override
  Future<List<CloudDriveFile>> listAppDataFiles() async => files.entries
      .map(
        (e) => CloudDriveFile(
          id: e.key,
          name: e.value.name,
          size: e.value.bytes.length,
          appProperties: e.value.props,
        ),
      )
      .toList();

  @override
  Future<void> deleteFile(String fileId) async {
    files.remove(fileId);
  }
}

Future<Database> _createMinimalDaeriDb(String path) async {
  return openDatabase(
    path,
    version: 20,
    onCreate: (db, _) async {
      await db.execute('''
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
      await db.execute('''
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
      await db.execute(
        'CREATE TABLE media_entries (id TEXT PRIMARY KEY, cover_url TEXT)',
      );
      await db.execute(
        'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
      );
      await db.execute(
        'CREATE TABLE rollcalls (id TEXT PRIMARY KEY, photo_path TEXT, photo_paths TEXT, selfie_path TEXT)',
      );
      await db.execute(
        'CREATE TABLE daet_albums (id TEXT PRIMARY KEY, cover_image_path TEXT)',
      );
    },
  );
}

void main() {
  setUpAll(() {
    initDatabaseForPlatform();
  });

  group('Phase 4 — SyncEngine push, pull, Wi-Fi queue & on-demand video', () {
    test('pushes on mobile data (deferring media), flushes on Wi-Fi, then pulls to another OS with on-demand video', () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_sync_e2e_');
      addTearDown(() async {
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      final fakeDrive = _FakeDrive();
      final auth = _FakeAuth(
        account: const SyncAccountInfo(email: 'dini@gmail.com'),
      );

      // ── Device A (Android-like) ──────────────────────────────────────────
      final devADir = Directory(p.join(tmp.path, 'android'))..createSync();
      final dbAFile = File(p.join(devADir.path, 'daeri.db'));
      final dbA = await _createMinimalDaeriDb(dbAFile.path);
      final photoA = File(p.join(devADir.path, 'photo_1.jpg'))
        ..writeAsBytesSync(utf8.encode('jpeg-bytes-aaa'));
      final videoA = File(p.join(devADir.path, 'video_1.mp4'))
        ..writeAsBytesSync(utf8.encode('mp4-bytes-bbb'));

      await dbA.insert('entries', {
        'id': 'e1',
        'body': 'synced from phone',
        'image_path': jsonEncode([photoA.path]),
        'video_paths': jsonEncode([videoA.path]),
        'voice_note_path': null,
        'created_at': 1000,
        'updated_at': 1000,
      });

      SharedPreferences.setMockInitialValues({
        'rpg_gold': 999,
        'sync_local_media_wifi_only': true,
      });
      final prefsA = await SharedPreferences.getInstance();

      var onWifi = false;
      final engineA = SyncEngine(
        auth: auth,
        drive: fakeDrive,
        isUnmeteredNetwork: () async => onWifi,
        mediaBaseDirOverride: devADir,
        dbFileOverride: dbAFile,
        dbOverride: dbA,
        prefsOverride: prefsA,
      );

      // 1. Push while on mobile data (wifiOnly: true) -> DB pushes, 2 media wait
      final pushCellular = await engineA.syncNow(
        mediaQuality: SyncMediaQuality.original,
        wifiOnly: true,
        videoOnDemand: true,
      );
      expect(pushCellular.outcome, SyncOutcome.pushed);
      expect(pushCellular.uploadedMediaCount, 0);
      expect(pushCellular.deferredMediaCount, 2);
      expect((await engineA.loadUploadQueue()).length, 2);

      // 2. Wi-Fi connects -> queued photo & video upload immediately
      onWifi = true;
      final flushWifi = await engineA.syncNow(
        mediaQuality: SyncMediaQuality.original,
        wifiOnly: true,
        videoOnDemand: true,
      );
      expect(flushWifi.outcome, SyncOutcome.upToDate);
      expect(flushWifi.uploadedMediaCount, 2);
      expect(flushWifi.deferredMediaCount, 0);
      expect(await engineA.loadUploadQueue(), isEmpty);
      await dbA.close();

      // ── Device B (Windows-like) pulls with videoOnDemand: true ───────────
      final devBDir = Directory(p.join(tmp.path, 'windows'))..createSync();
      final dbBFile = File(p.join(devBDir.path, 'daeri.db'));
      final dbBInit = await _createMinimalDaeriDb(dbBFile.path);
      await dbBInit.close();

      SharedPreferences.setMockInitialValues({
        'rpg_gold': 5,
        'desktop_window_width': 1366.0,
      });
      final prefsB = await SharedPreferences.getInstance();

      var reloaded = false;
      final engineB = SyncEngine(
        auth: auth,
        drive: fakeDrive,
        isUnmeteredNetwork: () async => true,
        mediaBaseDirOverride: devBDir,
        dbFileOverride: dbBFile,
        prefsOverride: prefsB,
      );

      final pullRes = await engineB.syncNow(
        mediaQuality: SyncMediaQuality.balanced,
        wifiOnly: true,
        videoOnDemand: true,
        onLocalDataReplaced: () async => reloaded = true,
      );
      expect(pullRes.outcome, SyncOutcome.pulled);
      expect(reloaded, isTrue);
      // Only photo downloaded eagerly; video deferred for on-demand playback
      expect(pullRes.downloadedMediaCount, 1);

      // Syncable prefs updated, device-local prefs preserved
      expect(prefsB.getInt('rpg_gold'), 999);
      expect(prefsB.getDouble('desktop_window_width'), 1366.0);
      // Safety backup was written before overwrite
      expect(
        File(p.join(devBDir.path, 'daeri_before_sync.db')).existsSync(),
        isTrue,
      );

      // Inspect pulled DB on Windows
      final dbB = await openDatabase(dbBFile.path);
      final rows = await dbB.query('entries');
      await dbB.close();
      expect(rows.length, 1);
      expect(rows.first['body'], 'synced from phone');

      final remappedPhoto =
          (jsonDecode(rows.first['image_path'] as String) as List).first
              as String;
      final remappedVideo =
          (jsonDecode(rows.first['video_paths'] as String) as List).first
              as String;

      expect(File(remappedPhoto).existsSync(), isTrue);
      expect(File(remappedVideo).existsSync(), isFalse);

      // On-demand video download works when user taps play
      final fetched = await engineB.ensureMediaFileDownloaded(remappedVideo);
      expect(fetched, isTrue);
      expect(File(remappedVideo).existsSync(), isTrue);
    });

    test(
      'detects offline conflict and resolves with keep-local or use-cloud',
      () async {
        final tmp = await Directory.systemTemp.createTemp(
          'daeri_sync_conflict_',
        );
        addTearDown(() async {
          if (tmp.existsSync()) await tmp.delete(recursive: true);
        });

        final fakeDrive = _FakeDrive();
        final auth = _FakeAuth(
          account: const SyncAccountInfo(email: 'dini@gmail.com'),
        );

        final dbFile = File(p.join(tmp.path, 'daeri.db'));
        final db = await _createMinimalDaeriDb(dbFile.path);
        await db.insert('entries', {
          'id': 'e_local',
          'body': 'local offline edit',
          'created_at': 2000,
          'updated_at': 2000,
        });

        // Seed remote at revision 3 while local is still at revision 1 + dirty
        await fakeDrive.uploadManifest(
          const SyncManifest(
            schemaVersion: 20,
            revision: 3,
            updatedAtMs: 1765736400000,
            deviceId: 'and-remote',
            deviceName: 'android phone',
            dbFileId: 'missing',
            dbSha256: 'abc',
            prefsFileId: 'missing',
            prefsSha256: 'def',
            originalPathToMediaKey: {},
            media: {},
          ),
        );

        SharedPreferences.setMockInitialValues({
          'sync_local_last_revision': 1,
          'sync_local_dirty': true,
          'sync_local_dirty_at_ms': 1765736500000,
        });
        final prefs = await SharedPreferences.getInstance();

        final engine = SyncEngine(
          auth: auth,
          drive: fakeDrive,
          isUnmeteredNetwork: () async => true,
          mediaBaseDirOverride: tmp,
          dbFileOverride: dbFile,
          dbOverride: db,
          prefsOverride: prefs,
        );

        final conflictRes = await engine.syncNow(
          mediaQuality: SyncMediaQuality.balanced,
          wifiOnly: true,
          videoOnDemand: true,
        );
        expect(conflictRes.outcome, SyncOutcome.conflict);
        expect(conflictRes.conflict, isNotNull);
        expect(conflictRes.conflict!.remoteManifest.revision, 3);

        // Resolve by keeping local -> advances to revision 4
        final resolved = await engine.resolveConflictKeepLocal(
          conflict: conflictRes.conflict!,
          mediaQuality: SyncMediaQuality.balanced,
          wifiOnly: true,
        );
        expect(resolved.outcome, SyncOutcome.pushed);
        expect(await engine.getLastRevision(), 4);
        expect(await engine.isLocalDirty(), isFalse);
        await db.close();
      },
    );

    test('ignores false dirty flag when DB/prefs did not change and pulls new remote daets', () async {
      final tmp = await Directory.systemTemp.createTemp('daeri_sync_nodirty_');
      Database? dbA;
      Database? dbBVerify;
      addTearDown(() async {
        await dbA?.close();
        await dbBVerify?.close();
        if (tmp.existsSync()) await tmp.delete(recursive: true);
      });

      final dirA = Directory(p.join(tmp.path, 'android'))..createSync();
      final dirB = Directory(p.join(tmp.path, 'windows'))..createSync();
      final dbFileA = File(p.join(dirA.path, 'daeri.db'));
      final dbFileB = File(p.join(dirB.path, 'daeri.db'));
      dbA = await _createMinimalDaeriDb(dbFileA.path);

      final fakeDrive = _FakeDrive();
      final auth = _FakeAuth(
        account: const SyncAccountInfo(email: 'neefynea@gmail.com'),
      );

      // Device A pushes rev 1
      SharedPreferences.setMockInitialValues({'display_name': 'daeri'});
      final prefsA = await SharedPreferences.getInstance();
      final engineA = SyncEngine(
        auth: auth,
        drive: fakeDrive,
        isUnmeteredNetwork: () async => true,
        mediaBaseDirOverride: dirA,
        dbFileOverride: dbFileA,
        dbOverride: dbA,
        prefsOverride: prefsA,
      );
      await dbA.insert('entries', {
        'id': 'e_1',
        'body': 'initial daets',
        'created_at': 1000,
        'updated_at': 1000,
      });
      await engineA.markLocalDirty();
      final push1 = await engineA.syncNow(
        mediaQuality: SyncMediaQuality.balanced,
        wifiOnly: true,
        videoOnDemand: true,
      );
      expect(push1.outcome, SyncOutcome.pushed);

      // Prepare rev 2 bytes on Device A before switching SharedPreferences mock to Device B
      await dbA.insert('entries', {
        'id': 'e_2',
        'body': 'new daets from android',
        'created_at': 2000,
        'updated_at': 2000,
      });
      final rev2DbBytes = await dbFileA.readAsBytes();
      final rev2PrefsBytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'prefs': {
              'display_name': {'t': 'string', 'v': 'daeri'},
            },
          }),
        ),
      );

      // Device B pulls rev 1 (records lastDbSha256 & lastPrefsSha256)
      SharedPreferences.setMockInitialValues({});
      final prefsB = await SharedPreferences.getInstance();
      final engineB = SyncEngine(
        auth: auth,
        drive: fakeDrive,
        isUnmeteredNetwork: () async => true,
        mediaBaseDirOverride: dirB,
        dbFileOverride: dbFileB,
        prefsOverride: prefsB,
      );
      final pull1 = await engineB.syncNow(
        mediaQuality: SyncMediaQuality.balanced,
        wifiOnly: true,
        videoOnDemand: true,
      );
      expect(pull1.outcome, SyncOutcome.pulled);

      // Simulate a read-only refresh on Windows falsely marking local dirty
      await engineB.markLocalDirty();

      // Meanwhile Android uploads rev 2 to Drive
      final rev2DbId = await fakeDrive.uploadBytes(
        name: 'db_rev_2.db.gz',
        bytes: Uint8List.fromList(gzip.encode(rev2DbBytes)),
        mimeType: 'application/gzip',
      );
      final rev2PrefsId = await fakeDrive.uploadBytes(
        name: 'prefs_rev_2.json',
        bytes: rev2PrefsBytes,
        mimeType: 'application/json',
      );
      await fakeDrive.uploadManifest(
        SyncManifest(
          schemaVersion: 20,
          revision: 2,
          updatedAtMs: 2000,
          deviceId: 'and-1',
          deviceName: 'android phone',
          dbFileId: rev2DbId,
          dbSha256: 'rev2_db',
          prefsFileId: rev2PrefsId,
          prefsSha256: 'rev2_prefs',
          originalPathToMediaKey: const {},
          media: const {},
        ),
      );

      // Device B refreshes — must pull rev 2 cleanly instead of false conflict!
      var reloaded = false;
      final pull2 = await engineB.syncNow(
        mediaQuality: SyncMediaQuality.balanced,
        wifiOnly: true,
        videoOnDemand: true,
        onLocalDataReplaced: () async => reloaded = true,
      );
      expect(pull2.outcome, SyncOutcome.pulled);
      expect(reloaded, isTrue);

      dbBVerify = await openDatabase(dbFileB.path);
      final rows = await dbBVerify.query('entries', orderBy: 'created_at ASC');
      expect(rows.map((r) => r['body']), [
        'initial daets',
        'new daets from android',
      ]);
    });
  });

  group('Phase 4 — SyncSettingsSheet UI', () {
    testWidgets('renders sync status, preferences, and toggles cleanly', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final settings = SettingsProvider();
      final auth = _FakeAuth();
      final drive = _FakeDrive();
      final sync = SyncProvider(
        auth: auth,
        drive: drive,
        settings: settings,
        enableConnectivityListener: false,
      );
      await sync.init();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: sync),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: SyncSettingsSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('google drive sync'), findsOneWidget);
      expect(find.text('connect google drive'), findsOneWidget);
      expect(find.text('media via wi-fi only'), findsOneWidget);
      expect(find.text('download videos on demand'), findsOneWidget);
      expect(find.text('balanced'), findsOneWidget);
      expect(find.text('original'), findsOneWidget);

      // Switch video quality to original
      await tester.ensureVisible(find.text('original'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('original'));
      await tester.pumpAndSettle();
      expect(settings.syncMediaQuality, SyncMediaQuality.original);
    });
  });

  group('Phase 4 — GoogleAuthService OAuth config & desktop URI', () {
    test(
      'builds desktop PKCE auth URI with standard loopback redirect_uri',
      () {
        final uri = GoogleAuthService.buildDesktopAuthUri(
          clientId: '123456-abc.apps.googleusercontent.com',
          redirectUri: 'http://127.0.0.1:43210',
          codeChallenge: 'test_challenge_s256',
          state: 'test_state',
        );
        expect(uri.host, 'accounts.google.com');
        expect(uri.path, '/o/oauth2/v2/auth');
        expect(
          uri.queryParameters['client_id'],
          '123456-abc.apps.googleusercontent.com',
        );
        expect(uri.queryParameters['redirect_uri'], 'http://127.0.0.1:43210');
        expect(uri.queryParameters['response_type'], 'code');
        expect(uri.queryParameters['code_challenge'], 'test_challenge_s256');
        expect(uri.queryParameters['code_challenge_method'], 'S256');
        expect(uri.queryParameters['access_type'], 'offline');
        expect(uri.queryParameters['prompt'], 'consent');
        expect(
          uri.queryParameters['scope'],
          contains(GoogleAuthService.driveAppDataScope),
        );
      },
    );

    test(
      'sanitizes whitespace and quotes when saving OAuth credentials',
      () async {
        SharedPreferences.setMockInitialValues({});
        await GoogleAuthService.saveOAuthConfig(
          clientId: ' "123456-desk\n .apps.googleusercontent.com" \n',
          clientSecret: " 'GOCSPX-\u200Bsecret ' ",
        );

        final cfg = await GoogleAuthService.loadOAuthConfig();
        expect(cfg.clientId, '123456-desk.apps.googleusercontent.com');
        expect(cfg.clientSecret, 'GOCSPX-secret');
        expect(await GoogleAuthService.hasOAuthConfig(), isTrue);

        final parsed = GoogleAuthService.tryParseDesktopOAuthJson(
          '{"installed":{"client_id":"999-abc.apps.googleusercontent.com","client_secret":"GOCSPX-xyz"}}',
        );
        expect(parsed, isNotNull);
        expect(parsed!.clientId, '999-abc.apps.googleusercontent.com');
        expect(parsed.clientSecret, 'GOCSPX-xyz');
      },
    );
  });
}
