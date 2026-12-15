import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/providers.dart';
import '../utils/video_compressor.dart';
import 'drive_sync_client.dart';
import 'google_auth_service.dart';
import 'sync_engine.dart';
import 'sync_models.dart';

/// App-wide ChangeNotifier coordinating Google Drive Auto-Sync, connectivity
/// triggers, debounced mutation pushes, and conflict resolution state.
class SyncProvider extends ChangeNotifier {
  SyncProvider({
    SyncAuthProvider? auth,
    CloudDriveClient? drive,
    SyncEngine? engine,
    this._settings,
    this._enableConnectivityListener = true,
  }) : _auth = auth ?? GoogleAuthService() {
    final resolvedDrive = drive ?? DriveSyncClient(auth: _auth);
    _engine = engine ?? SyncEngine(auth: _auth, drive: resolvedDrive);
  }

  final SyncAuthProvider _auth;
  late final SyncEngine _engine;
  SettingsProvider? _settings;
  final bool _enableConnectivityListener;

  LocalReloadCallback? _onReloadAllProviders;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _debounceTimer;
  Timer? _pollTimer;
  DateTime? _lastSyncAttemptAt;
  bool _suppressMutationTracking = false;

  SyncAccountInfo? _account;
  SyncState _state = SyncState.disconnected;
  String _statusMessage = 'not connected';
  DateTime? _lastSyncedAt;
  int _pendingUploadCount = 0;
  int _pendingDownloadCount = 0;
  int _estimatedDriveBytes = 0;
  SyncConflictInfo? _conflict;

  SyncAccountInfo? get account => _account;
  bool get isSignedIn => _account != null;
  SyncState get state => _state;
  bool get isSyncing => _state == SyncState.syncing;
  String get statusMessage => _statusMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  int get pendingUploadCount => _pendingUploadCount;
  int get pendingDownloadCount => _pendingDownloadCount;
  int get totalPendingMediaCount => _pendingUploadCount + _pendingDownloadCount;
  int get estimatedDriveBytes => _estimatedDriveBytes;
  SyncConflictInfo? get conflict => _conflict;

  String get formattedDriveUsage {
    if (_estimatedDriveBytes < 1024) return '$_estimatedDriveBytes b';
    if (_estimatedDriveBytes < 1024 * 1024) {
      return '${(_estimatedDriveBytes / 1024).toStringAsFixed(1)} kb';
    }
    return '${(_estimatedDriveBytes / (1024 * 1024)).toStringAsFixed(1)} mb';
  }

  void attachDependencies({
    required SettingsProvider settings,
    required LocalReloadCallback onReloadAllProviders,
  }) {
    _settings = settings;
    _onReloadAllProviders = onReloadAllProviders;
  }

  /// Restores any existing Google session, loads cached sync stats, starts
  /// Wi-Fi listener, and runs an initial startup sync if enabled.
  Future<void> init() async {
    try {
      _account = await _auth.restoreSession();
    } catch (_) {
      _account = null;
    }

    await _refreshCachedStats();

    if (_account != null) {
      _state = totalPendingMediaCount > 0
          ? SyncState.waitingForWifi
          : SyncState.idle;
      _statusMessage = totalPendingMediaCount > 0
          ? '$totalPendingMediaCount media waiting for wi-fi'
          : 'connected';
    } else {
      _state = SyncState.disconnected;
      _statusMessage = 'not connected';
    }
    notifyListeners();

    if (_enableConnectivityListener) {
      _connectivitySub ??= Connectivity().onConnectivityChanged.listen((
        results,
      ) {
        final onWifi = results.contains(ConnectivityResult.wifi) ||
            results.contains(ConnectivityResult.ethernet);
        if (onWifi &&
            isSignedIn &&
            (_settings?.autoSyncEnabled ?? true) &&
            totalPendingMediaCount > 0) {
          syncNow();
        }
      });
    }

    if (isSignedIn && (_settings?.autoSyncEnabled ?? true)) {
      _startPeriodicPoll();
      unawaited(syncNow());
    }
  }

  void _startPeriodicPoll() {
    if (!_enableConnectivityListener) return;
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (isSignedIn &&
          !isSyncing &&
          _conflict == null &&
          (_settings?.autoSyncEnabled ?? true)) {
        syncNow();
      }
    });
  }

  /// Called by app-level provider listeners whenever local Daeri data changes.
  /// Marks local DB dirty and schedules a 5-second debounced auto-sync.
  void markLocalDataChanged() {
    if (_suppressMutationTracking) return;
    unawaited(_engine.markLocalDirty());
    if (!isSignedIn || !(_settings?.autoSyncEnabled ?? true)) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 5), () {
      if (isSignedIn && (_settings?.autoSyncEnabled ?? true)) {
        syncNow();
      }
    });
  }

  /// Triggers immediate sync when the app enters background.
  Future<void> onAppPaused() async {
    _debounceTimer?.cancel();
    if (!isSignedIn || !(_settings?.autoSyncEnabled ?? true)) return;
    if (await _engine.isLocalDirty()) {
      await syncNow();
    }
  }

  /// Triggers a pull/sync check when returning to the app from background.
  Future<void> onAppResumed() async {
    if (!isSignedIn || isSyncing || !(_settings?.autoSyncEnabled ?? true)) {
      return;
    }
    final last = _lastSyncAttemptAt;
    if (last != null && DateTime.now().difference(last).inSeconds < 5) {
      return;
    }
    await syncNow();
  }

  Future<bool> signIn() async {
    _state = SyncState.syncing;
    _statusMessage = 'signing in...';
    notifyListeners();
    try {
      _account = await _auth.signIn();
      _state = SyncState.idle;
      _statusMessage = 'connected as ${_account!.email}';
      notifyListeners();
      _startPeriodicPoll();
      await syncNow();
      return true;
    } catch (e) {
      _state = SyncState.error;
      _statusMessage = e.toString().replaceFirst('Bad state: ', '').toLowerCase();
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _debounceTimer?.cancel();
    _pollTimer?.cancel();
    _pollTimer = null;
    await _auth.signOut();
    _account = null;
    _conflict = null;
    _state = SyncState.disconnected;
    _statusMessage = 'not connected';
    notifyListeners();
  }

  Future<SyncCycleResult> syncNow({bool forceMedia = false}) async {
    if (!isSignedIn) {
      _state = SyncState.disconnected;
      _statusMessage = 'not connected';
      notifyListeners();
      return const SyncCycleResult(outcome: SyncOutcome.skippedDisconnected);
    }

    _debounceTimer?.cancel();
    _lastSyncAttemptAt = DateTime.now();
    _state = SyncState.syncing;
    _statusMessage = 'syncing...';
    notifyListeners();

    final quality = _settings?.syncMediaQuality ?? SyncMediaQuality.balanced;
    final wifiOnly = _settings?.syncMediaWifiOnly ?? true;
    final videoOnDemand = _settings?.syncVideoOnDemand ?? true;

    final result = await _engine.syncNow(
      mediaQuality: quality,
      wifiOnly: wifiOnly,
      videoOnDemand: videoOnDemand,
      forceMedia: forceMedia,
      onLocalDataReplaced: _reloadProvidersSafely,
    );

    await _applyResult(result);
    return result;
  }

  Future<SyncCycleResult> resolveConflictKeepLocal({
    bool forceMedia = false,
  }) async {
    final currentConflict = _conflict;
    if (currentConflict == null) {
      return const SyncCycleResult(outcome: SyncOutcome.upToDate);
    }
    _state = SyncState.syncing;
    _statusMessage = 'uploading this device...';
    notifyListeners();

    final result = await _engine.resolveConflictKeepLocal(
      conflict: currentConflict,
      mediaQuality: _settings?.syncMediaQuality ?? SyncMediaQuality.balanced,
      wifiOnly: _settings?.syncMediaWifiOnly ?? true,
      forceMedia: forceMedia,
    );
    await _applyResult(result);
    return result;
  }

  Future<SyncCycleResult> resolveConflictUseCloud({
    bool forceMedia = false,
  }) async {
    final currentConflict = _conflict;
    if (currentConflict == null) {
      return const SyncCycleResult(outcome: SyncOutcome.upToDate);
    }
    _state = SyncState.syncing;
    _statusMessage = 'downloading cloud version...';
    notifyListeners();

    final result = await _engine.resolveConflictUseCloud(
      conflict: currentConflict,
      wifiOnly: _settings?.syncMediaWifiOnly ?? true,
      videoOnDemand: _settings?.syncVideoOnDemand ?? true,
      forceMedia: forceMedia,
      onLocalDataReplaced: _reloadProvidersSafely,
    );
    await _applyResult(result);
    return result;
  }

  /// On-demand download helper for deferred cloud videos.
  Future<bool> ensureMediaDownloaded(String localPath) =>
      _engine.ensureMediaFileDownloaded(localPath);

  Future<void> _reloadProvidersSafely() async {
    _suppressMutationTracking = true;
    try {
      if (_onReloadAllProviders != null) {
        await _onReloadAllProviders!();
      }
    } finally {
      _suppressMutationTracking = false;
    }
  }

  Future<void> _applyResult(SyncCycleResult result) async {
    await _refreshCachedStats();
    switch (result.outcome) {
      case SyncOutcome.upToDate:
      case SyncOutcome.pushed:
      case SyncOutcome.pulled:
        _conflict = null;
        _state = totalPendingMediaCount > 0
            ? SyncState.waitingForWifi
            : SyncState.idle;
        _statusMessage = result.message;
      case SyncOutcome.conflict:
        _conflict = result.conflict;
        _state = SyncState.conflict;
        _statusMessage = 'sync conflict — choose which version to keep';
      case SyncOutcome.skippedDisconnected:
        _state = SyncState.disconnected;
        _statusMessage = 'not connected';
      case SyncOutcome.error:
        _state = SyncState.error;
        _statusMessage = result.message;
    }
    notifyListeners();
  }

  Future<void> _refreshCachedStats() async {
    final lastMs = await _engine.getLastSyncedAtMs();
    _lastSyncedAt =
        lastMs != null ? DateTime.fromMillisecondsSinceEpoch(lastMs) : null;
    _pendingUploadCount = (await _engine.loadUploadQueue()).length;
    _pendingDownloadCount = await _engine.countMissingLocalMedia(
      videoOnDemand: _settings?.syncVideoOnDemand ?? true,
    );
    final manifest = await _engine.loadCachedManifest();
    _estimatedDriveBytes = manifest?.totalMediaBytes ?? 0;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _pollTimer?.cancel();
    _connectivitySub?.cancel();
    super.dispose();
  }
}
