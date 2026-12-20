import 'dart:io';

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/features/settings/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  setUpAll(() async {
    initTestDatabase();
    temp = await Directory.systemTemp.createTemp('daeri_font_');
    await databaseFactory.setDatabasesPath(temp.path);
  });
  tearDownAll(() async {
    await (await DatabaseHelper().database).close();
    await temp.delete(recursive: true);
  });

  test(
    'missing or unknown font uses Inter and choices survive reload',
    () async {
      final settings = SettingsProvider();
      await settings.load();
      expect(settings.font, AppFont.nunito);
      final db = await DatabaseHelper().database;
      await db.insert('settings', {'key': 'font_style', 'value': 'unknown'});
      await settings.load();
      expect(settings.font, AppFont.nunito);
      for (final font in [
        AppFont.nunito,
        AppFont.patrickHand,
        AppFont.gloriaHallelujah,
        AppFont.schoolbell,
        AppFont.playpen,
        AppFont.itim,
      ]) {
        await settings.setFont(font);
        final restored = SettingsProvider();
        await restored.load();
        expect(restored.font, font);
      }
    },
  );

  testWidgets('daet text follows the font in light and dark modes', (
    tester,
  ) async {
    for (final font in AppFont.values) {
      final theme = AppTheme(font);
      for (final data in [theme.lightTheme, theme.darkTheme]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: data,
            home: const Scaffold(
              body: Text('daet', style: AppTextStyles.daetBody),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final text = tester.widget<RichText>(find.byType(RichText));
        expect(text.text.style?.fontFamily, font.family);
        expect(text.text.style?.fontFamilyFallback, contains('DaeriEmoji'));
        expect(text.text.style?.fontWeight, FontWeight.w700);
      }
    }
  });

  testWidgets('appearance switches the active font immediately', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: Consumer<SettingsProvider>(
          builder: (_, prefs, _) => MaterialApp(
            theme: AppTheme(prefs.font).lightTheme,
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final font in [
      AppFont.nunito,
      AppFont.patrickHand,
      AppFont.gloriaHallelujah,
      AppFont.schoolbell,
      AppFont.playpen,
      AppFont.itim,
    ]) {
      final option = find.text(font.displayLabel);
      await tester.ensureVisible(option);
      await tester.runAsync(() async {
        await tester.tap(option);
        await (await DatabaseHelper().database).query('settings');
      });
      await tester.pumpAndSettle();
      expect(settings.font, font);
      final label = tester.element(find.text('font style'));
      expect(DefaultTextStyle.of(label).style.fontFamily, font.family);
    }
  });
}
