import 'dart:io';

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/features/settings/settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_db_helper.dart';

void expectEffectiveFontFamily(String? actual, AppFont font) {
  expect(actual, font.family);
}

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
    'missing or unknown font uses Nunito and choices survive reload',
    () async {
      final settings = SettingsProvider();
      await settings.load();
      expect(settings.font, AppFont.nunito);
      expect(settings.fontWeight, AppFontWeight.bold);
      final db = await DatabaseHelper().database;
      await db.insert('settings', {'key': 'font_weight', 'value': 'invalid'});
      for (final oldFont in [
        'unknown',
        'system',
        'inter',
        'varelaRound',
        'departureMono',
        'daeriEmoji',
      ]) {
        await db.insert('settings', {
          'key': 'font_style',
          'value': oldFont,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        await settings.load();
        expect(settings.font, AppFont.nunito);
      }
      expect(settings.fontWeight, AppFontWeight.bold);
      for (final weight in AppFontWeight.values) {
        await settings.setFontWeight(weight);
        final restored = SettingsProvider();
        await restored.load();
        expect(restored.fontWeight, weight);
      }
      for (final font in AppFont.values) {
        await settings.setFont(font);
        final restored = SettingsProvider();
        await restored.load();
        expect(restored.font, font);
      }
    },
  );

  testWidgets('Dongle and Nunito use comparable space for feed text', (
    tester,
  ) async {
    for (final weight in ['Regular', 'Bold']) {
      Future<Size> measure(String family) async {
        final name = '$family-$weight';
        await tester.runAsync(() async {
          final loader = FontLoader('test-$name')
            ..addFont(rootBundle.load('assets/fonts/$name.ttf'));
          await loader.load();
        });
        final painter = TextPainter(
          text: TextSpan(
            text: 'today feels like a fresh start',
            style: TextStyle(
              fontFamily: 'test-$name',
              fontSize: AppTextStyles.daetBody.fontSize,
              fontWeight: weight == 'Bold' ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final size = painter.size;
        painter.dispose();
        return size;
      }

      final reference = await measure('Nunito');
      final dongle = await measure('Dongle');
      expect(dongle.width / reference.width, closeTo(1, 0.1));
      expect(dongle.height, closeTo(reference.height, 1));
    }
  });

  testWidgets('daet text follows the font in light and dark modes', (
    tester,
  ) async {
    for (final font in AppFont.values) {
      for (final weight in AppFontWeight.values) {
        final theme = AppTheme(font, weight);
        for (final data in [theme.lightTheme, theme.darkTheme]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: data,
              home: Scaffold(
                body: Builder(
                  builder: (context) =>
                      Text('daet', style: AppTextStyles.daetBodyOf(context)),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final text = tester.widget<RichText>(find.byType(RichText));
          expectEffectiveFontFamily(text.text.style?.fontFamily, font);
          expect(text.text.style?.fontFamilyFallback, contains('DaeriEmoji'));
          expect(text.text.style?.fontWeight, weight.value);
          expect(text.text.style?.fontFamilyFallback, contains('Nunito'));
        }
      }
    }
  });

  testWidgets('appearance switches the active font immediately', (
    tester,
  ) async {
    expect(AppFont.values.map((font) => font.displayLabel), [
      'nunito',
      'quicksand',
      'fredoka',
      'mali',
      'gaegu',
      'baloo 2',
      'patrick hand',
      'shantell sans',
      'dongle',
      'short stack',
    ]);
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: Consumer<SettingsProvider>(
          builder: (_, prefs, _) => MaterialApp(
            theme: AppTheme(prefs.font, prefs.fontWeight).lightTheme,
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final font in AppFont.values) {
      final option = find.text(font.displayLabel);
      await tester.ensureVisible(option);
      await tester.runAsync(() async {
        await tester.tap(option);
        await (await DatabaseHelper().database).query('settings');
      });
      await tester.pumpAndSettle();
      expect(settings.font, font);
      final label = tester.element(find.text('font style'));
      expectEffectiveFontFamily(
        DefaultTextStyle.of(label).style.fontFamily,
        font,
      );
    }
    for (final weight in AppFontWeight.values) {
      final option = find.text(weight.name);
      await tester.ensureVisible(option);
      await tester.runAsync(() async {
        await tester.tap(option);
        await (await DatabaseHelper().database).query('settings');
      });
      await tester.pumpAndSettle();
      expect(settings.fontWeight, weight);
      final preview = tester.widget<Text>(
        find.text('today feels like a fresh start'),
      );
      expect(preview.style?.fontWeight, weight.value);
      expectEffectiveFontFamily(preview.style?.fontFamily, settings.font);
    }
  });
}
