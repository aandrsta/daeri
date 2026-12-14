import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'google_auth_service.dart';
import 'sync_models.dart';

class CloudDriveFile {
  const CloudDriveFile({
    required this.id,
    required this.name,
    required this.size,
    this.modifiedTimeMs = 0,
    this.appProperties = const {},
  });

  final String id;
  final String name;
  final int size;
  final int modifiedTimeMs;
  final Map<String, String> appProperties;
}

/// Abstract Google Drive `appDataFolder` storage interface (mockable in tests).
abstract class CloudDriveClient {
  Future<({String fileId, SyncManifest manifest})?> fetchManifest();

  Future<String> uploadManifest(
    SyncManifest manifest, {
    String? existingFileId,
  });

  Future<String> uploadBytes({
    required String name,
    required Uint8List bytes,
    required String mimeType,
    Map<String, String>? appProperties,
  });

  Future<String> uploadFileResumable({
    required String name,
    required File file,
    required String mimeType,
    Map<String, String>? appProperties,
    void Function(int sent, int total)? onProgress,
  });

  Future<Uint8List> downloadBytes(String fileId);

  Future<void> downloadToFile(
    String fileId,
    File destination, {
    void Function(int received, int total)? onProgress,
  });

  Future<List<CloudDriveFile>> listAppDataFiles();

  Future<void> deleteFile(String fileId);
}

/// Google Drive REST API v3 client restricted exclusively to `appDataFolder`.
class DriveSyncClient implements CloudDriveClient {
  DriveSyncClient({
    required this._auth,
    Dio? dio,
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 20),
               receiveTimeout: const Duration(minutes: 5),
               sendTimeout: const Duration(minutes: 5),
             ),
           );

  static const String manifestFileName = 'sync_manifest.json';
  static const String _apiBase = 'https://www.googleapis.com/drive/v3/files';
  static const String _uploadBase =
      'https://www.googleapis.com/upload/drive/v3/files';

  final SyncAuthProvider _auth;
  final Dio _dio;

  Future<Map<String, String>> _authHeaders() async {
    final token = await _auth.getValidAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('not signed in to google drive');
    }
    return {'Authorization': 'Bearer $token'};
  }

  @override
  Future<List<CloudDriveFile>> listAppDataFiles() async {
    final headers = await _authHeaders();
    final out = <CloudDriveFile>[];
    String? pageToken;

    do {
      final resp = await _dio.get<Map<String, dynamic>>(
        _apiBase,
        queryParameters: {
          'spaces': 'appDataFolder',
          'fields':
              'nextPageToken,files(id,name,size,modifiedTime,appProperties)',
          'pageSize': 200,
          'pageToken': ?pageToken,
        },
        options: Options(headers: headers),
      );
      final data = resp.data ?? const <String, dynamic>{};
      final files = data['files'] as List? ?? const [];
      for (final raw in files) {
        if (raw is! Map) continue;
        final id = (raw['id'] as String?) ?? '';
        final name = (raw['name'] as String?) ?? '';
        if (id.isEmpty) continue;
        final size = int.tryParse('${raw['size'] ?? 0}') ?? 0;
        final modIso = raw['modifiedTime'] as String?;
        final modMs = modIso != null
            ? (DateTime.tryParse(modIso)?.millisecondsSinceEpoch ?? 0)
            : 0;
        final propsRaw = raw['appProperties'] as Map? ?? const {};
        final props = propsRaw.map(
          (k, v) => MapEntry(k.toString(), v.toString()),
        );
        out.add(
          CloudDriveFile(
            id: id,
            name: name,
            size: size,
            modifiedTimeMs: modMs,
            appProperties: props,
          ),
        );
      }
      pageToken = data['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);

    return out;
  }

  @override
  Future<({String fileId, SyncManifest manifest})?> fetchManifest() async {
    final headers = await _authHeaders();
    final resp = await _dio.get<Map<String, dynamic>>(
      _apiBase,
      queryParameters: {
        'spaces': 'appDataFolder',
        'q': "name = '$manifestFileName' and trashed = false",
        'fields': 'files(id,name,modifiedTime)',
        'orderBy': 'modifiedTime desc',
        'pageSize': 1,
      },
      options: Options(headers: headers),
    );
    final files = (resp.data?['files'] as List?) ?? const [];
    if (files.isEmpty) return null;
    final fileId = (files.first as Map)['id'] as String?;
    if (fileId == null || fileId.isEmpty) return null;

    final bytes = await downloadBytes(fileId);
    final decoded =
        jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    return (fileId: fileId, manifest: SyncManifest.fromJson(decoded));
  }

  @override
  Future<String> uploadManifest(
    SyncManifest manifest, {
    String? existingFileId,
  }) async {
    final payload = Uint8List.fromList(utf8.encode(jsonEncode(manifest.toJson())));
    if (existingFileId != null && existingFileId.isNotEmpty) {
      return _multipartUpload(
        url: '$_uploadBase/$existingFileId?uploadType=multipart&fields=id',
        method: 'PATCH',
        metadata: {'name': manifestFileName},
        bytes: payload,
        mimeType: 'application/json',
      );
    }
    return uploadBytes(
      name: manifestFileName,
      bytes: payload,
      mimeType: 'application/json',
      appProperties: const {'daeriType': 'manifest'},
    );
  }

  @override
  Future<String> uploadBytes({
    required String name,
    required Uint8List bytes,
    required String mimeType,
    Map<String, String>? appProperties,
  }) async {
    return _multipartUpload(
      url: '$_uploadBase?uploadType=multipart&fields=id',
      method: 'POST',
      metadata: {
        'name': name,
        'parents': ['appDataFolder'],
        if (appProperties != null && appProperties.isNotEmpty)
          'appProperties': appProperties,
      },
      bytes: bytes,
      mimeType: mimeType,
    );
  }

  Future<String> _multipartUpload({
    required String url,
    required String method,
    required Map<String, dynamic> metadata,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final headers = await _authHeaders();
    const boundary = 'daeri_drive_multipart_boundary_7f3a9c';

    final bodyBuilder = BytesBuilder(copy: false)
      ..add(utf8.encode('--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: application/json; charset=UTF-8\r\n\r\n'))
      ..add(utf8.encode(jsonEncode(metadata)))
      ..add(utf8.encode('\r\n--$boundary\r\n'))
      ..add(utf8.encode('Content-Type: $mimeType\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));

    final payload = bodyBuilder.takeBytes();
    final resp = await _dio.request<Map<String, dynamic>>(
      url,
      data: payload,
      options: Options(
        method: method,
        headers: {
          ...headers,
          'Content-Type': 'multipart/related; boundary=$boundary',
          'Content-Length': payload.length.toString(),
        },
      ),
    );
    final id = resp.data?['id'] as String?;
    if (id == null || id.isEmpty) {
      throw StateError('google drive upload did not return file id');
    }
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
    final headers = await _authHeaders();
    final totalBytes = await file.length();

    // 1. Initiate resumable upload session
    final initResp = await _dio.post<dynamic>(
      '$_uploadBase?uploadType=resumable&fields=id',
      data: jsonEncode({
        'name': name,
        'parents': ['appDataFolder'],
        if (appProperties != null && appProperties.isNotEmpty)
          'appProperties': appProperties,
      }),
      options: Options(
        headers: {
          ...headers,
          'Content-Type': 'application/json; charset=UTF-8',
          'X-Upload-Content-Type': mimeType,
          'X-Upload-Content-Length': totalBytes.toString(),
        },
        validateStatus: (code) => code != null && code >= 200 && code < 400,
      ),
    );
    final sessionUrl = initResp.headers.value('location');
    if (sessionUrl == null || sessionUrl.isEmpty) {
      throw StateError('failed to initiate resumable drive upload');
    }

    // 2. Stream file bytes to the resumable session URI
    final putResp = await _dio.put<Map<String, dynamic>>(
      sessionUrl,
      data: file.openRead(),
      onSendProgress: onProgress,
      options: Options(
        headers: {
          ...headers,
          'Content-Type': mimeType,
          'Content-Length': totalBytes.toString(),
        },
      ),
    );
    final id = putResp.data?['id'] as String?;
    if (id == null || id.isEmpty) {
      throw StateError('resumable drive upload did not return file id');
    }
    return id;
  }

  @override
  Future<Uint8List> downloadBytes(String fileId) async {
    final headers = await _authHeaders();
    final resp = await _dio.get<List<int>>(
      '$_apiBase/$fileId',
      queryParameters: const {'alt': 'media'},
      options: Options(
        headers: headers,
        responseType: ResponseType.bytes,
      ),
    );
    final data = resp.data;
    if (data == null) {
      throw StateError('empty response downloading drive file $fileId');
    }
    return Uint8List.fromList(data);
  }

  @override
  Future<void> downloadToFile(
    String fileId,
    File destination, {
    void Function(int received, int total)? onProgress,
  }) async {
    final headers = await _authHeaders();
    if (!destination.parent.existsSync()) {
      await destination.parent.create(recursive: true);
    }
    final tmpFile = File('${destination.path}.part');
    if (tmpFile.existsSync()) {
      await tmpFile.delete();
    }
    try {
      await _dio.download(
        '$_apiBase/$fileId',
        tmpFile.path,
        queryParameters: const {'alt': 'media'},
        onReceiveProgress: onProgress,
        options: Options(headers: headers),
      );
      if (destination.existsSync()) {
        await destination.delete();
      }
      await tmpFile.rename(destination.path);
    } catch (_) {
      if (tmpFile.existsSync()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteFile(String fileId) async {
    final headers = await _authHeaders();
    await _dio.delete<void>(
      '$_apiBase/$fileId',
      options: Options(headers: headers),
    );
  }
}
