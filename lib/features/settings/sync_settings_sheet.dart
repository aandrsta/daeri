import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/sync/google_auth_service.dart';
import '../../core/sync/sync_models.dart';
import '../../core/sync/sync_provider.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/platform_helper.dart';
import '../../core/utils/time_formatter.dart';
import '../../core/utils/video_compressor.dart';
import '../../core/widgets/widgets.dart';

/// Bottom sheet for configuring Google Drive (`appDataFolder`) Auto-Sync,
/// Wi-Fi media queue, video quality, desktop OAuth credentials, and conflict
/// resolution.
class SyncSettingsSheet extends StatefulWidget {
  const SyncSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => const SyncSettingsSheet(),
    );
  }

  @override
  State<SyncSettingsSheet> createState() => _SyncSettingsSheetState();
}

class _SyncSettingsSheetState extends State<SyncSettingsSheet> {
  bool _hasOAuthConfig = false;
  bool _loadingConfig = true;

  @override
  void initState() {
    super.initState();
    _loadOAuthState();
  }

  Future<void> _loadOAuthState() async {
    final has = PlatformHelper.isDesktop
        ? await GoogleAuthService.hasDesktopOAuthConfig()
        : await GoogleAuthService.hasAndroidOAuthConfig();
    if (!mounted) return;
    setState(() {
      _hasOAuthConfig = has;
      _loadingConfig = false;
    });
  }

  Future<void> _openOAuthConfigDialog() async {
    if (PlatformHelper.isDesktop) {
      await _openDesktopOAuthDialog();
      return;
    }
    await _openAndroidOAuthDialog();
  }

  Future<void> _openAndroidOAuthDialog() async {
    final current = await GoogleAuthService.loadAndroidWebClientId();
    if (!mounted) return;
    final webIdCtrl = TextEditingController(text: current);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'android google oauth',
          style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'paste your web application client id (not android client id) from google cloud console. you also need an android oauth client in the same project with your package name & sha-1.',
                style: AppTextStyles.captionOf(ctx),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: webIdCtrl,
                decoration: const InputDecoration(
                  labelText: 'web client id',
                  hintText: 'xxxx.apps.googleusercontent.com',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await GoogleAuthService.saveAndroidWebClientId(webIdCtrl.text);
      await _loadOAuthState();
      if (mounted) {
        DaeriToast.show(context, message: 'android oauth config saved');
      }
    }
    webIdCtrl.dispose();
  }

  Future<void> _openDesktopOAuthDialog() async {
    final current = await GoogleAuthService.loadDesktopOAuthConfig();
    if (!mounted) return;
    final idCtrl = TextEditingController(text: current.clientId);
    final secretCtrl = TextEditingController(text: current.clientSecret);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'desktop google oauth',
          style: AppTextStyles.titleLarge.copyWith(fontWeight: FontWeight.w800),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'paste your desktop app oauth client id & secret from google cloud console (must be type desktop app, not web or android; stored locally on this pc only).',
                style: AppTextStyles.captionOf(ctx),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: idCtrl,
                decoration: const InputDecoration(
                  labelText: 'client id',
                  hintText: 'xxxx.apps.googleusercontent.com',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: secretCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'client secret',
                  hintText: 'GOCSPX-...',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await GoogleAuthService.saveDesktopOAuthConfig(
        clientId: idCtrl.text,
        clientSecret: secretCtrl.text,
      );
      await _loadOAuthState();
      if (mounted) {
        DaeriToast.show(context, message: 'desktop oauth config saved');
      }
    }
    idCtrl.dispose();
    secretCtrl.dispose();
  }

  Future<void> _handleSignIn(SyncProvider sync) async {
    if (!_hasOAuthConfig) {
      await _openOAuthConfigDialog();
      if (!_hasOAuthConfig || !mounted) return;
    }
    final ok = await sync.signIn();
    if (!mounted) return;
    DaeriToast.show(
      context,
      message: ok ? 'google drive connected' : sync.statusMessage,
      type: ok ? DaeriToastType.success : DaeriToastType.error,
    );
  }

  Future<void> _handleDisconnect(SyncProvider sync) async {
    final confirmed = await showDaeriConfirmDialog(
      context,
      title: 'disconnect google drive?',
      message:
          'your local data stays safe on this device. cloud auto-sync will pause until you sign in again.',
      confirmLabel: 'disconnect',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await sync.signOut();
    if (mounted) {
      DaeriToast.show(context, message: 'google drive disconnected');
    }
  }

  Future<void> _openConflictSheet(
    SyncProvider sync,
    SyncConflictInfo conflict,
  ) async {
    final c = context.daeriColors;
    final remoteTime = formatRelativeTime(
      DateTime.fromMillisecondsSinceEpoch(conflict.remoteManifest.updatedAtMs),
    );
    final localTime = conflict.localDirtyAtMs > 0
        ? formatRelativeTime(
            DateTime.fromMillisecondsSinceEpoch(conflict.localDirtyAtMs),
          )
        : 'recently';

    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 14),
            Text(
              'resolve sync conflict',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'both this device ($localTime) and ${conflict.remoteManifest.deviceName} ($remoteTime) changed while offline. a local safety copy is saved automatically.',
              style: AppTextStyles.bodyMedium.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final res = await sync.resolveConflictKeepLocal();
                  if (mounted) {
                    DaeriToast.show(
                      context,
                      message: res.message.isNotEmpty
                          ? res.message
                          : 'uploaded this device',
                      type: res.outcome == SyncOutcome.error
                          ? DaeriToastType.error
                          : DaeriToastType.success,
                    );
                  }
                },
                child: const Text('keep this device'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final res = await sync.resolveConflictUseCloud();
                  if (mounted) {
                    DaeriToast.show(
                      context,
                      message: res.message.isNotEmpty
                          ? res.message
                          : 'restored cloud version',
                      type: res.outcome == SyncOutcome.error
                          ? DaeriToastType.error
                          : DaeriToastType.success,
                    );
                  }
                },
                child: Text(
                  'use cloud version (${conflict.remoteManifest.deviceName})',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final sync = context.watch<SyncProvider>();
    final settings = context.watch<SettingsProvider>();
    final lastSyncLabel = sync.lastSyncedAt != null
        ? 'last synced ${formatRelativeTime(sync.lastSyncedAt!)}'
        : 'not synced yet';

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'google drive sync',
                        style: AppTextStyles.titleLarge.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'private app storage · android & windows',
                        style: AppTextStyles.captionOf(context),
                      ),
                    ],
                  ),
                ),
                _SyncStateBadge(state: sync.state),
              ],
            ),
            const SizedBox(height: 14),

            // Account & action card
            DaeriCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!sync.isSignedIn) ...[
                    Text(
                      'connect your google account to keep daets, scrapbook, quest, plant, and media synced automatically.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed:
                            sync.isSyncing ? null : () => _handleSignIn(sync),
                        icon: const Icon(CupertinoIcons.cloud, size: 17),
                        label: Text(
                          sync.isSyncing
                              ? 'connecting...'
                              : 'connect google drive',
                        ),
                      ),
                    ),
                    if (!_loadingConfig) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _openOAuthConfigDialog,
                          icon: const Icon(CupertinoIcons.lock_shield, size: 16),
                          label: Text(
                            _hasOAuthConfig
                                ? 'edit google oauth config'
                                : 'configure google oauth',
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.dustyRose.withAlpha(80),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            CupertinoIcons.cloud_fill,
                            size: 18,
                            color: AppColors.roseDark,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sync.account!.email.toLowerCase(),
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '$lastSyncLabel · drive media ${sync.formattedDriveUsage}',
                                style: AppTextStyles.captionOf(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (sync.statusMessage.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        sync.statusMessage,
                        style: AppTextStyles.captionOf(context).copyWith(
                          color: sync.state == SyncState.error
                              ? AppColors.error
                              : c.textSecondary,
                        ),
                      ),
                    ],
                    if (sync.conflict != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.error,
                          ),
                          onPressed: () =>
                              _openConflictSheet(sync, sync.conflict!),
                          child: const Text('resolve conflict'),
                        ),
                      ),
                    ],
                    if (sync.totalPendingMediaCount > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: c.divider),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${sync.totalPendingMediaCount} media waiting for wi-fi',
                                style: AppTextStyles.captionOf(context),
                              ),
                            ),
                            TextButton(
                              onPressed: sync.isSyncing
                                  ? null
                                  : () => sync.syncNow(forceMedia: true),
                              child: const Text('sync now'),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                sync.isSyncing ? null : () => sync.syncNow(),
                            icon: const Icon(
                              CupertinoIcons.arrow_2_circlepath,
                              size: 16,
                            ),
                            label: Text(
                              sync.isSyncing ? 'syncing...' : 'sync now',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: sync.isSyncing
                              ? null
                              : () => _handleDisconnect(sync),
                          child: const Text('disconnect'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),
            Text(
              'sync preferences (this device)',
              style: AppTextStyles.labelLarge.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: 8),

            DaeriCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  _SyncToggleRow(
                    title: 'auto sync',
                    subtitle: 'sync automatically on launch and after edits',
                    value: settings.autoSyncEnabled,
                    onChanged: settings.setAutoSyncEnabled,
                  ),
                  Divider(color: c.divider, height: 1),
                  _SyncToggleRow(
                    title: 'media via wi-fi only',
                    subtitle:
                        'text & db sync anytime; photos and videos wait for wi-fi',
                    value: settings.syncMediaWifiOnly,
                    onChanged: settings.setSyncMediaWifiOnly,
                  ),
                  Divider(color: c.divider, height: 1),
                  _SyncToggleRow(
                    title: 'download videos on demand',
                    subtitle: 'fetch cloud videos only when you tap play',
                    value: settings.syncVideoOnDemand,
                    onChanged: settings.setSyncVideoOnDemand,
                  ),
                  Divider(color: c.divider, height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'video upload quality',
                          style: AppTextStyles.labelLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'photos & voice notes always upload at original local quality',
                          style: AppTextStyles.captionOf(context),
                        ),
                        const SizedBox(height: 10),
                        DaeriSegmentBar<SyncMediaQuality>(
                          options: const [
                            DaeriSegmentOption(
                              value: SyncMediaQuality.balanced,
                              label: 'balanced',
                            ),
                            DaeriSegmentOption(
                              value: SyncMediaQuality.original,
                              label: 'original',
                            ),
                          ],
                          selected: settings.syncMediaQuality,
                          onChanged: settings.setSyncMediaQuality,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncToggleRow extends StatelessWidget {
  const _SyncToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelLarge),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTextStyles.captionOf(context)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SyncStateBadge extends StatelessWidget {
  const _SyncStateBadge({required this.state});

  final SyncState state;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final (label, bg, fg) = switch (state) {
      SyncState.disconnected => ('off', c.surfaceAlt, c.textHint),
      SyncState.idle => (
          'synced',
          AppColors.sage.withAlpha(c.isDark ? 65 : 115),
          c.sageText,
        ),
      SyncState.syncing => (
          'syncing',
          AppColors.sky.withAlpha(c.isDark ? 65 : 115),
          c.skyText,
        ),
      SyncState.waitingForWifi => (
          'wi-fi queue',
          AppColors.study.withAlpha(c.isDark ? 65 : 130),
          c.goldText,
        ),
      SyncState.conflict => (
          'conflict',
          AppColors.error.withAlpha(45),
          AppColors.error,
        ),
      SyncState.error => (
          'error',
          AppColors.error.withAlpha(45),
          AppColors.error,
        ),
    };
    return DaeriChip(label: label, color: bg, textColor: fg);
  }
}
