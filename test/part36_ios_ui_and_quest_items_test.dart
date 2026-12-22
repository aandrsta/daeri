import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Part 36 — Daeri Quest New Items & iOS UI Controls', () {
    test('all 12 new gear templates and 4 fusion recipes are registered', () {
      const newIds = [
        'clover_crossbow',
        'cloud_halberd',
        'lunar_eclipse_glaive',
        'matcha_haori',
        'sunlit_cuirass',
        'sakura_empress_robe',
        'honey_compass',
        'cloud_pinwheel',
        'matcha_jade_seal',
        'peach_shiba',
        'star_jellyfish',
        'honey_cloud_bear',
      ];

      for (final id in newIds) {
        final tpl = findGearTemplate(id);
        expect(tpl, isNotNull, reason: 'missing template $id');
        expect(tpl!.name, tpl.name.toLowerCase());
      }

      const newFusionIds = [
        'lunar_eclipse_glaive',
        'sakura_empress_robe',
        'matcha_jade_seal',
        'honey_cloud_bear',
      ];
      for (final id in newFusionIds) {
        expect(findFusionRecipeForResult(id), isNotNull, reason: 'missing fusion $id');
      }

      expect(companionSupportFor('peach_shiba'), CompanionSupportType.crit);
      expect(companionSupportFor('star_jellyfish'), CompanionSupportType.shards);
      expect(companionSupportFor('honey_cloud_bear'), CompanionSupportType.guard);
    });

    test('new shop consumables grant hero exp and flower treats', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_star_shards': 300,
        'rpg_level': 10,
      });
      final rpg = RpgProvider(
        loadGear: () async => const [],
        insertGear: (_) async {},
        updateGear: (_) async {},
        deleteGear: (_) async {},
        hasClaim: (_) async => false,
        insertClaim: (_) async {},
      );
      await rpg.load();

      final elixirRes = await rpg.buyShopItem(ShopItemType.grandExpElixir);
      expect(elixirRes.success, isTrue);
      expect(elixirRes.expGained, 150);

      final treatsBefore = rpg.flowerTreats;
      final treatRes = await rpg.buyShopItem(ShopItemType.flowerTreatPack);
      expect(treatRes.success, isTrue);
      expect(rpg.flowerTreats, treatsBefore + 1);
    });

    testWidgets('new gear PixelSprites render cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                PixelSprite(spriteId: 'clover_crossbow', size: 24),
                PixelSprite(spriteId: 'sunlit_cuirass', size: 24),
                PixelSprite(spriteId: 'honey_compass', size: 24),
                PixelSprite(spriteId: 'peach_shiba', size: 24),
                PixelSprite(spriteId: 'grand_exp_elixir', size: 24),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(PixelSprite), findsNWidgets(5));
    });

    testWidgets('showDaeriConfirmDialog uses CupertinoAlertDialog and showDaeriDatePicker uses CupertinoDatePicker', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () => showDaeriConfirmDialog(
                      ctx,
                      title: 'confirm action',
                      message: 'proceed?',
                    ),
                    child: const Text('open confirm'),
                  ),
                  TextButton(
                    onPressed: () => showDaeriDatePicker(
                      ctx,
                      initialDate: DateTime(2026, 5, 1),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    ),
                    child: const Text('open picker'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open confirm'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('open picker'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      await tester.tap(find.text('done'));
      await tester.pumpAndSettle();
    });
  });
}
