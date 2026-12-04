import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/backup_service.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _versionLabel = 'daeri';
  bool _exporting = false;
  bool _restoring = false;
  bool _scanningOrphans = false;
  bool _cleaningOrphans = false;
  OrphanScanResult? _orphanResult;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _versionLabel = 'daeri v${info.version.toLowerCase()}';
      });
    } catch (_) {}
  }

  Future<void> _handleExportBackup() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      await BackupService.exportAndShareBackup();
      if (mounted) {
        DaeriToast.show(context, message: 'backup zip ready 🌸');
      }
    } catch (e) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'backup failed: ${e.toString().toLowerCase()}',
          type: DaeriToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _handleRestoreBackup() async {
    if (_restoring) return;
    final confirmed = await showDaeriConfirmDialog(
      context,
      title: 'restore from backup?',
      message:
          'this will replace your current daets, media diary, cycle logs, garden, and rpg progress with the selected .zip backup.',
      confirmLabel: 'restore',
    );
    if (!confirmed || !mounted) return;

    setState(() => _restoring = true);
    try {
      final res = await BackupService.pickAndRestoreBackup(context);
      if (!mounted) return;
      if (!res.cancelled) {
        DaeriToast.show(
          context,
          message: res.message,
          type: res.success ? DaeriToastType.success : DaeriToastType.error,
        );
      }
    } catch (e) {
      if (mounted) {
        DaeriToast.show(
          context,
          message: 'restore failed: ${e.toString().toLowerCase()}',
          type: DaeriToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _handleScanOrphans() async {
    if (_scanningOrphans) return;
    setState(() => _scanningOrphans = true);
    try {
      final res = await BackupService.scanOrphanMedia();
      if (!mounted) return;
      setState(() => _orphanResult = res);
      if (res.files.isEmpty) {
        DaeriToast.show(context, message: 'storage is already clean ✨');
      }
    } finally {
      if (mounted) setState(() => _scanningOrphans = false);
    }
  }

  Future<void> _handleCleanOrphans() async {
    final res = _orphanResult;
    if (res == null || res.files.isEmpty || _cleaningOrphans) return;
    final confirmed = await showDaeriConfirmDialog(
      context,
      title: 'clean unused media?',
      message:
          'delete ${res.files.length} unused files (${res.formattedSize})? referenced photos and voice notes will not be touched.',
      confirmLabel: 'clean',
    );
    if (!confirmed || !mounted) return;

    setState(() => _cleaningOrphans = true);
    try {
      await BackupService.cleanOrphanMedia(res.files);
      if (!mounted) return;
      setState(() => _orphanResult = const OrphanScanResult(files: [], totalBytes: 0));
      DaeriToast.show(
        context,
        message: 'freed ${res.formattedSize} ✨',
        type: DaeriToastType.success,
      );
    } finally {
      if (mounted) setState(() => _cleaningOrphans = false);
    }
  }

  Future<void> _handleExportCycle() async {
    final cycle = context.read<CycleProvider>();
    if (cycle.logs.isEmpty) {
      DaeriToast.show(
        context,
        message: 'no cycle logs to export yet',
        type: DaeriToastType.info,
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'export cycle summary 🌸',
                style: AppTextStyles.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(CupertinoIcons.doc_text),
                title: const Text('share as markdown (.md)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await BackupService.shareCycleSummary(
                    logs: cycle.logs,
                    avgCycleLength: cycle.averageCycleLength.toDouble(),
                    nextPredicted: cycle.predictedNextPeriod,
                  );
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.doc_chart),
                title: const Text('share as json (.json)'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await BackupService.shareCycleSummary(
                    logs: cycle.logs,
                    avgCycleLength: cycle.averageCycleLength.toDouble(),
                    nextPredicted: cycle.predictedNextPeriod,
                    asJson: true,
                  );
                },
              ),
              ListTile(
                leading: const Icon(CupertinoIcons.doc_on_clipboard),
                title: const Text('copy summary text'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final md = BackupService.buildCycleSummaryMarkdown(
                    cycle.logs,
                    avgCycleLength: cycle.averageCycleLength.toDouble(),
                    nextPredicted: cycle.predictedNextPeriod,
                  );
                  await Clipboard.setData(ClipboardData(text: md));
                  if (mounted) {
                    DaeriToast.show(
                      context,
                      message: 'cycle summary copied ✨',
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('settings ⚙️')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
        children: [
          // Profile card
          DaeriCard(
            color: AppColors.dustyRose.withAlpha(50),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.push('/profile/edit'),
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.dustyRose,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        (settings.displayName.isEmpty
                                ? 'd'
                                : settings.displayName[0])
                            .toLowerCase(),
                        style: AppTextStyles.titleLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.displayName.toLowerCase(),
                        style: AppTextStyles.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'your personal space 🌸',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () => _editName(context, settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Data & Backup
          const Text('data & backup', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(
                    CupertinoIcons.cloud_upload,
                    color: AppColors.roseDark,
                  ),
                  title: const Text('export full backup (.zip)'),
                  subtitle: const Text(
                    'database, settings, rpg, garden & media',
                    style: AppTextStyles.caption,
                  ),
                  trailing: _exporting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(CupertinoIcons.chevron_right, size: 16),
                  onTap: _exporting ? null : _handleExportBackup,
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(
                    CupertinoIcons.cloud_download,
                    color: AppColors.lavenderDark,
                  ),
                  title: const Text('restore from backup (.zip)'),
                  subtitle: const Text(
                    'import & reload all data safely',
                    style: AppTextStyles.caption,
                  ),
                  trailing: _restoring
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(CupertinoIcons.chevron_right, size: 16),
                  onTap: _restoring ? null : _handleRestoreBackup,
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(
                    CupertinoIcons.heart_fill,
                    color: AppColors.roseDark,
                  ),
                  title: const Text('export cycle summary'),
                  subtitle: const Text(
                    'markdown, json, or copy to clipboard',
                    style: AppTextStyles.caption,
                  ),
                  trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                  onTap: _handleExportCycle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Storage Cleaner
          const Text('storage', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const Icon(
                    CupertinoIcons.sparkles,
                    color: AppColors.lavenderDark,
                  ),
                  title: const Text('orphan media cleaner'),
                  subtitle: Text(
                    _orphanResult == null
                        ? 'scan unused photos, voice notes & covers'
                        : (_orphanResult!.files.isEmpty
                              ? 'no unused files found ✨'
                              : '${_orphanResult!.files.length} unused files · ${_orphanResult!.formattedSize}'),
                    style: AppTextStyles.caption,
                  ),
                  trailing: _scanningOrphans
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: _handleScanOrphans,
                          child: const Text('scan'),
                        ),
                ),
                if (_orphanResult != null && _orphanResult!.files.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ElevatedButton(
                    onPressed: _cleaningOrphans ? null : _handleCleanOrphans,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.roseDark,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(
                      _cleaningOrphans
                          ? 'cleaning...'
                          : 'clean ${_orphanResult!.formattedSize} ✨',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // About
          const Text('about', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            child: Column(
              children: [
                _AboutTile(icon: '🌸', label: _versionLabel),
                const Divider(height: 1),
                const _AboutTile(
                  icon: '💜',
                  label: 'made with love, just for you',
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Check for Updates ───────────────────────────────────────────
          DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            onTap: () => UpdateChecker.checkManual(context),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(80),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    CupertinoIcons.arrow_down_circle,
                    color: AppColors.roseDark,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'check for updates',
                        style: AppTextStyles.titleMedium.copyWith(
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'cek versi terbaru dari github releases',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: AppColors.textHint,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _editName(BuildContext context, SettingsProvider settings) {
    final ctrl = TextEditingController(text: settings.displayName);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('your name'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'enter name…'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              settings.updateDisplayName(ctrl.text.trim());
              Navigator.pop(context);
            },
            child: const Text('save'),
          ),
        ],
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  const _AboutTile({required this.icon, required this.label});
  final String icon, label;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Text(icon, style: const TextStyle(fontSize: 20)),
    title: Text(label, style: AppTextStyles.bodyLarge),
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    dense: true,
  );
}
