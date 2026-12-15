import 'package:daeri/core/database/db_platform_init.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/utils/platform_helper.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/features/settings/app_lock_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  group('Desktop Phase 1 — UpdateChecker Windows asset selection', () {
    test('prefers .exe installer over windows .zip and ignores .apk', () {
      final assets = [
        {
          'name': 'daeri-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/daeri.apk',
        },
        {
          'name': 'daeri-v5.9.0-windows-x64.zip',
          'browser_download_url': 'https://example.com/daeri-win.zip',
        },
        {
          'name': 'daeri-v5.9.0-windows-setup.exe',
          'browser_download_url': 'https://example.com/daeri-setup.exe',
        },
      ];
      expect(
        UpdateChecker.findBestWindowsAssetUrl(assets),
        'https://example.com/daeri-setup.exe',
      );
    });

    test('falls back to windows .zip when .exe is absent', () {
      final assets = [
        {
          'name': 'daeri-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/daeri.apk',
        },
        {
          'name': 'daeri-v5.9.0-windows-x64.zip',
          'browser_download_url': 'https://example.com/daeri-win.zip',
        },
      ];
      expect(
        UpdateChecker.findBestWindowsAssetUrl(assets),
        'https://example.com/daeri-win.zip',
      );
    });

    test('returns null when only APK assets exist', () {
      final assets = [
        {
          'name': 'daeri-universal.apk',
          'browser_download_url': 'https://example.com/daeri.apk',
        },
      ];
      expect(UpdateChecker.findBestWindowsAssetUrl(assets), isNull);
    });

    test('resolves portable vs flat Windows self-update targets cleanly', () {
      final portable = UpdateChecker.resolveWindowsUpdateTarget(
        r'C:\Users\kano\Apps\daeri\bin\daeri.exe',
        fileExists: (p) =>
            p.toLowerCase() == r'c:\users\kano\apps\daeri\daeri.exe',
      );
      expect(portable, isNotNull);
      expect(portable!.isPortableLayout, isTrue);
      expect(portable.targetDir, r'C:\Users\kano\Apps\daeri');
      expect(portable.relaunchExe, r'C:\Users\kano\Apps\daeri\daeri.exe');

      final flat = UpdateChecker.resolveWindowsUpdateTarget(
        r'C:\Users\kano\Apps\daeri\daeri.exe',
        fileExists: (_) => false,
      );
      expect(flat, isNotNull);
      expect(flat!.isPortableLayout, isFalse);
      expect(flat.targetDir, r'C:\Users\kano\Apps\daeri');

      final devDebug = UpdateChecker.resolveWindowsUpdateTarget(
        r'C:\dev\daeri\build\windows\x64\runner\Debug\daeri.exe',
      );
      expect(devDebug, isNull);
    });
  });

  group('Desktop Phase 1 — SQLite FFI initialization', () {
    test('initDatabaseForPlatform enables in-memory SQLite on desktop', () async {
      initDatabaseForPlatform();
      if (!PlatformHelper.isDesktop) return;

      final db = await openDatabase(inMemoryDatabasePath);
      await db.execute('CREATE TABLE ping (id INTEGER PRIMARY KEY, val TEXT)');
      await db.insert('ping', {'id': 1, 'val': 'ok'});
      final rows = await db.query('ping');
      await db.close();

      expect(rows.length, 1);
      expect(rows.first['val'], 'ok');
    });
  });

  group('Desktop Phase 1 — AppLockScreen keyboard input', () {
    testWidgets('supports numeric keyboard digits and backspace in setup mode',
        (tester) async {
      String? createdPin;
      final settings = SettingsProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: settings,
          child: MaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  createdPin = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => const AppLockScreen(isSetupMode: true),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Type 1, 2, 9, Backspace, 3, 4 -> first PIN = 1234
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.pumpAndSettle();

      expect(find.text('confirm your pin'), findsOneWidget);

      // Confirm 1234
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await tester.pumpAndSettle();

      expect(createdPin, '1234');
    });
  });
}
