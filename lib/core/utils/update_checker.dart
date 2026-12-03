import 'dart:io';
import 'package:dio/dio.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_file/open_file.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class UpdateChecker {
  static const _repoOwner = 'aandrsta';
  static const _repoName = 'daeri';
  static const _apiUrl =
      'https://api.github.com/repos/$_repoOwner/$_repoName/releases/latest';

  static bool _hasCheckedThisSession = false;

  /// Silent check on startup — only opens modal if a newer GitHub Release exists.
  static Future<void> check(BuildContext context) async {
    if (_hasCheckedThisSession) return;
    _hasCheckedThisSession = true;

    try {
      final dio = Dio();
      final response = await dio
          .get(
            _apiUrl,
            options: Options(headers: {'Accept': 'application/vnd.github+json'}),
          )
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return;

      final data = response.data as Map<String, dynamic>;
      final latestTag =
          (data['tag_name'] as String).replaceAll('v', '').split('+').first;
      final downloadUrl = _findApkUrl(data['assets'] as List?);
      if (downloadUrl == null) return;

      final info = await PackageInfo.fromPlatform();
      if (_isNewer(latestTag, info.version) && context.mounted) {
        _showUpdateDialog(
          context,
          latestTag,
          downloadUrl,
          data['body'] as String? ?? '',
        );
      }
    } catch (_) {}
  }

  /// Manual check triggered by user — shows toast/snackbar feedback.
  static Future<void> checkManual(BuildContext context) async {
    try {
      final dio = Dio();
      final response = await dio
          .get(
            _apiUrl,
            options: Options(headers: {'Accept': 'application/vnd.github+json'}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        if (context.mounted) {
          _showSnack(context, 'Gagal menghubungi server', isError: true);
        }
        return;
      }

      final data = response.data as Map<String, dynamic>;
      final latestTag =
          (data['tag_name'] as String).replaceAll('v', '').split('+').first;
      final downloadUrl = _findApkUrl(data['assets'] as List?);
      final info = await PackageInfo.fromPlatform();

      if (!context.mounted) return;

      if (downloadUrl != null && _isNewer(latestTag, info.version)) {
        _showUpdateDialog(
          context,
          latestTag,
          downloadUrl,
          data['body'] as String? ?? '',
        );
      } else {
        _showSnack(context, 'Daeri sudah versi terbaru (v${info.version}) 🌸');
      }
    } catch (_) {
      if (context.mounted) {
        _showSnack(
          context,
          'Belum ada release atau tidak dapat memeriksa pembaruan',
          isError: true,
        );
      }
    }
  }

  static String? _findApkUrl(List? assets) {
    if (assets == null) return null;
    for (final asset in assets) {
      final name = (asset['name'] as String?) ?? '';
      if (name.endsWith('.apk')) {
        return asset['browser_download_url'] as String?;
      }
    }
    return null;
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.roseDark : AppColors.sageDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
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
      _statusText = 'Mempersiapkan...';
      _progress = 0;
    });

    try {
      if (Platform.isAndroid) {
        final status = await Permission.requestInstallPackages.request();
        if (!status.isGranted) {
          _showError('Izin instalasi diperlukan. Aktifkan di Pengaturan.');
          return;
        }
      }

      final dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final savePath = '${dir.path}/daeri-v${widget.version}.apk';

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
              _statusText = 'Mengunduh ${(pct * 100).toStringAsFixed(0)}%';
            });
          }
        },
      );

      if (!mounted) return;
      setState(() => _statusText = 'Membuka installer...');
      await OpenFile.open(savePath);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showError('Gagal mengunduh pembaruan');
    }
  }

  void _showError(String msg) {
    setState(() {
      _isDownloading = false;
      _statusText = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.roseDark,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
              color: AppColors.divider,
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
            'Update tersedia — v${widget.version}',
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
                backgroundColor: AppColors.scaffoldBg,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppColors.roseDark),
              ),
            ),
            const SizedBox(height: 8),
            Text(_statusText, style: AppTextStyles.caption),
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
                      side: const BorderSide(color: AppColors.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Nanti'),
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
                    _isDownloading ? 'Mengunduh...' : 'Download & Install',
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
