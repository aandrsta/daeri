import 'dart:math' as math;

import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/features/plant/plant_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRandom implements math.Random {
  _FakeRandom(this._values);

  final List<int> _values;
  int _index = 0;

  @override
  int nextInt(int max) {
    final val = _values[_index % _values.length];
    _index++;
    return val % max;
  }

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() => nextInt(100) / 100.0;
}

class _FakeJournalProvider extends JournalProvider {
  @override
  List<EntryModel> get entries => const [];
}

class _FakeHabitProvider extends HabitProvider {
  @override
  List<HabitModel> get habits => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HarvestedPlant & FlowerCatalog', () {
    test('catalog includes all 9 species and HarvestedPlant round-trips', () {
      expect(kFlowerCatalog.length, 9);
      final now = DateTime(2026, 12, 4, 8, 30);
      final record = HarvestedPlant(
        id: 'hp1',
        speciesId: 'moonlight_orchid',
        rarity: FlowerRarity.secret,
        watersUsed: 21,
        streakAtHarvest: 7,
        harvestedAt: now,
      );
      final map = record.toMap();
      final restored = HarvestedPlant.fromMap(map);
      expect(restored.speciesId, 'moonlight_orchid');
      expect(restored.rarity, FlowerRarity.secret);
      expect(restored.watersUsed, 21);
      expect(restored.streakAtHarvest, 7);
      expect(restored.species.name, 'moonlight orchid');
    });
  });

  group('PlantProvider stages, watering & fertilizer', () {
    test('stage progression and SVG assets follow waterPoints', () async {
      SharedPreferences.setMockInitialValues({'plant_water_points': 0});
      final store = <HarvestedPlant>[];
      final plant = PlantProvider(
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      expect(plant.stage, PlantStage.seedling);
      expect(plant.currentSvgAsset, kPotSeedlingSvg);

      SharedPreferences.setMockInitialValues({'plant_water_points': 3});
      await plant.load();
      expect(plant.stage, PlantStage.sprout);
      expect(plant.currentSvgAsset, kPotSproutSvg);

      SharedPreferences.setMockInitialValues({'plant_water_points': 9});
      await plant.load();
      expect(plant.stage, PlantStage.growing);
      expect(plant.currentSvgAsset, kPotGrowingSvg);

      SharedPreferences.setMockInitialValues({
        'plant_water_points': 15,
        'plant_current_species_id': 'lavender_mist',
      });
      await plant.load();
      expect(plant.stage, PlantStage.blooming);
      expect(plant.canHarvest, isFalse);
      expect(
        plant.currentSvgAsset,
        'assets/images/plants/lavender_mist.svg',
      );

      SharedPreferences.setMockInitialValues({
        'plant_water_points': 21,
        'plant_current_species_id': 'lavender_mist',
      });
      await plant.load();
      expect(plant.stage, PlantStage.thriving);
      expect(plant.canHarvest, isTrue);
    });

    test('watering awards +1 fertilizer ticket every 10th all-time water', () async {
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 9,
        'plant_total_waters_all_time': 9,
        'plant_fertilizer_tickets': 0,
      });
      final store = <HarvestedPlant>[];
      final plant = PlantProvider(
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      final result = await plant.waterPlantWithResult();
      expect(result.watered, isTrue);
      expect(result.earnedFertilizer, isTrue);
      expect(plant.waterPoints, 10);
      expect(plant.totalWatersAllTime, 10);
      expect(plant.fertilizerTickets, 1);

      final boosted = await plant.useFertilizerToBoost();
      expect(boosted, isTrue);
      expect(plant.waterPoints, 13);
      expect(plant.fertilizerTickets, 0);
    });
  });

  group('PlantProvider harvest & gacha pity', () {
    test('harvest records plant, resets waterPoints, preserves streak & totals', () async {
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 21,
        'plant_total_waters_all_time': 21,
        'plant_streak': 5,
        'plant_best_streak': 5,
        'plant_current_species_id': 'sakura_blossom',
      });
      final store = <HarvestedPlant>[];
      // roll 85 -> Epic (golden_sunflower / velvet_rose), index 0 -> golden_sunflower
      final plant = PlantProvider(
        random: _FakeRandom([85, 0]),
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      final result = await plant.harvestPlant();
      expect(result, isNotNull);
      expect(result!.harvestedSpecies.id, 'sakura_blossom');
      expect(result.isFirstHarvestOfSpecies, isTrue);
      expect(result.nextSpecies.rarity, FlowerRarity.epic);

      expect(store.length, 1);
      expect(plant.waterPoints, 0);
      expect(plant.totalHarvests, 1);
      expect(plant.totalWatersAllTime, 21);
      expect(plant.streak, 5);
      expect(plant.unlockedSpeciesCount, 1);
      expect(plant.isSpeciesUnlocked('sakura_blossom'), isTrue);
    });

    test('pity guarantees Rare+ on 3rd pull after 2 Commons, and Epic/Secret on 5th', () async {
      final store = <HarvestedPlant>[];
      // Always returns 0 so non-pity rolls would always pick Common (roll 0 < 50).
      final fakeRandom = _FakeRandom([0]);

      SharedPreferences.setMockInitialValues({
        'plant_water_points': 21,
        'plant_current_species_id': 'sakura_blossom',
      });
      final plant = PlantProvider(
        random: fakeRandom,
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      // Pull 1: Common (pity=1, epicPity=1)
      final h1 = await plant.harvestPlant();
      expect(h1!.nextSpecies.rarity, FlowerRarity.common);
      expect(plant.gachaPity, 1);
      expect(plant.gachaEpicPity, 1);

      // Pull 2: Common (pity=2, epicPity=2)
      await plant.grantFertilizerTickets(3);
      final r2 = await plant.rerollSeedWithFertilizer();
      expect(r2!.newSpecies.rarity, FlowerRarity.common);
      expect(plant.gachaPity, 2);
      expect(plant.gachaEpicPity, 2);

      // Pull 3 (pity >= 2): guaranteed Rare+ (roll 0 < 30 -> Rare), rare pity resets, epicPity=3
      final r3 = await plant.rerollSeedWithFertilizer();
      expect(r3!.newSpecies.rarity, FlowerRarity.rare);
      expect(plant.gachaPity, 0);
      expect(plant.gachaEpicPity, 3);

      // Pull 4: Common (pity=1, epicPity=4)
      final r4 = await plant.rerollSeedWithFertilizer();
      expect(r4!.newSpecies.rarity, FlowerRarity.common);
      expect(plant.gachaPity, 1);
      expect(plant.gachaEpicPity, 4);

      // Pull 5 (epicPity >= 4): guaranteed Epic/Secret (roll 0 < 15 -> Epic), both reset!
      await plant.grantFertilizerTickets(1);
      final r5 = await plant.rerollSeedWithFertilizer();
      expect(
        r5!.newSpecies.rarity == FlowerRarity.epic ||
            r5.newSpecies.rarity == FlowerRarity.secret,
        isTrue,
      );
      expect(plant.gachaPity, 0);
      expect(plant.gachaEpicPity, 0);
    });
  });

  group('PlantScreen widget', () {
    testWidgets('shows SVG plant, harvest button when thriving, and herbarium', (
      tester,
    ) async {
      final now = DateTime(2026, 12, 4);
      final store = <HarvestedPlant>[
        HarvestedPlant(
          id: 'h1',
          speciesId: 'sakura_blossom',
          rarity: FlowerRarity.common,
          watersUsed: 21,
          streakAtHarvest: 4,
          harvestedAt: now,
        ),
      ];
      SharedPreferences.setMockInitialValues({
        'plant_water_points': 21,
        'plant_total_waters_all_time': 42,
        'plant_total_harvests': 1,
        'plant_current_species_id': 'sunny_daisy',
      });

      final plant = PlantProvider(
        random: _FakeRandom([85, 0]),
        loadHarvests: () async => store,
        insertHarvest: (r) async => store.add(r),
      );
      await plant.load();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<PlantProvider>.value(value: plant),
            ChangeNotifierProvider<JournalProvider>.value(
              value: _FakeJournalProvider(),
            ),
            ChangeNotifierProvider<HabitProvider>.value(
              value: _FakeHabitProvider(),
            ),
          ],
          child: const MaterialApp(home: PlantScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SvgPicture), findsWidgets);
      expect(find.text('harvest flower 🌸'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('herbarium · 1/9 species'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('herbarium · 1/9 species'), findsOneWidget);
      expect(find.text('sakura blossom'), findsOneWidget);
      expect(find.text('???'), findsWidgets);

      // Scroll back to top and tap harvest to verify Gacha Seed Reveal modal appears
      await tester.scrollUntilVisible(
        find.text('harvest flower 🌸'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('harvest flower 🌸'));
      await tester.pumpAndSettle();

      expect(find.text('your next seed'), findsOneWidget);
      expect(find.text('plant this seed 🌱'), findsOneWidget);
      expect(find.text('new discovery! ✨'), findsOneWidget);
    });
  });
}
