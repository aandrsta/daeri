import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/sync/sync_models.dart';
import '../../core/sync/sync_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/backup_service.dart';
import '../../core/utils/notification_service.dart';
import '../../core/utils/update_checker.dart';
import '../../core/widgets/widgets.dart';
import 'app_lock_screen.dart';
import 'sync_settings_sheet.dart';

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
  RollcallReminderConfig _rollcallRem = const RollcallReminderConfig(
    enabled: false,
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
    final r = await NotificationService.loadRollcallConfig();
    if (!mounted) return;
    setState(() {
      _plantRem = p;
      _habitRem = h;
      _cycleRem = c;
      _rollcallRem = r;
    });
  }

  Future<bool> _ensureNotificationPermission() async {
    final granted = await NotificationService.requestPermissions();
    if (!granted && mounted) {
      DaeriToast.show(
        context,
        message: 'notification permission denied — enable it in phone settings',
        type: DaeriToastType.info,
      );
    }
    return granted;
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

  Future<void> _openRollcallReminderConfig() async {
    var draft = _rollcallRem;
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.daeriColors;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: DaeriSheetHandle()),
                const SizedBox(height: 12),
                Text(
                  'sunday rollcall schedule',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'rollcall opens every sunday — pick a time to curate up to 10 photos from your week.',
                  style: AppTextStyles.captionOf(ctx),
                ),
                const SizedBox(height: 14),
                DaeriChip(
                  label: 'every sunday',
                  color: AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95),
                  textColor: c.roseText,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(
                          hour: draft.hour,
                          minute: draft.minute,
                        ),
                      );
                      if (picked != null) {
                        setSheetState(
                          () => draft = draft.copyWith(
                            hour: picked.hour,
                            minute: picked.minute,
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      CupertinoIcons.clock,
                      size: 16,
                      color: c.roseText,
                    ),
                    label: Text('time · ${draft.formattedTime}'),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      setState(() => _rollcallRem = draft);
                      await NotificationService.setRollcallReminder(draft);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted && draft.enabled) {
                        DaeriToast.show(
                          context,
                          message:
                              'weekly rollcall reminder updated (${draft.summaryLabel})',
                        );
                      }
                    },
                    child: const Text('save schedule'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final c = context.daeriColors;
    final hasPhoto =
        settings.avatarImagePath.isNotEmpty &&
        File(settings.avatarImagePath).existsSync();

    return Scaffold(
      appBar: AppBar(title: const Text('settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 60),
        children: [
          // 1. Profile
          const _SettingsSectionLabel('profile'),
          const SizedBox(height: 8),
          DaeriCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: () => context.push('/profile/edit'),
            child: Row(
              children: [
                if (hasPhoto)
                  ClipOval(
                    child: Image.file(
                      File(settings.avatarImagePath),
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: settings.avatarEmojiColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        settings.avatarEmoji,
                        style: const TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.displayName.toLowerCase(),
                        style: AppTextStyles.titleMedium.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        settings.nickname.toLowerCase(),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(75),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'edit',
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 2. Appearance (Theme Mode & UI Scale)
          const _SettingsSectionLabel('appearance'),
          const SizedBox(height: 8),
          DaeriCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'theme',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                DaeriSegmentBar<String>(
                  options: const [
                    DaeriSegmentOption(value: 'light', label: 'light'),
                    DaeriSegmentOption(value: 'dark', label: 'dark'),
                    DaeriSegmentOption(value: 'system', label: 'system'),
                  ],
                  selected: settings.themeModeKey,
                  onChanged: (mode) => settings.setThemeMode(mode),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'ui scale',
                      style: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    DaeriChip(
                      label: '${settings.uiScalePreset.percent}%',
                      color: AppColors.dustyRose.withAlpha(c.isDark ? 65 : 95),
                      textColor: c.roseText,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DaeriSegmentBar<UiScalePreset>(
                  options: const [
                    DaeriSegmentOption(
                      value: UiScalePreset.compact,
                      label: 'compact',
                    ),
                    DaeriSegmentOption(
                      value: UiScalePreset.cozy,
                      label: 'cozy',
                    ),
                    DaeriSegmentOption(
                      value: UiScalePreset.standard,
                      label: 'standard',
                    ),
                  ],
                  selected: settings.uiScalePreset,
                  onChanged: (preset) => settings.setUiScale(preset),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 3. Journal
          const _SettingsSectionLabel('journal'),
          const SizedBox(height: 8),
          _SettingsGroupCard(
            children: [
              _SettingsGroupTile(
                icon: CupertinoIcons.pencil_circle_fill,
                iconBg: AppColors.dustyRose.withAlpha(80),
                iconColor: AppColors.roseDark,
                title: 'edit daets',
                trailing: Switch.adaptive(
                  value: settings.allowEditDaets,
                  activeTrackColor: AppColors.roseDark,
                  onChanged: (v) async {
                    await settings.setAllowEditDaets(v);
                    if (context.mounted) {
                      DaeriToast.show(
                        context,
                        message: v
                            ? 'edit daets enabled'
                            : 'edit daets disabled',
                        type: v ? DaeriToastType.success : DaeriToastType.info,
                      );
                    }
                  },
                ),
                onTap: () async {
                  final next = !settings.allowEditDaets;
                  await settings.setAllowEditDaets(next);
                  if (context.mounted) {
                    DaeriToast.show(
                      context,
                      message: next
                          ? 'edit daets enabled'
                          : 'edit daets disabled',
                      type: next
                          ? DaeriToastType.success
                          : DaeriToastType.info,
                    );
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 4. Privacy (App Lock PIN & Biometric)
          const _SettingsSectionLabel('privacy'),
          const SizedBox(height: 8),
          _SettingsGroupCard(
            children: [
              _SettingsGroupTile(
                icon: CupertinoIcons.lock_fill,
                iconBg: AppColors.lavender.withAlpha(80),
                iconColor: AppColors.lavenderDark,
                title: settings.appLockEnabled
                    ? 'change pin'
                    : 'set app lock pin',
                trailing: Switch.adaptive(
                  value: settings.appLockEnabled,
                  activeTrackColor: AppColors.lavenderDark,
                  onChanged: (v) async {
                    if (v) {
                      final pin = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) =>
                              const AppLockScreen(isSetupMode: true),
                        ),
                      );
                      if (pin != null && pin.length == 4 && context.mounted) {
                        await settings.setAppLockPin(pin);
                        if (context.mounted) {
                          DaeriToast.show(context, message: 'app lock enabled');
                        }
                      }
                    } else {
                      await settings.disableAppLock();
                      if (context.mounted) {
                        DaeriToast.show(
                          context,
                          message: 'app lock disabled',
                          type: DaeriToastType.info,
                        );
                      }
                    }
                  },
                ),
                onTap: () async {
                  final pin = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => const AppLockScreen(isSetupMode: true),
                    ),
                  );
                  if (pin != null && pin.length == 4 && context.mounted) {
                    await settings.setAppLockPin(pin);
                    if (context.mounted) {
                      DaeriToast.show(context, message: 'pin updated');
                    }
                  }
                },
              ),
              if (settings.appLockEnabled)
                _SettingsGroupTile(
                  icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                  iconBg: AppColors.sage.withAlpha(80),
                  iconColor: AppColors.sageDark,
                  title: 'biometric unlock',
                  trailing: Switch.adaptive(
                    value: settings.biometricEnabled,
                    activeTrackColor: AppColors.sageDark,
                    onChanged: (v) => settings.setBiometricEnabled(v),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 20),

          // 4. Reminders
          const _SettingsSectionLabel('reminders'),
          const SizedBox(height: 8),
          _SettingsGroupCard(
            children: [
              _ReminderRow(
                icon: CupertinoIcons.leaf_arrow_circlepath,
                iconBg: AppColors.sage.withAlpha(80),
                iconColor: AppColors.sageDark,
                title: 'plant watering',
                timeLabel: _plantRem.formattedTime,
                enabled: _plantRem.enabled,
                onTapTime: () => _pickReminderTime(_plantRem, (next) async {
                  setState(() => _plantRem = next);
                  await NotificationService.setPlantReminder(next);
                  if (context.mounted && next.enabled) {
                    DaeriToast.show(
                      context,
                      message: 'plant reminder set for ${next.formattedTime}',
                    );
                  }
                }),
                onToggle: (v) async {
                  if (v && !await _ensureNotificationPermission()) return;
                  final next = ReminderConfig(
                    enabled: v,
                    hour: _plantRem.hour,
                    minute: _plantRem.minute,
                  );
                  if (!context.mounted) return;
                  setState(() => _plantRem = next);
                  await NotificationService.setPlantReminder(next);
                  if (context.mounted && v) {
                    DaeriToast.show(
                      context,
                      message: 'plant reminder set for ${next.formattedTime}',
                    );
                  }
                },
              ),
              _ReminderRow(
                icon: CupertinoIcons.sparkles,
                iconBg: AppColors.lavender.withAlpha(80),
                iconColor: AppColors.lavenderDark,
                title: 'habit check-in',
                timeLabel: _habitRem.formattedTime,
                enabled: _habitRem.enabled,
                onTapTime: () => _pickReminderTime(_habitRem, (next) async {
                  setState(() => _habitRem = next);
                  await NotificationService.setHabitReminder(next);
                  if (context.mounted && next.enabled) {
                    DaeriToast.show(
                      context,
                      message: 'habit reminder set for ${next.formattedTime}',
                    );
                  }
                }),
                onToggle: (v) async {
                  if (v && !await _ensureNotificationPermission()) return;
                  final next = ReminderConfig(
                    enabled: v,
                    hour: _habitRem.hour,
                    minute: _habitRem.minute,
                  );
                  if (!context.mounted) return;
                  setState(() => _habitRem = next);
                  await NotificationService.setHabitReminder(next);
                  if (context.mounted && v) {
                    DaeriToast.show(
                      context,
                      message: 'habit reminder set for ${next.formattedTime}',
                    );
                  }
                },
              ),
              _ReminderRow(
                icon: CupertinoIcons.drop_fill,
                iconBg: AppColors.dustyRose.withAlpha(80),
                iconColor: AppColors.roseDark,
                title: 'cycle prediction',
                timeLabel: _cycleRem.formattedTime,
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
                  if (context.mounted && next.enabled) {
                    DaeriToast.show(
                      context,
                      message: predicted != null
                          ? 'cycle reminder set for ${next.formattedTime}'
                          : 'saved — log your cycle first to schedule prediction',
                      type: predicted != null
                          ? DaeriToastType.success
                          : DaeriToastType.info,
                    );
                  }
                }),
                onToggle: (v) async {
                  if (v && !await _ensureNotificationPermission()) return;
                  if (!context.mounted) return;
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
                  if (context.mounted && v) {
                    DaeriToast.show(
                      context,
                      message: predicted != null
                          ? 'cycle reminder set for ${next.formattedTime}'
                          : 'saved — log your cycle first to schedule prediction',
                      type: predicted != null
                          ? DaeriToastType.success
                          : DaeriToastType.info,
                    );
                  }
                },
              ),
              _ReminderRow(
                icon: CupertinoIcons.camera_fill,
                iconBg: AppColors.sky.withAlpha(85),
                iconColor: AppColors.skyDark,
                title: 'weekly rollcall',
                timeLabel: _rollcallRem.summaryLabel,
                enabled: _rollcallRem.enabled,
                onTapTime: _openRollcallReminderConfig,
                onToggle: (v) async {
                  if (v && !await _ensureNotificationPermission()) return;
                  final next = _rollcallRem.copyWith(enabled: v);
                  if (!context.mounted) return;
                  setState(() => _rollcallRem = next);
                  await NotificationService.setRollcallReminder(next);
                  if (context.mounted && v) {
                    DaeriToast.show(
                      context,
                      message:
                          'weekly rollcall reminder enabled (${next.summaryLabel})',
                    );
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 20),

          // 3. Data & Storage
          const _SettingsSectionLabel('data & storage'),
          const SizedBox(height: 8),
          Builder(
            builder: (context) {
              SyncProvider? sync;
              try {
                sync = context.watch<SyncProvider>();
              } on ProviderNotFoundException {
                sync = null;
              }
              final syncLabel = switch (sync?.state) {
                SyncState.idle => 'synced',
                SyncState.syncing => 'syncing...',
                SyncState.waitingForWifi => 'wi-fi queue',
                SyncState.conflict => 'conflict',
                SyncState.error => 'error',
                _ => 'off',
              };
              final syncBg = switch (sync?.state) {
                SyncState.idle => AppColors.sage,
                SyncState.syncing => AppColors.sky,
                SyncState.waitingForWifi => AppColors.study,
                SyncState.conflict || SyncState.error => AppColors.error,
                _ => context.daeriColors.surfaceAlt,
              };
              final syncFg = switch (sync?.state) {
                SyncState.idle => AppColors.sageDark,
                SyncState.syncing => AppColors.skyDark,
                SyncState.waitingForWifi => AppColors.amberDark,
                SyncState.conflict || SyncState.error => Colors.white,
                _ => context.daeriColors.textHint,
              };
              return _SettingsGroupCard(
                children: [
                  if (sync != null)
                    _SettingsGroupTile(
                      icon: CupertinoIcons.cloud,
                      iconBg: AppColors.sage.withAlpha(85),
                      iconColor: AppColors.sageDark,
                      title: 'google drive sync',
                      isLoading: sync.isSyncing,
                      trailing: _SettingsStatusPill(
                        label: syncLabel,
                        bgColor: syncBg,
                        textColor: syncFg,
                      ),
                      onTap: () => SyncSettingsSheet.show(context),
                    ),
                  _SettingsGroupTile(
                    icon: CupertinoIcons.cloud_upload,
                    iconBg: AppColors.dustyRose.withAlpha(80),
                    iconColor: AppColors.roseDark,
                    title: 'export backup',
                    isLoading: _exporting,
                    onTap: _exporting ? null : _handleExportBackup,
                  ),
                  _SettingsGroupTile(
                    icon: CupertinoIcons.cloud_download,
                    iconBg: AppColors.lavender.withAlpha(80),
                    iconColor: AppColors.lavenderDark,
                    title: 'restore backup',
                    isLoading: _restoring,
                    onTap: _restoring ? null : _handleRestoreBackup,
                  ),
                  _SettingsGroupTile(
                    icon: Icons.delete_outline_rounded,
                    iconBg: AppColors.sky.withAlpha(80),
                    iconColor: AppColors.skyDark,
                    title: 'clean unused media',
                    isLoading: _scanningOrphans || _cleaningOrphans,
                    trailing: _orphanResult == null
                        ? null
                        : (_orphanResult!.files.isEmpty
                              ? const _SettingsStatusPill(
                                  label: 'clean',
                                  bgColor: AppColors.sage,
                                  textColor: AppColors.sageDark,
                                )
                              : GestureDetector(
                                  onTap: _cleaningOrphans
                                      ? null
                                      : _handleCleanOrphans,
                                  child: _SettingsStatusPill(
                                    label: _cleaningOrphans
                                        ? 'cleaning...'
                                        : 'clean ${_orphanResult!.formattedSize}',
                                    bgColor: AppColors.roseDark,
                                    textColor: Colors.white,
                                  ),
                                )),
                    onTap: _scanningOrphans ? null : _handleScanOrphans,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          // 4. App
          const _SettingsSectionLabel('app'),
          const SizedBox(height: 8),
          _SettingsGroupCard(
            children: [
              _SettingsGroupTile(
                icon: CupertinoIcons.info,
                iconBg: AppColors.study.withAlpha(110),
                iconColor: AppColors.amberDark,
                title: _versionLabel,
                showChevron: false,
              ),
              _SettingsGroupTile(
                icon: CupertinoIcons.arrow_down_circle,
                iconBg: AppColors.dustyRose.withAlpha(80),
                iconColor: AppColors.roseDark,
                title: 'check for updates',
                onTap: () => UpdateChecker.checkManual(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: AppTextStyles.labelLarge.copyWith(color: c.textSecondary),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[children[i]],
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.timeLabel,
    required this.enabled,
    required this.onTapTime,
    required this.onToggle,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String timeLabel;
  final bool enabled;
  final VoidCallback onTapTime;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          DaeriIconBadge(
            icon: icon,
            backgroundColor: iconBg,
            iconColor: iconColor,
            iconSize: 18,
            borderRadius: 18,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.labelLarge.copyWith(fontSize: 14),
            ),
          ),
          GestureDetector(
            onTap: onTapTime,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.lavender.withAlpha(65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                timeLabel,
                style: AppTextStyles.labelSmall.copyWith(
                  color: context.daeriColors.lavenderText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: enabled,
            activeTrackColor: AppColors.roseDark,
            onChanged: onToggle,
          ),
        ],
      ),
    );
  }
}

class _SettingsGroupTile extends StatelessWidget {
  const _SettingsGroupTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    this.isLoading = false,
    this.showChevron = true,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final bool isLoading;
  final bool showChevron;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            DaeriIconBadge(
              icon: icon,
              backgroundColor: iconBg,
              iconColor: iconColor,
              iconSize: 18,
              borderRadius: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.labelLarge.copyWith(fontSize: 14),
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (trailing != null)
              trailing!
            else if (showChevron)
              Icon(
                CupertinoIcons.chevron_forward,
                size: 16,
                color: context.daeriColors.textHint,
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsStatusPill extends StatelessWidget {
  const _SettingsStatusPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor.withAlpha(bgColor == AppColors.roseDark ? 255 : 70),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
