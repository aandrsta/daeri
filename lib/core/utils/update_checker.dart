import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/daeri_toast.dart';
import 'platform_helper.dart';

class UpdateChecker {
  static const _repoOwner = 'aandrsta';
  static const _repoName = 'daeri';
  static const _apiUrl =
      'https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest';

  static final ShorebirdUpdater _shorebird = ShorebirdUpdater();
  static bool _hasCheckedThisSession = false;
  static bool disableAutoCheckForTest = false;

  /// Returns the currently active Shorebird OTA patch number, or `null` when
  /// running on the base release or when Shorebird is unavailable.
  static Future<int?> currentPatchNumber() async {
    if (!PlatformHelper.isMobile) return null;
    try {
      if (!_shorebird.isAvailable) return null;
      final patch = await _shorebird.readCurrentPatch();
      return patch?.number;
    } catch (_) {
      return null;
    }
  }

  /// Checks Shorebird for an OTA patch (or pending restart) and shows the
  /// native restart prompt sheet when an update is ready.
  static Future<bool> _checkOtaPatch(
    BuildContext context, {
    bool showDownloadingToast = false,
  }) async {
    if (!PlatformHelper.isMobile) return false;
    try {
      if (!_shorebird.isAvailable) return false;
      final status = await _shorebird.checkForUpdate(track: UpdateTrack.stable);
      if (status == UpdateStatus.outdated) {
        if (showDownloadingToast && context.mounted) {
          DaeriToast.show(
            context,
            message: 'downloading new patch...',
            type: DaeriToastType.info,
          );
        }
        await _shorebird.update(track: UpdateTrack.stable);
        if (context.mounted) _showOtaReadySheet(context);
        return true;
      }
      if (status == UpdateStatus.restartRequired) {
        if (context.mounted) _showOtaReadySheet(context);
        return true;
      }
    } catch (_) {}
    return false;
  }

  /// Silent check on startup — opens modal if a newer GitHub Release APK or
  /// Shorebird OTA patch is available/ready.
  static Future<void> check(BuildContext context) async {
    if (_hasCheckedThisSession || disableAutoCheckForTest) return;
    _hasCheckedThisSession = true;

    var apkUpdateShown = false;
    try {
      final dio = Dio();
      final response = await dio
          .get(
            _apiUrl,
            options: Options(headers: {'Accept': 'application/vnd.github+json'}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final latestTag =
            (data['tag_name'] as String).replaceAll('v', '').split('+').first;
        final downloadUrl = _findReleaseAssetUrl(data['assets'] as List?);
        if (downloadUrl != null) {
          final info = await PackageInfo.fromPlatform();
          if (_isNewer(latestTag, info.version) && context.mounted) {
            apkUpdateShown = true;
            _showUpdateDialog(
              context,
              latestTag,
              downloadUrl,
              data['body'] as String? ?? '',
            );
          }
        }
      }
    } catch (_) {}

    if (!apkUpdateShown && context.mounted) {
      await _checkOtaPatch(context);
    }
  }

  /// Manual check triggered by user — checks Base Release APK and Shorebird OTA
  /// patch, showing toast feedback when already up to date.
  static Future<void> checkManual(BuildContext context) async {
    var githubReachable = false;
    try {
      final dio = Dio();
      final response = await dio
          .get(
            _apiUrl,
            options: Options(headers: {'Accept': 'application/vnd.github+json'}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        githubReachable = true;
        final data = response.data as Map<String, dynamic>;
        final latestTag =
            (data['tag_name'] as String).replaceAll('v', '').split('+').first;
        final downloadUrl = _findReleaseAssetUrl(data['assets'] as List?);
        final info = await PackageInfo.fromPlatform();

        if (!context.mounted) return;

        if (downloadUrl != null && _isNewer(latestTag, info.version)) {
          _showUpdateDialog(
            context,
            latestTag,
            downloadUrl,
            data['body'] as String? ?? '',
          );
          return;
        }
      }
    } catch (_) {}

    if (!context.mounted) return;
    final hasOta = await _checkOtaPatch(context, showDownloadingToast: true);
    if (hasOta || !context.mounted) return;

    if (!githubReachable) {
      _showSnack(
        context,
        'no release found or unable to check updates',
        isError: true,
      );
      return;
    }

    try {
      final info = await PackageInfo.fromPlatform();
      final patchNum = await currentPatchNumber();
      if (!context.mounted) return;
      final patchSuffix = patchNum != null ? ' · patch #$patchNum' : '';
      _showSnack(
        context,
        'daeri is already up to date (v${info.version.toLowerCase()}$patchSuffix)',
      );
    } catch (_) {
      if (context.mounted) {
        _showSnack(context, 'daeri is already up to date');
      }
    }
  }

  static String? _findReleaseAssetUrl(List? assets) {
    if (PlatformHelper.isWindows) {
      return findBestWindowsAssetUrl(assets);
    }
    return findBestApkUrl(assets);
  }

  /// Resolves the target install root, relaunch executable, and whether the
  /// running Windows binary uses the portable `daeri/bin/daeri.exe` layout.
  ///
  /// Returns `null` when running from a Flutter debug build directory so local
  /// `flutter run` sessions fall back safely to opening the downloaded ZIP.
  @visibleForTesting
  static ({String targetDir, String relaunchExe, bool isPortableLayout})?
      resolveWindowsUpdateTarget(
    String resolvedExecutable, {
    bool Function(String path)? fileExists,
  }) {
    final exists = fileExists ?? (path) => File(path).existsSync();
    final normalized = resolvedExecutable.replaceAll('/', '\\');
    final lower = normalized.toLowerCase();
    if (lower.contains('\\build\\windows\\') && lower.contains('\\debug\\')) {
      return null;
    }

    final exeDir = p.windows.dirname(normalized);
    final dirName = p.windows.basename(exeDir).toLowerCase();
    if (dirName == 'bin') {
      final parentDir = p.windows.dirname(exeDir);
      final launcherExe = p.windows.join(parentDir, 'daeri.exe');
      if (exists(launcherExe)) {
        return (
          targetDir: parentDir,
          relaunchExe: launcherExe,
          isPortableLayout: true,
        );
      }
    }

    return (
      targetDir: exeDir,
      relaunchExe: normalized,
      isPortableLayout: false,
    );
  }

  static String _psSingleQuote(String value) =>
      "'${value.replaceAll("'", "''")}'";

  /// Launches a detached PowerShell updater that waits for this process to exit,
  /// extracts [zipPath] over the current Daeri Windows folder, and relaunches
  /// Daeri automatically. Returns `true` when handed off and ready to exit.
  static Future<bool> applyWindowsZipUpdate(String zipPath) async {
    final target = resolveWindowsUpdateTarget(Platform.resolvedExecutable);
    if (target == null) return false;

    // Verify write permission in the install directory before exiting.
    final probe = File(p.join(target.targetDir, '.daeri_update_probe'));
    try {
      await probe.writeAsString('ok');
      await probe.delete();
    } catch (_) {
      return false;
    }

    final workDir = Directory(
      p.join(Directory.systemTemp.path, 'daeri_self_update'),
    );
    if (!workDir.existsSync()) {
      await workDir.create(recursive: true);
    }
    final extractDir = p.join(workDir.path, 'extracted');
    final scriptFile = File(p.join(workDir.path, 'apply_update.ps1'));

    final script = '''
\$ErrorActionPreference = 'Stop'
\$appPid = $pid
\$zipPath = ${_psSingleQuote(zipPath)}
\$extractDir = ${_psSingleQuote(extractDir)}
\$targetDir = ${_psSingleQuote(target.targetDir)}
\$relaunchExe = ${_psSingleQuote(target.relaunchExe)}
\$isPortable = \$${target.isPortableLayout ? 'true' : 'false'}

# Wait for the running Daeri process to exit cleanly
for (\$i = 0; \$i -lt 60; \$i++) {
  if (-not (Get-Process -Id \$appPid -ErrorAction SilentlyContinue)) { break }
  Start-Sleep -Milliseconds 250
}
Start-Sleep -Milliseconds 400

if (Test-Path \$extractDir) {
  Remove-Item \$extractDir -Recurse -Force
}
Expand-Archive -Path \$zipPath -DestinationPath \$extractDir -Force

\$srcRoot = Join-Path \$extractDir 'daeri'
if (-not (Test-Path \$srcRoot)) {
  \$srcRoot = \$extractDir
}
if (-not \$isPortable) {
  \$nestedBin = Join-Path \$srcRoot 'bin'
  if (Test-Path \$nestedBin) {
    \$srcRoot = \$nestedBin
  }
}

Copy-Item -Path (Join-Path \$srcRoot '*') -Destination \$targetDir -Recurse -Force

if (Test-Path \$relaunchExe) {
  Start-Process -FilePath \$relaunchExe
}

Remove-Item \$extractDir -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item \$zipPath -Force -ErrorAction SilentlyContinue
''';

    await scriptFile.writeAsString(script, flush: true);

    await Process.start(
      'powershell.exe',
      [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-WindowStyle',
        'Hidden',
        '-File',
        scriptFile.path,
      ],
      mode: ProcessStartMode.detached,
    );
    return true;
  }

  /// Selects the best Windows release asset from a GitHub Release, prioritizing
  /// installer `.exe` and falling back to Windows `.zip` bundles.
  @visibleForTesting
  static String? findBestWindowsAssetUrl(List? assets) {
    if (assets == null) return null;
    String? zipFallback;
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = ((asset['name'] as String?) ?? '').toLowerCase();
      final url = asset['browser_download_url'] as String?;
      if (url == null || url.isEmpty) continue;
      if (name.endsWith('.exe')) return url;
      if (name.endsWith('.zip') && name.contains('windows')) {
        zipFallback ??= url;
      }
    }
    return zipFallback;
  }

  /// Selects the best APK asset from a GitHub Release, prioritizing split-ABI
  /// builds (default `arm64-v8a` for modern 64-bit Android) with graceful
  /// fallback to universal `.apk` when split artifacts are unavailable.
  @visibleForTesting
  static String? findBestApkUrl(
    List? assets, {
    String preferredAbi = 'arm64-v8a',
  }) {
    if (assets == null) return null;
    final apkAssets = <({String name, String url})>[];
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = (asset['name'] as String?) ?? '';
      final url = asset['browser_download_url'] as String?;
      if (name.toLowerCase().endsWith('.apk') && url != null && url.isNotEmpty) {
        apkAssets.add((name: name.toLowerCase(), url: url));
      }
    }
    if (apkAssets.isEmpty) return null;

    // 1. Exact ABI match (e.g. app-arm64-v8a-release.apk)
    final abiLower = preferredAbi.toLowerCase();
    for (final a in apkAssets) {
      if (a.name.contains(abiLower)) return a.url;
    }
    // 2. Universal APK (no architecture tag in filename)
    const knownAbis = ['arm64-v8a', 'armeabi-v7a', 'x86_64', 'x86'];
    for (final a in apkAssets) {
      if (!knownAbis.any(a.name.contains)) return a.url;
    }
    // 3. Fallback to first available APK
    return apkAssets.first.url;
  }

  static bool _isNewer(String latest, String current) {
    final l = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final c = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (l.length < 3) {
      l.add(0);
    }
    while (c.length < 3) {
      c.add(0);
    }
    for (int i = 0; i < 3; i++) {
      if (l[i] > c[i]) return true;
      if (l[i] < c[i]) return false;
    }
    return false;
  }

  static void _showSnack(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    DaeriToast.show(
      context,
      message: message,
      type: isError ? DaeriToastType.error : DaeriToastType.success,
    );
  }

  static void _showOtaReadySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (_) => const _OtaReadySheet(),
    );
  }

  static void _showUpdateDialog(
    BuildContext context,
    String version,
    String downloadUrl,
    String changelog,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      builder: (_) => _UpdateSheet(
        version: version,
        downloadUrl: downloadUrl,
        changelog: changelog,
      ),
    );
  }
}

class _OtaReadySheet extends StatelessWidget {
  const _OtaReadySheet();

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: c.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.dustyRose.withAlpha(90),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CupertinoIcons.sparkles,
              color: AppColors.roseDark,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text('new update ready', style: AppTextStyles.titleLarge),
          const SizedBox(height: 8),
          Text(
            'a fresh patch has been downloaded. restart daeri to apply the latest changes.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    side: BorderSide(color: c.divider),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('later'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () => SystemNavigator.pop(),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.refresh, size: 18),
                  label: const Text('close to restart'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpdateSheet extends StatefulWidget {
  const _UpdateSheet({
    required this.version,
    required this.downloadUrl,
    required this.changelog,
  });

  final String version;
  final String downloadUrl;
  final String changelog;

  @override
  State<_UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<_UpdateSheet> {
  double _progress = 0;
  bool _isDownloading = false;
  String _statusText = '';
  final CancelToken _cancelToken = CancelToken();

  @override
  void dispose() {
    if (_isDownloading) _cancelToken.cancel();
    super.dispose();
  }

  Future<void> _downloadAndInstall() async {
    setState(() {
      _isDownloading = true;
      _statusText = 'preparing download...';
      _progress = 0;
    });

    try {
      if (Platform.isAndroid) {
        final status = await Permission.requestInstallPackages.request();
        if (!status.isGranted) {
          _showError('install permission needed — enable it in settings');
          return;
        }
      }

      final Directory dir;
      final String savePath;
      if (PlatformHelper.isWindows) {
        dir = await getDownloadsDirectory() ??
            await getApplicationDocumentsDirectory();
        final uriName = p.basename(Uri.parse(widget.downloadUrl).path);
        final fileName =
            uriName.isNotEmpty ? uriName : 'daeri-v${widget.version}-windows.zip';
        savePath = p.join(dir.path, fileName);
      } else {
        dir = await getExternalStorageDirectory() ??
            await getApplicationDocumentsDirectory();
        savePath = p.join(dir.path, 'daeri-v${widget.version}.apk');
      }

      final dio = Dio();
      await dio.download(
        widget.downloadUrl,
        savePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (total > 0 && mounted) {
            final pct = received / total;
            setState(() {
              _progress = pct;
              _statusText = 'downloading ${(pct * 100).toStringAsFixed(0)}%';
            });
          }
        },
      );

      if (!mounted) return;
      if (PlatformHelper.isWindows &&
          savePath.toLowerCase().endsWith('.zip')) {
        setState(() => _statusText = 'installing update & restarting...');
        final applied = await UpdateChecker.applyWindowsZipUpdate(savePath);
        if (applied) {
          exit(0);
        }
      }

      setState(() => _statusText = 'opening installer...');
      await PlatformHelper.openFile(savePath);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showError('failed to download update');
    }
  }

  void _showError(String msg) {
    setState(() {
      _isDownloading = false;
      _statusText = '';
    });
    if (!mounted) return;
    DaeriToast.show(
      context,
      message: msg,
      type: DaeriToastType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: c.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.dustyRose.withAlpha(90),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              CupertinoIcons.arrow_down_circle_fill,
              color: AppColors.roseDark,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'update available — v${widget.version.toLowerCase()}',
            style: AppTextStyles.titleLarge,
          ),
          const SizedBox(height: 8),
          if (widget.changelog.isNotEmpty)
            Text(
              widget.changelog.length > 200
                  ? '${widget.changelog.substring(0, 200)}...'
                  : widget.changelog,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
            ),
          const SizedBox(height: 20),
          if (_isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                minHeight: 8,
                backgroundColor: c.scaffoldBg,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.roseDark),
              ),
            ),
            const SizedBox(height: 8),
            Text(_statusText, style: AppTextStyles.captionOf(context)),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              if (!_isDownloading) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: BorderSide(color: c.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('later'),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _isDownloading ? null : _downloadAndInstall,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.cloud_download, size: 18),
                  label: Text(
                    _isDownloading ? 'downloading...' : 'download & install',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
