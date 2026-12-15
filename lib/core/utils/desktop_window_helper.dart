import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'platform_helper.dart';

/// Configures desktop window sizing, title, custom title bar, and persisted
/// window bounds using `window_manager` 0.7+'s native API.
class DesktopWindowHelper {
  DesktopWindowHelper._();

  static const _kWidthKey = 'desktop_window_width';
  static const _kHeightKey = 'desktop_window_height';

  static const Size _defaultSize = Size(1120, 780);
  static const Size _minSize = Size(460, 640);

  static final ValueNotifier<bool> customTitleBarNotifier =
      ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isMaximizedNotifier =
      ValueNotifier<bool>(false);

  static ListenerId? _listenerId;
  static bool _initialized = false;

  static bool get hasCustomTitleBar => customTitleBarNotifier.value;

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

      try {
        window.titleBarStyle = TitleBarStyle.hidden;
        customTitleBarNotifier.value = true;
      } catch (_) {
        customTitleBarNotifier.value = false;
      }

      isMaximizedNotifier.value = window.isMaximized;

      _listenerId ??= WindowManager.instance.addListener((event) {
        if (event is WindowResizedEvent) {
          _persistSize(event.newSize.toSize());
          _syncMaximizedState();
        } else if (event is WindowMaximizedEvent) {
          isMaximizedNotifier.value = true;
        } else if (event is WindowRestoredEvent) {
          _syncMaximizedState();
        }
      });
    } catch (_) {}
  }

  static void startDragging() {
    try {
      _resolveMainWindow()?.startDragging();
    } catch (_) {}
  }

  static void minimize() {
    try {
      _resolveMainWindow()?.minimize();
    } catch (_) {}
  }

  static void toggleMaximize() {
    try {
      final window = _resolveMainWindow();
      if (window == null) return;
      if (window.isMaximized) {
        window.unmaximize();
        isMaximizedNotifier.value = false;
      } else {
        window.maximize();
        isMaximizedNotifier.value = true;
      }
    } catch (_) {}
  }

  static void close() {
    try {
      _resolveMainWindow()?.close();
    } catch (_) {}
  }

  static void _syncMaximizedState() {
    try {
      final window = _resolveMainWindow();
      if (window != null) {
        isMaximizedNotifier.value = window.isMaximized;
      }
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
