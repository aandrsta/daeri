import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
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

  /// Interactive sign-in (Google Sign-In sheet on Android; browser PKCE on Windows).
  Future<SyncAccountInfo> signIn();

  /// Returns a valid OAuth 2.0 Bearer access token, refreshing when expired.
  Future<String?> getValidAccessToken();

  /// Signs out and clears locally stored credentials.
  Future<void> signOut();
}

/// Cross-platform Google OAuth 2.0 client scoped exclusively to
/// `https://www.googleapis.com/auth/drive.appdata`.
///
/// - **Android:** Uses `google_sign_in` v7 native sign-in & scope authorization.
/// - **Windows / Desktop:** Uses OAuth 2.0 Authorization Code + PKCE via system
///   browser and a temporary loopback listener (`http://127.0.0.1:<port>`).
///   Credentials are persisted exclusively under `sync_oauth_*` device-local keys.
class GoogleAuthService implements SyncAuthProvider {
  GoogleAuthService({Dio? dio}) : _dio = dio ?? Dio();

  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const List<String> _desktopScopes = [
    driveAppDataScope,
    'openid',
    'email',
    'profile',
  ];

  // Optional compile-time defaults via `--dart-define=...`
  static const String _envDesktopClientId = String.fromEnvironment(
    'DAERI_GOOGLE_DESKTOP_CLIENT_ID',
  );
  static const String _envDesktopClientSecret = String.fromEnvironment(
    'DAERI_GOOGLE_DESKTOP_CLIENT_SECRET',
  );
  static const String _envAndroidWebClientId = String.fromEnvironment(
    'DAERI_GOOGLE_WEB_CLIENT_ID',
  );

  // Device-local keys (excluded from cloud sync & backups via `sync_oauth_*`)
  static const _kClientId = 'sync_oauth_desktop_client_id';
  static const _kClientSecret = 'sync_oauth_desktop_client_secret';
  static const _kAndroidWebClientId = 'sync_oauth_android_web_client_id';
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
  String? _initializedWebClientId;
  GoogleSignInAccount? _mobileAccount;

  @override
  SyncAccountInfo? get currentAccount => _account;

  @override
  bool get isSignedIn => _account != null;

  static String _sanitizeCredential(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length >= 2 &&
        ((trimmed.startsWith('"') && trimmed.endsWith('"')) ||
            (trimmed.startsWith("'") && trimmed.endsWith("'")))) {
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
    return trimmed;
  }

  /// Loads Desktop OAuth client credentials (prefers saved values, falls back
  /// to `--dart-define` compile-time constants).
  static Future<({String clientId, String clientSecret})>
      loadDesktopOAuthConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = _sanitizeCredential(prefs.getString(_kClientId) ?? '');
    final savedSecret =
        _sanitizeCredential(prefs.getString(_kClientSecret) ?? '');
    return (
      clientId: savedId.isNotEmpty ? savedId : _envDesktopClientId,
      clientSecret:
          savedSecret.isNotEmpty ? savedSecret : _envDesktopClientSecret,
    );
  }

  /// Persists Desktop OAuth Client ID & Secret locally on this Windows device.
  static Future<void> saveDesktopOAuthConfig({
    required String clientId,
    required String clientSecret,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kClientId, _sanitizeCredential(clientId));
    await prefs.setString(_kClientSecret, _sanitizeCredential(clientSecret));
  }

  static Future<bool> hasDesktopOAuthConfig() async {
    final cfg = await loadDesktopOAuthConfig();
    return cfg.clientId.isNotEmpty;
  }

  /// Loads the Web Application Client ID used as `serverClientId` by
  /// `google_sign_in` v7 on Android (required when not using Firebase).
  static Future<String> loadAndroidWebClientId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved =
        _sanitizeCredential(prefs.getString(_kAndroidWebClientId) ?? '');
    return saved.isNotEmpty ? saved : _envAndroidWebClientId;
  }

  static Future<void> saveAndroidWebClientId(String webClientId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAndroidWebClientId,
      _sanitizeCredential(webClientId),
    );
  }

  static Future<bool> hasAndroidOAuthConfig() async {
    return (await loadAndroidWebClientId()).isNotEmpty;
  }

  @override
  Future<SyncAccountInfo?> restoreSession() async {
    if (PlatformHelper.isMobile) {
      return _restoreMobileSession();
    }
    return _restoreDesktopSession();
  }

  @override
  Future<SyncAccountInfo> signIn() async {
    if (PlatformHelper.isMobile) {
      return _signInMobile();
    }
    return _signInDesktopPkce();
  }

  @override
  Future<String?> getValidAccessToken() async {
    if (PlatformHelper.isMobile) {
      return _getMobileAccessToken();
    }
    return _getDesktopAccessToken();
  }

  @override
  Future<void> signOut() async {
    if (PlatformHelper.isMobile) {
      try {
        if (_initializedWebClientId != null) {
          await GoogleSignIn.instance.signOut();
        }
      } catch (_) {}
      _mobileAccount = null;
    }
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

  // ── Mobile (Android / iOS) via google_sign_in v7 ──────────────────────────

  Future<void> _ensureMobileInitialized() async {
    final webClientId = await loadAndroidWebClientId();
    if (webClientId.isEmpty) {
      throw StateError(
        'android web client id not configured — set it in cloud sync settings',
      );
    }
    if (_initializedWebClientId == webClientId) return;
    await GoogleSignIn.instance.initialize(serverClientId: webClientId);
    _initializedWebClientId = webClientId;
  }

  Future<SyncAccountInfo?> _restoreMobileSession() async {
    try {
      // Do not initialize GoogleSignIn with a null serverClientId before the
      // user configures their Web Client ID in settings.
      final webClientId = await loadAndroidWebClientId();
      if (webClientId.isEmpty) return null;
      await _ensureMobileInitialized();
      final future = GoogleSignIn.instance.attemptLightweightAuthentication();
      final acc = future != null ? await future : null;
      if (acc == null) return null;
      _mobileAccount = acc;
      _account = SyncAccountInfo(
        email: acc.email,
        displayName: acc.displayName,
      );
      return _account;
    } catch (_) {
      return null;
    }
  }

  Future<SyncAccountInfo> _signInMobile() async {
    await _ensureMobileInitialized();
    final GoogleSignInAccount acc;
    try {
      acc = await GoogleSignIn.instance.authenticate(
        scopeHint: const [driveAppDataScope],
      );
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('28444')) {
        throw StateError(
          'android oauth error 28444 — use your web client id here and verify your android client package name & sha-1 in google cloud console',
        );
      }
      rethrow;
    }
    final authz = await acc.authorizationClient.authorizationForScopes(
          const [driveAppDataScope],
        ) ??
        await acc.authorizationClient.authorizeScopes(
          const [driveAppDataScope],
        );
    _mobileAccount = acc;
    _accessToken = authz.accessToken;
    _account = SyncAccountInfo(
      email: acc.email,
      displayName: acc.displayName,
    );
    return _account!;
  }

  Future<String?> _getMobileAccessToken() async {
    final acc = _mobileAccount;
    if (acc == null) return null;
    try {
      final authz = await acc.authorizationClient.authorizationForScopes(
        const [driveAppDataScope],
      );
      if (authz != null) {
        _accessToken = authz.accessToken;
        return authz.accessToken;
      }
      final fresh = await acc.authorizationClient.authorizeScopes(
        const [driveAppDataScope],
      );
      _accessToken = fresh.accessToken;
      return fresh.accessToken;
    } catch (_) {
      return _accessToken;
    }
  }

  // ── Desktop (Windows) via OAuth 2.0 Authorization Code + PKCE Loopback ───

  Future<SyncAccountInfo?> _restoreDesktopSession() async {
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

  /// Builds the Google OAuth 2.0 authorization URL for Desktop loopback PKCE.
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
      'scope': _desktopScopes.join(' '),
      'code_challenge': codeChallenge,
      'code_challenge_method': 'S256',
      'state': state,
      'access_type': 'offline',
      'prompt': 'consent',
    });
  }

  Future<SyncAccountInfo> _signInDesktopPkce() async {
    final cfg = await loadDesktopOAuthConfig();
    if (cfg.clientId.isEmpty) {
      throw StateError(
        'desktop oauth client id not configured — set it in cloud sync settings',
      );
    }
    if (!cfg.clientId.endsWith('.apps.googleusercontent.com')) {
      throw StateError(
        'invalid desktop oauth client id — must end with .apps.googleusercontent.com',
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
          '<!doctype html><html><body style="font-family:sans-serif;text-align:center;padding:48px;background:#fdf7f9;color:#3d2b3d">'
          '<h2>daeri sign-in cancelled</h2><p>you can close this browser tab.</p>'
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
          '<!doctype html><html><body style="font-family:sans-serif;text-align:center;padding:48px;background:#fdf7f9;color:#3d2b3d">'
          '<h2>daeri connected</h2><p>you can close this tab and return to daeri.</p>'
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

      final tokenResp = await _dio.post<Map<String, dynamic>>(
        'https://oauth2.googleapis.com/token',
        data: {
          'client_id': cfg.clientId,
          if (cfg.clientSecret.isNotEmpty) 'client_secret': cfg.clientSecret,
          'code': code,
          'code_verifier': verifier,
          'grant_type': 'authorization_code',
          'redirect_uri': redirectUri,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final data = tokenResp.data ?? const <String, dynamic>{};
      final access = data['access_token'] as String?;
      final refresh = data['refresh_token'] as String?;
      final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
      if (access == null || access.isEmpty) {
        throw StateError('missing access token from google');
      }

      // Fetch profile email/display name
      final userResp = await _dio.get<Map<String, dynamic>>(
        'https://www.googleapis.com/oauth2/v2/userinfo',
        options: Options(headers: {'Authorization': 'Bearer $access'}),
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

  Future<String?> _getDesktopAccessToken() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_accessToken != null &&
        _accessToken!.isNotEmpty &&
        now < _expiresAtMs - 60000) {
      return _accessToken;
    }
    final refresh = _refreshToken;
    if (refresh == null || refresh.isEmpty) return null;

    final cfg = await loadDesktopOAuthConfig();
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
    } catch (_) {
      return null;
    }
  }

  static String _randomBase64Url(int byteLength) {
    final rng = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}
