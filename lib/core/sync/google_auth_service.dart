import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/platform_helper.dart';
import 'sync_models.dart';

/// Abstraction for Google Drive OAuth authentication across Android & Windows.
abstract class SyncAuthProvider {
  SyncAccountInfo? get currentAccount;
  bool get isSignedIn => currentAccount != null;

  /// Restores any persisted session silently on app startup.
  Future<SyncAccountInfo?> restoreSession();

  /// Interactive sign-in via system browser OAuth 2.0 PKCE.
  Future<SyncAccountInfo> signIn();

  /// Returns a valid OAuth 2.0 Bearer access token, refreshing when expired.
  Future<String?> getValidAccessToken();

  /// Signs out and clears locally stored credentials.
  Future<void> signOut();
}

/// Cross-platform Google OAuth 2.0 client scoped exclusively to
/// `https://www.googleapis.com/auth/drive.appdata`.
///
/// Uses a unified OAuth 2.0 Authorization Code + PKCE flow via the system
/// browser and a temporary loopback listener (`http://127.0.0.1:<port>`) on
/// both **Android** and **Windows**, sharing the same Desktop App OAuth Client
/// ID & Secret without requiring Firebase or Android SHA-1 / Credential Manager.
///
/// Credentials are persisted exclusively under `sync_oauth_*` device-local keys.
class GoogleAuthService implements SyncAuthProvider {
  GoogleAuthService({Dio? dio}) : _dio = dio ?? Dio();

  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const List<String> _oauthScopes = [
    driveAppDataScope,
    'openid',
    'email',
    'profile',
  ];

  // Optional compile-time defaults via `--dart-define=...`
  static const String _envClientId = String.fromEnvironment(
    'DAERI_GOOGLE_DESKTOP_CLIENT_ID',
  );
  static const String _envClientSecret = String.fromEnvironment(
    'DAERI_GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  // Device-local keys (excluded from cloud sync & backups via `sync_oauth_*`)
  static const _kClientId = 'sync_oauth_desktop_client_id';
  static const _kClientSecret = 'sync_oauth_desktop_client_secret';
  static const _kAccessToken = 'sync_oauth_access_token';
  static const _kRefreshToken = 'sync_oauth_refresh_token';
  static const _kExpiresAtMs = 'sync_oauth_expires_at_ms';
  static const _kAccountEmail = 'sync_oauth_account_email';
  static const _kAccountName = 'sync_oauth_account_name';

  final Dio _dio;
  SyncAccountInfo? _account;
  String? _accessToken;
  String? _refreshToken;
  int _expiresAtMs = 0;

  @override
  SyncAccountInfo? get currentAccount => _account;

  @override
  bool get isSignedIn => _account != null;

  static String _sanitizeCredential(String raw) {
    // Strip all whitespace, newlines, and zero-width characters (often injected
    // when copying credentials via chat apps or notes on mobile), plus quotes.
    var cleaned = raw.replaceAll(RegExp(r'[\s\u200B-\u200D\uFEFF]+'), '');
    if (cleaned.length >= 2 &&
        ((cleaned.startsWith('"') && cleaned.endsWith('"')) ||
            (cleaned.startsWith("'") && cleaned.endsWith("'")))) {
      cleaned = cleaned.substring(1, cleaned.length - 1);
    }
    return cleaned;
  }

  /// Attempts to extract `(clientId, clientSecret)` from a Google Cloud
  /// `client_secret_*.json` payload (Desktop `"installed"` block).
  /// Returns `null` if [raw] is not valid Desktop OAuth JSON.
  static ({String clientId, String clientSecret})? tryParseDesktopOAuthJson(
    String raw,
  ) {
    try {
      final decoded = jsonDecode(raw.trim());
      if (decoded is! Map<String, dynamic>) return null;
      final block = decoded['installed'] is Map<String, dynamic>
          ? decoded['installed'] as Map<String, dynamic>
          : decoded;
      final id = _sanitizeCredential((block['client_id'] as String?) ?? '');
      final secret =
          _sanitizeCredential((block['client_secret'] as String?) ?? '');
      if (id.isEmpty || secret.isEmpty) return null;
      return (clientId: id, clientSecret: secret);
    } catch (_) {
      return null;
    }
  }

  /// Loads Google OAuth Desktop App client credentials (prefers saved values,
  /// falls back to `--dart-define` compile-time constants).
  static Future<({String clientId, String clientSecret})>
      loadOAuthConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = _sanitizeCredential(prefs.getString(_kClientId) ?? '');
    final savedSecret =
        _sanitizeCredential(prefs.getString(_kClientSecret) ?? '');
    return (
      clientId: savedId.isNotEmpty ? savedId : _envClientId,
      clientSecret:
          savedSecret.isNotEmpty ? savedSecret : _envClientSecret,
    );
  }

  /// Persists Google OAuth Client ID & Secret locally on this device.
  static Future<void> saveOAuthConfig({
    required String clientId,
    required String clientSecret,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kClientId, _sanitizeCredential(clientId));
    await prefs.setString(_kClientSecret, _sanitizeCredential(clientSecret));
  }

  static Future<bool> hasOAuthConfig() async {
    final cfg = await loadOAuthConfig();
    return cfg.clientId.isNotEmpty && cfg.clientSecret.isNotEmpty;
  }

  // Backward-compatible aliases used by existing tests/callers.
  static Future<({String clientId, String clientSecret})>
      loadDesktopOAuthConfig() => loadOAuthConfig();

  static Future<void> saveDesktopOAuthConfig({
    required String clientId,
    required String clientSecret,
  }) =>
      saveOAuthConfig(clientId: clientId, clientSecret: clientSecret);

  static Future<bool> hasDesktopOAuthConfig() => hasOAuthConfig();

  /// Builds the Google OAuth 2.0 authorization URL for loopback PKCE.
  static Uri buildDesktopAuthUri({
    required String clientId,
    required String redirectUri,
    required String codeChallenge,
    required String state,
  }) {
    return Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': _oauthScopes.join(' '),
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      'state': state,
      'access_type': 'offline',
      'prompt': 'consent',
    });
  }

  @override
  Future<SyncAccountInfo?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final refresh = prefs.getString(_kRefreshToken);
    final email = prefs.getString(_kAccountEmail);
    if (refresh == null || refresh.isEmpty || email == null || email.isEmpty) {
      return null;
    }
    _refreshToken = refresh;
    _accessToken = prefs.getString(_kAccessToken);
    _expiresAtMs = prefs.getInt(_kExpiresAtMs) ?? 0;
    _account = SyncAccountInfo(
      email: email,
      displayName: prefs.getString(_kAccountName),
    );
    return _account;
  }

  @override
  Future<SyncAccountInfo> signIn() => _signInBrowserPkce();

  @override
  Future<String?> getValidAccessToken() => _getRefreshedAccessToken();

  @override
  Future<void> signOut() async {
    _account = null;
    _accessToken = null;
    _refreshToken = null;
    _expiresAtMs = 0;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessToken);
    await prefs.remove(_kRefreshToken);
    await prefs.remove(_kExpiresAtMs);
    await prefs.remove(_kAccountEmail);
    await prefs.remove(_kAccountName);
  }

  // ── Unified OAuth 2.0 Authorization Code + PKCE Loopback (Android & Desktop)

  Future<SyncAccountInfo> _signInBrowserPkce() async {
    final cfg = await loadOAuthConfig();
    if (cfg.clientId.isEmpty) {
      throw StateError(
        'google oauth client id not configured — set it in cloud sync settings',
      );
    }
    if (!cfg.clientId.endsWith('.apps.googleusercontent.com')) {
      throw StateError(
        'invalid google oauth client id — must end with .apps.googleusercontent.com',
      );
    }
    if (cfg.clientSecret.isEmpty) {
      throw StateError(
        'google oauth client secret not configured — paste both client id & secret',
      );
    }

    final verifier = _randomBase64Url(48);
    final challenge = base64UrlEncode(
      sha256.convert(utf8.encode(verifier)).bytes,
    ).replaceAll('=', '');
    final state = _randomBase64Url(24);

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    // Google OAuth Desktop App loopback format: http://127.0.0.1:<port>
    final redirectUri = 'http://127.0.0.1:${server.port}';

    final authUri = buildDesktopAuthUri(
      clientId: cfg.clientId,
      redirectUri: redirectUri,
      codeChallenge: challenge,
      state: state,
    );

    final codeCompleter = Completer<String>();
    final sub = server.listen((HttpRequest req) async {
      if (req.uri.path != '/' && req.uri.path != '/callback') {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        return;
      }
      final q = req.uri.queryParameters;
      final error = q['error'];
      final returnedState = q['state'];
      final code = q['code'];

      req.response.headers.contentType = ContentType.html;
      if (error != null || returnedState != state || code == null) {
        req.response.write(
          '<!doctype html><html><head>'
          '<meta name="viewport" content="width=device-width,initial-scale=1">'
          '</head><body style="font-family:sans-serif;text-align:center;padding:48px 24px;background:#fdf7f9;color:#3d2b3d">'
          '<h2>daeri sign-in cancelled</h2>'
          '<p>you can close this tab and return to daeri.</p>'
          '</body></html>',
        );
        await req.response.close();
        if (!codeCompleter.isCompleted) {
          codeCompleter.completeError(
            StateError(error ?? 'oauth authorization failed'),
          );
        }
      } else {
        req.response.write(
          '<!doctype html><html><head>'
          '<meta name="viewport" content="width=device-width,initial-scale=1">'
          '</head><body style="font-family:sans-serif;text-align:center;padding:48px 24px;background:#fdf7f9;color:#3d2b3d">'
          '<h2>daeri connected</h2>'
          '<p>you can close this tab and switch back to daeri.</p>'
          '</body></html>',
        );
        await req.response.close();
        if (!codeCompleter.isCompleted) {
          codeCompleter.complete(code);
        }
      }
    });

    try {
      final launched = await launchUrl(
        authUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw StateError('could not open browser for google sign-in');
      }
      final code = await codeCompleter.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () => throw TimeoutException('google sign-in timed out'),
      );

      // On Android 12+ / Samsung One UI, the app is still in the background
      // when Chrome hits the 127.0.0.1 callback, and Android's background
      // network policy blocks DNS lookups (`failed host lookup`) until the user
      // returns to Daeri. Wait for foreground resume before calling Google APIs.
      if (PlatformHelper.isMobile) {
        await _waitForForegroundResume();
      }

      final Response<Map<String, dynamic>> tokenResp;
      try {
        tokenResp = await _retryOnConnectionError(
          () => _dio.post<Map<String, dynamic>>(
            'https://oauth2.googleapis.com/token',
            data: {
              'client_id': cfg.clientId,
              'client_secret': cfg.clientSecret,
              'code': code,
              'code_verifier': verifier,
              'grant_type': 'authorization_code',
              'redirect_uri': redirectUri,
            },
            options: Options(contentType: Headers.formUrlEncodedContentType),
          ),
        );
      } on DioException catch (e) {
        final body = e.response?.data;
        if (body is Map) {
          final err = body['error']?.toString() ?? 'token_error';
          final desc = body['error_description']?.toString() ?? '';
          if (err == 'invalid_client') {
            throw StateError(
              'invalid_client — client secret does not match this desktop client id',
            );
          }
          throw StateError(
            desc.isNotEmpty ? '$err: $desc' : err,
          );
        }
        rethrow;
      }
      final data = tokenResp.data ?? const <String, dynamic>{};
      final access = data['access_token'] as String?;
      final refresh = data['refresh_token'] as String?;
      final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
      if (access == null || access.isEmpty) {
        throw StateError('missing access token from google');
      }

      // Fetch profile email/display name
      final userResp = await _retryOnConnectionError(
        () => _dio.get<Map<String, dynamic>>(
          'https://www.googleapis.com/oauth2/v2/userinfo',
          options: Options(headers: {'Authorization': 'Bearer $access'}),
        ),
      );
      final user = userResp.data ?? const <String, dynamic>{};
      final email = (user['email'] as String?) ?? 'google account';
      final name = user['name'] as String?;

      _accessToken = access;
      if (refresh != null && refresh.isNotEmpty) {
        _refreshToken = refresh;
      }
      _expiresAtMs =
          DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);
      _account = SyncAccountInfo(email: email, displayName: name);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccessToken, _accessToken!);
      if (_refreshToken != null) {
        await prefs.setString(_kRefreshToken, _refreshToken!);
      }
      await prefs.setInt(_kExpiresAtMs, _expiresAtMs);
      await prefs.setString(_kAccountEmail, email);
      if (name != null) {
        await prefs.setString(_kAccountName, name);
      }

      return _account!;
    } finally {
      await sub.cancel();
      await server.close(force: true);
    }
  }

  Future<String?> _getRefreshedAccessToken() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_accessToken != null &&
        _accessToken!.isNotEmpty &&
        now < _expiresAtMs - 60000) {
      return _accessToken;
    }
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) return null;

    final cfg = await loadOAuthConfig();
    if (cfg.clientId.isEmpty) return null;

    try {
      final resp = await _dio.post<Map<String, dynamic>>(
        'https://oauth2.googleapis.com/token',
        data: {
          'client_id': cfg.clientId,
          if (cfg.clientSecret.isNotEmpty) 'client_secret': cfg.clientSecret,
          'refresh_token': refresh,
          'grant_type': 'refresh_token',
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final data = resp.data ?? const <String, dynamic>{};
      final access = data['access_token'] as String?;
      final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
      if (access == null || access.isEmpty) return null;

      _accessToken = access;
      _expiresAtMs =
          DateTime.now().millisecondsSinceEpoch + (expiresIn * 1000);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kAccessToken, access);
      await prefs.setInt(_kExpiresAtMs, _expiresAtMs);
      return access;
    } on DioException catch (e) {
      final errBody = e.response?.data?.toString() ?? '';
      if (errBody.contains('invalid_grant')) {
        // Refresh token expired or revoked (e.g. 7-day Testing mode expiry).
        await signOut();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _waitForForegroundResume() async {
    WidgetsBinding binding;
    try {
      binding = WidgetsBinding.instance;
    } catch (_) {
      return;
    }
    if (binding.lifecycleState == AppLifecycleState.resumed) {
      return;
    }
    final resumed = Completer<void>();
    final observer = _ResumeObserver(() {
      if (!resumed.isCompleted) resumed.complete();
    });
    binding.addObserver(observer);
    try {
      await resumed.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () {},
      );
      // Give Android's NetworkPolicyManager a brief moment after resume to lift
      // background DNS/socket restrictions.
      await Future<void>.delayed(const Duration(milliseconds: 350));
    } finally {
      binding.removeObserver(observer);
    }
  }

  static Future<T> _retryOnConnectionError<T>(
    Future<T> Function() action, {
    int maxAttempts = 4,
  }) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await action();
      } on DioException catch (e) {
        final isTransient = e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.unknown;
        if (!isTransient || attempt == maxAttempts) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 600 * attempt));
      }
    }
    // Unreachable, satisfies return type.
    return action();
  }

  static String _randomBase64Url(int byteLength) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}

class _ResumeObserver with WidgetsBindingObserver {
  _ResumeObserver(this.onResumed);

  final VoidCallback onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      onResumed();
    }
  }
}
