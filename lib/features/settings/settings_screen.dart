import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/backup_service.dart';
import '../../core/utils/notification_service.dart';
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
  ReminderConfig _plantRem = const ReminderConfig(
    enabled: false,
    hour: 9,
    minute: 0,
  );
  ReminderConfig _habitRem = const ReminderConfig(
    enabled: false,
    hour: 20,
    minute: 0,
  );
  ReminderConfig _cycleRem = const ReminderConfig(
    enabled: false,
    hour: 10,
    minute: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadVersion();
    _loadReminders();
  }

  Future<void> _loadReminders() async {
    final p = await NotificationService.loadPlantConfig();
    final h = await NotificationService.loadHabitConfig();
    final c = await NotificationService.loadCycleConfig();
    if (!mounted) return;
    setState(() {
      _plantRem = p;
      _habitRem = h;
      _cycleRem = c;
    });
  }

  Future<void> _pickReminderTime(
    ReminderConfig current,
    Future<void> Function(ReminderConfig next) onSave,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null || !mounted) return;
    final next = ReminderConfig(
      enabled: current.enabled,
      hour: picked.hour,
      minute: picked.minute,
    );
    await onSave(next);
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
        DaeriToast.show(context, message: 'backup zip ready');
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
      message: 'this will replace your current daets, media diary, cycle logs, garden, and rpg progress with the selected .zip backup.',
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
        DaeriToast.show(context, message: 'storage is already clean');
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
      setState(
        () => _orphanResult = const OrphanScanResult(files: [], totalBytes: 0),
      );
      DaeriToast.show(
        context,
        message: 'freed ${res.formattedSize}',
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
                'export cycle summary',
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
                    DaeriToast.show(context, message: 'cycle summary copied');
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
      appBar: AppBar(title: const Text('settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
        children: [
          // Data & Backup
          const Text('data & backup', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          _SettingsActionCard(
            icon: CupertinoIcons.cloud_upload,
            iconBg: AppColors.dustyRose.withAlpha(80),
            iconColor: AppColors.roseDark,
            title: 'export full backup (.zip)',
            subtitle: 'database, settings, rpg, garden & media',
            isLoading: _exporting,
            onTap: _exporting ? null : _handleExportBackup,
          ),
          const SizedBox(height: 10),
          _SettingsActionCard(
            icon: CupertinoIcons.cloud_download,
            iconBg: AppColors.lavender.withAlpha(80),
            iconColor: AppColors.lavenderDark,
            title: 'restore from backup (.zip)',
            subtitle: 'import & reload all data safely',
            isLoading: _restoring,
            onTap: _restoring ? null : _handleRestoreBackup,
          ),
          const SizedBox(height: 10),
          _SettingsActionCard(
            icon: CupertinoIcons.heart_fill,
            iconBg: AppColors.dustyRose.withAlpha(80),
            iconColor: AppColors.roseDark,
            title: 'export cycle summary',
            subtitle: 'markdown, json, or copy to clipboard',
            onTap: _handleExportCycle,
          ),
          const SizedBox(height: 20),

          // Storage Cleaner
          const Text('storage', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          _SettingsActionCard(
            icon: CupertinoIcons.sparkles,
            iconBg: AppColors.lavender.withAlpha(80),
            iconColor: AppColors.lavenderDark,
            title: 'orphan media cleaner',
            subtitle: _orphanResult == null
                ? 'scan unused media'
                : (_orphanResult!.files.isEmpty
                      ? 'no unused files found'
                      : '${_orphanResult!.files.length} unused files · ${_orphanResult!.formattedSize}'),
            isLoading: _scanningOrphans,
            onTap: _scanningOrphans ? null : _handleScanOrphans,
            footer: (_orphanResult != null && _orphanResult!.files.isNotEmpty)
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _cleaningOrphans
                            ? null
                            : _handleCleanOrphans,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.roseDark,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          _cleaningOrphans
                              ? 'cleaning...'
                              : 'clean ${_orphanResult!.formattedSize}',
                        ),
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 20),

          // Daily Reminders
          const Text('daily reminders', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                _ReminderRow(
                  title: 'plant watering',
                  subtitle: 'daily at ${_plantRem.formattedTime}',
                  enabled: _plantRem.enabled,
                  onTapTime: () => _pickReminderTime(_plantRem, (next) async {
                    setState(() => _plantRem = next);
                    await NotificationService.setPlantReminder(next);
                  }),
                  onToggle: (v) async {
                    final next = ReminderConfig(
                      enabled: v,
                      hour: _plantRem.hour,
                      minute: _plantRem.minute,
                    );
                    setState(() => _plantRem = next);
                    await NotificationService.setPlantReminder(next);
                  },
                ),
                _ReminderRow(
                  title: 'daily habit check-in',
                  subtitle: 'daily at ${_habitRem.formattedTime}',
                  enabled: _habitRem.enabled,
                  onTapTime: () => _pickReminderTime(_habitRem, (next) async {
                    setState(() => _habitRem = next);
                    await NotificationService.setHabitReminder(next);
                  }),
                  onToggle: (v) async {
                    final next = ReminderConfig(
                      enabled: v,
                      hour: _habitRem.hour,
                      minute: _habitRem.minute,
                    );
                    setState(() => _habitRem = next);
                    await NotificationService.setHabitReminder(next);
                  },
                ),
                _ReminderRow(
                  title: 'cycle prediction (2 days before)',
                  subtitle: 'notify at ${_cycleRem.formattedTime}',
                  enabled: _cycleRem.enabled,
                  onTapTime: () => _pickReminderTime(_cycleRem, (next) async {
                    final predicted = context
                        .read<CycleProvider>()
                        .predictedNextPeriod;
                    setState(() => _cycleRem = next);
                    await NotificationService.setCycleReminder(
                      next,
                      predictedStart: predicted,
                    );
                  }),
                  onToggle: (v) async {
                    final predicted = context
                        .read<CycleProvider>()
                        .predictedNextPeriod;
                    final next = ReminderConfig(
                      enabled: v,
                      hour: _cycleRem.hour,
                      minute: _cycleRem.minute,
                    );
                    setState(() => _cycleRem = next);
                    await NotificationService.setCycleReminder(
                      next,
                      predictedStart: predicted,
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // About
          const Text('about', style: AppTextStyles.labelLarge),
          const SizedBox(height: 10),
          DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(80),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Text('🌸', style: TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _versionLabel,
                        style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ── Check for Updates ───────────────────────────────────────────
          _SettingsActionCard(
            icon: CupertinoIcons.arrow_down_circle,
            iconBg: AppColors.dustyRose.withAlpha(80),
            iconColor: AppColors.roseDark,
            title: 'check for updates',
            subtitle: 'cek versi terbaru dari github releases',
            onTap: () => UpdateChecker.checkManual(context),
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

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTapTime,
    required this.onToggle,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTapTime;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title, style: AppTextStyles.labelLarge),
      subtitle: GestureDetector(
        onTap: onTapTime,
        child: Text(
          subtitle,
          style: AppTextStyles.caption.copyWith(color: AppColors.lavenderDark),
        ),
      ),
      trailing: Switch.adaptive(
        value: enabled,
        activeTrackColor: AppColors.roseDark,
        onChanged: onToggle,
      ),
    );
  }
}

class _SettingsActionCard extends StatelessWidget {
  const _SettingsActionCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.isLoading = false,
    this.footer,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool isLoading;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                    ),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              if (isLoading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: AppColors.textHint,
                ),
            ],
          ),
          ?footer,
        ],
      ),
    );
  }
}
