import 'dart:ui';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'platform_helper.dart';

/// Configures desktop window sizing, title, and persisted window bounds
/// using `window_manager` 0.7+'s native API.
class DesktopWindowHelper {
  DesktopWindowHelper._();

  static const _kWidthKey = 'desktop_window_width';
  static const _kHeightKey = 'desktop_window_height';

  static const Size _defaultSize = Size(1120, 780);
  static const Size _minSize = Size(460, 640);

  static ListenerId? _listenerId;
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || !PlatformHelper.isDesktop) return;
    try {
      final window = _resolveMainWindow();
      if (window == null) return;
      _initialized = true;

      final prefs = await SharedPreferences.getInstance();
      final savedW = prefs.getDouble(_kWidthKey);
      final savedH = prefs.getDouble(_kHeightKey);
      final initialSize = (savedW != null &&
              savedH != null &&
              savedW >= _minSize.width &&
              savedH >= _minSize.height)
          ? Size(savedW, savedH)
          : _defaultSize;

      window.title = 'daeri';
      window.minimumSize = _minSize.toNative();
      window.setSize(initialSize.toNative(), false);
      window.center();

      _listenerId ??= WindowManager.instance.addListener((event) {
        if (event is WindowResizedEvent) {
          _persistSize(event.newSize.toSize());
        }
      });
    } catch (_) {}
  }

  static Window? _resolveMainWindow() {
    final current = WindowManager.instance.getCurrent();
    if (current != null) return current;
    final all = WindowManager.instance.getAll();
    return all.isNotEmpty ? all.first : null;
  }

  static Future<void> _persistSize(Size size) async {
    try {
      if (size.width < _minSize.width || size.height < _minSize.height) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kWidthKey, size.width);
      await prefs.setDouble(_kHeightKey, size.height);
    } catch (_) {}
  }
}
