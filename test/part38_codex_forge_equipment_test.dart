import 'dart:math';

import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/quest/fusion_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Roll implements Random {
  int rarity = 0;
  int? position;

  @override
  int nextInt(int max) => max == 1000 ? rarity : (position ?? max - 1) % max;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.0;
}

Future<RpgProvider> _load({
  List<RpgGear> gear = const [],
  _Roll? roll,
  HeroJob? job,
}) async {
  SharedPreferences.setMockInitialValues({
    'rpg_star_shards': 5000,
    'rpg_star_prisms': 5,
    'rpg_level': 12,
    if (job != null) 'rpg_hero_job': job.name,
  });
  final rpg = RpgProvider(
    random: roll ?? _Roll(),
    loadGear: () async => gear,
    insertGear: (_) async {},
    updateGear: (_) async {},
    deleteGear: (_) async {},
    hasClaim: (_) async => false,
    insertClaim: (_) async {},
  );
  await rpg.load();
  return rpg;
}

RpgGear _piece(GearTemplate t, int copy) => RpgGear(
  id: '${t.templateId}-$copy',
  templateId: t.templateId,
  name: t.name,
  slot: t.slot,
  rarity: t.dropRarity!,
  atk: t.baseAtk,
  hp: t.baseHp,
  def: t.baseDef,
  crit: t.baseCrit,
  obtainedAt: DateTime(2026),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('88 new gear IDs, sets, unique sprites and companion effects', () {
    expect(
      kGearTemplates.map((t) => t.templateId).toSet(),
      hasLength(kGearTemplates.length),
    );
    expect(kCollectionGear, hasLength(88));
    final sprites = <String>{};
    for (final slot in GearSlot.values) {
      final items = kCollectionGear.where((t) => t.slot == slot);
      for (final rarity in GearRarity.values) {
        expect(
          items.where((t) => t.canRollAt(rarity)),
          hasLength(rarity == GearRarity.legendary ? 2 : 5),
        );
      }
    }
    for (final t in kCollectionGear) {
      expect(findGearTemplate(t.templateId), same(t));
      expect(findGearSet(t.setId!), isNotNull);
      expect(t.name, t.name.toLowerCase());
      expect(t.lore, isNotEmpty);
      expect(obtainHintForGear(t), contains(t.dropRarity!.label));
      final grid = PixelSprite.gridFor(t.templateId)!;
      expect(grid, hasLength(12));
      expect(grid.every((row) => row.length == 12), isTrue);
      expect(sprites.add(grid.join()), isTrue, reason: t.templateId);
      if (t.slot == GearSlot.companion) {
        expect(
          companionQuoteFor(t.templateId),
          isNot('cheering for you every day!'),
        );
      }
    }
    final pets = kCollectionGear.where((t) => t.slot == GearSlot.companion);
    expect(
      pets.map((t) => companionSupportFor(t.templateId)).toSet(),
      containsAll(CompanionSupportType.values),
    );
    expect(findGearTemplate('matcha_wand')!.dropRarity, isNull);
  });

  test(
    'all 88 templates are reachable at their intended task rarity',
    () async {
      final roll = _Roll();
      final rpg = await _load(roll: roll);
      for (final t in kCollectionGear) {
        final rarity = t.dropRarity!;
        final pool = kNormalGearTemplates
            .where((item) => item.canRollAt(rarity))
            .toList();
        roll.rarity = [0, 640, 870, 960, 992][rarity.index];
        roll.position = pool.indexOf(t);
        final result = await rpg.claimTaskReward('roll-${t.templateId}');
        final gear = result.droppedGear!;
        expect(gear.templateId, t.templateId);
        expect(gear.rarity, rarity);
        expect(gear.perk != null, gear.canHavePerk);
        expect(RpgGear.fromMap(gear.toMap()).templateId, t.templateId);
      }
    },
  );

  test('slot crates and job reforge preserve both slot and rarity', () async {
    final roll = _Roll()..rarity = 999;
    final rpg = await _load(roll: roll);
    for (final entry in {
      ShopItemType.weaponCrate: GearSlot.weapon,
      ShopItemType.armorCrate: GearSlot.armor,
      ShopItemType.charmCrate: GearSlot.charm,
      ShopItemType.companionCrate: GearSlot.companion,
    }.entries) {
      final gear = (await rpg.buyShopItem(entry.key)).droppedGear!;
      expect(gear.slot, entry.value);
      expect(gear.rarity, GearRarity.legendary);
      expect(findGearTemplate(gear.templateId)!.dropRarity, gear.rarity);
    }
    final blade = _piece(findGearTemplate('bud_saber')!, 0);
    final forge = await _load(gear: [blade], job: HeroJob.starlightMage);
    final result = (await forge.reforgeGearForJob(blade.id)).resultGear!;
    expect(result.slot, blade.slot);
    expect(result.rarity, blade.rarity);
    expect(result.isCompatibleWith(forge.heroJob), isTrue);
    expect(
      findGearTemplate(result.templateId)!.canRollAt(result.rarity),
      isTrue,
    );
  });

  test(
    'Codex uses best rarity, then name, with undiscovered gear last',
    () async {
      final codex = CodexProvider(upsertDiscovery: (_) async {});
      Future<bool> record(String id, String rarity, {bool pet = false}) =>
          codex.recordDiscovery(
            type: pet ? CodexEntryType.companion : CodexEntryType.gear,
            entryId: id,
            rarity: rarity,
          );
      await record('matcha_wand', 'rare');
      await record('sakura_katana', 'epic');
      await record('cloud_cloak', 'epic');
      await record('mint_kitten', 'common', pet: true);
      await record('celestial_lynx', 'legendary', pet: true);
      expect(codex.gearByRarity().take(3).map((t) => t.templateId), [
        'cloud_cloak',
        'sakura_katana',
        'matcha_wand',
      ]);
      await record('matcha_wand', 'legendary');
      await record('matcha_wand', 'common');
      expect(codex.gearByRarity().first.templateId, 'matcha_wand');
      expect(
        codex.gearByRarity(companions: true).take(2).map((t) => t.templateId),
        ['celestial_lynx', 'mint_kitten'],
      );
      final ranks = CodexProvider.plantsByRarity
          .map((p) => p.rarity.index)
          .toList();
      expect(ranks, [...ranks]..sort((a, b) => b.compareTo(a)));
      expect(kFlowerCatalog.first.rarity, FlowerRarity.common);
    },
  );

  testWidgets('all 22 new outfits render on the hero', (tester) async {
    final pieces = {
      for (final slot in GearSlot.values)
        slot: kCollectionGear.where((t) => t.slot == slot).toList(),
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (var i = 0; i < 22; i++)
                DynamicHeroPixelSprite(
                  equippedBySlot: {
                    for (final e in pieces.entries)
                      e.key: _piece(e.value[i], 0),
                  },
                ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(DynamicHeroPixelSprite), findsNWidgets(22));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'forge expands independently, keeps row actions and collapses after merge',
    (tester) async {
      final templates = kCollectionGear
          .where((t) => t.dropRarity == GearRarity.epic)
          .take(6);
      final rpg = await _load(
        job: HeroJob.petalBlade,
        gear: [
          for (final t in templates) ...[_piece(t, 0), _piece(t, 1)],
        ],
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: rpg,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(
              body: SingleChildScrollView(child: ForgeLabPanel()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> press(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      final merges = find.textContaining('merge (');
      final rerolls = find.textContaining('reroll (35)');
      final more = find.text('more');
      expect(merges, findsNWidgets(5));
      expect(rerolls, findsNWidgets(5));
      expect(find.text('reforge'), findsNWidgets(5));
      expect(more, findsNWidgets(4));
      await press(more.first);
      expect(merges, findsNWidgets(6));
      expect(rerolls, findsNWidgets(5));
      await press(more.first);
      expect(find.text('less'), findsNWidgets(2));
      await press(find.text('less').last);
      expect(merges, findsNWidgets(6));
      await press(merges.last);
      expect(
        find.textContaining('merge ${templates.last.name}?'),
        findsOneWidget,
      );
      await tester.tap(find.text('cancel'));
      await tester.pumpAndSettle();
      final group = rpg.mergeableGroups.last;
      await rpg.mergeDuplicateGear(
        mainGearId: group.main.id,
        sacrificeGearId: group.dupes.first.id,
      );
      await tester.pumpAndSettle();
      expect(merges, findsNWidgets(5));
      expect(find.text('less'), findsNothing);
      expect(more, findsNWidgets(3));
      await press(more.at(1));
      expect(rerolls, findsNWidgets(11));
      await press(find.text('less'));
      expect(rerolls, findsNWidgets(5));
    },
  );
}
