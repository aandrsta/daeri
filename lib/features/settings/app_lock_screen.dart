import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';

/// Fullscreen pastel PIN & Biometric lock screen.
/// When [isSetupMode] is true, returns the chosen 4-digit PIN via Navigator.pop.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    super.key,
    this.isSetupMode = false,
    this.onUnlocked,
  });

  final bool isSetupMode;
  final VoidCallback? onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final _auth = LocalAuthentication();
  final _focusNode = FocusNode();
  String _entered = '';
  String? _firstPin; // used during setup confirmation
  String _error = '';

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _onBackspace();
      return;
    }
    final char = event.character;
    if (char != null && char.length == 1 && char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57) {
      _onDigit(char);
    }
  }

  @override
  void initState() {
    super.initState();
    if (!widget.isSetupMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final settings = context.read<SettingsProvider>();
        if (settings.biometricEnabled) {
          _tryBiometric();
        }
      });
    }
  }

  Future<void> _tryBiometric() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return;
      final ok = await _auth.authenticate(
        localizedReason: 'unlock your daeri diary',
      );
      if (ok && mounted) {
        widget.onUnlocked?.call();
      }
    } catch (_) {}
  }

  void _onDigit(String d) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += d;
      _error = '';
    });
    if (_entered.length == 4) {
      _handleComplete();
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = '';
    });
  }

  void _handleComplete() {
    if (widget.isSetupMode) {
      if (_firstPin == null) {
        setState(() {
          _firstPin = _entered;
          _entered = '';
        });
      } else if (_entered == _firstPin) {
        Navigator.of(context).pop(_entered);
      } else {
        setState(() {
          _error = 'pins do not match, try again';
          _firstPin = null;
          _entered = '';
        });
      }
      return;
    }

    final settings = context.read<SettingsProvider>();
    if (settings.verifyPin(_entered)) {
      widget.onUnlocked?.call();
    } else {
      setState(() {
        _error = 'incorrect pin';
        _entered = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final title = widget.isSetupMode
        ? (_firstPin == null ? 'create 4-digit pin' : 'confirm your pin')
        : 'welcome back';
    final subtitle = widget.isSetupMode
        ? 'keeps your diary and cycle logs private'
        : 'enter your pin to open daeri';

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
      appBar: widget.isSetupMode
          ? AppBar(
              leading: IconButton(
                icon: const Icon(CupertinoIcons.xmark),
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: const Text('app lock'),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.dustyRose.withAlpha(90),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      CupertinoIcons.lock_fill,
                      size: 28,
                      color: AppColors.roseDark,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.caption),
                const SizedBox(height: 24),

                // 4 PIN dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    final filled = i < _entered.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: filled
                            ? AppColors.roseDark
                            : AppColors.dustyRose.withAlpha(80),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 18,
                  child: Text(
                    _error,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Keypad
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: row
                          .map((d) => _PinKey(label: d, onTap: () => _onDigit(d)))
                          .toList(),
                    ),
                  ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!widget.isSetupMode && settings.biometricEnabled)
                      _PinIconKey(
                        icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                        onTap: _tryBiometric,
                      )
                    else
                      const SizedBox(width: 84),
                    _PinKey(label: '0', onTap: () => _onDigit('0')),
                    _PinIconKey(
                      icon: CupertinoIcons.delete_left,
                      onTap: _onBackspace,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Material(
        color: Theme.of(context).cardTheme.color ?? AppColors.cardBg,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 64,
            height: 64,
            child: Center(
              child: Text(
                label,
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinIconKey extends StatelessWidget {
  const _PinIconKey({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 64,
          height: 64,
          child: Center(
            child: Icon(icon, size: 22, color: context.daeriColors.textSecondary),
          ),
        ),
      ),
    );
  }
}
