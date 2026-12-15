import 'dart:math' as math;

import 'package:daeri/core/database/database_helper.dart';
import 'package:daeri/core/models/models.dart';
import 'package:daeri/core/providers/providers.dart';
import 'package:daeri/core/theme/theme.dart';
import 'package:daeri/core/utils/update_checker.dart';
import 'package:daeri/core/widgets/widgets.dart';
import 'package:daeri/features/codex/codex_screen.dart';
import 'package:daeri/features/home/day_recap_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class _SeqRandom implements math.Random {
  _SeqRandom({this.ints = const [0], this.doubles = const [0.5]});

  final List<int> ints;
  final List<double> doubles;
  int _i = 0;
  int _d = 0;

  @override
  bool nextBool() => nextInt(2) == 0;

  @override
  double nextDouble() {
    final val = doubles[_d % doubles.length];
    _d++;
    return val;
  }

  @override
  int nextInt(int max) {
    final val = ints[_i % ints.length];
    _i++;
    return max <= 0 ? 0 : val % max;
  }
}

class _FakeV16Db extends Fake implements Database {
  final List<String> executedSql = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedSql.add(sql);
  }

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async {
    if (sql.contains('PRAGMA table_info(rpg_gear)')) {
      return [
        {'name': 'id'},
        {'name': 'template_id'},
        {'name': 'rating'},
      ];
    }
    return const [];
  }
}

RpgProvider _makeRpg({
  required List<RpgGear> store,
  math.Random? random,
  DateTime Function()? clock,
}) {
  return RpgProvider(
    random: random ?? _SeqRandom(ints: [0, 1, 2, 3], doubles: [0.5]),
    clock: clock ?? () => DateTime(2026, 12, 9, 12, 0),
    loadGear: () async => List<RpgGear>.from(store),
    insertGear: (g) async => store.add(g),
    updateGear: (g) async {
      final i = store.indexWhere((x) => x.id == g.id);
      if (i >= 0) store[i] = g;
    },
    deleteGear: (id) async => store.removeWhere((x) => x.id == id),
    hasClaim: (_) async => false,
    insertClaim: (_) async {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(
    'Part 17 — DB v16 Migration, Scrapbook Replies & Compact Health Tag Filter',
    () {
      test(
        'runV16Migration creates daet_album_replies and adds rpg_gear.perk_id',
        () async {
          final fakeDb = _FakeV16Db();
          await DatabaseHelper.runV16Migration(fakeDb);
          expect(
            fakeDb.executedSql.any((s) => s.contains('daet_album_replies')),
            isTrue,
          );
          expect(
            fakeDb.executedSql.any(
              (s) => s.contains('ADD COLUMN perk_id TEXT'),
            ),
            isTrue,
          );
        },
      );

      test('JournalProvider mixes daets and replies chronologically in Scrapbook albums', () async {
        final e1 = EntryModel(
          id: 'e1',
          body: 'morning train',
          createdAt: DateTime(2026, 12, 1, 8, 0),
          updatedAt: DateTime(2026, 12, 1, 8, 0),
        );
        final r1 = EntryReply(
          id: 'r1',
          entryId: 'e1',
          body: 'forgot my umbrella lol',
          createdAt: DateTime(2026, 12, 1, 8, 30),
        );
        final e2 = EntryModel(
          id: 'e2',
          body: 'arrived safely',
          createdAt: DateTime(2026, 12, 1, 10, 0),
          updatedAt: DateTime(2026, 12, 1, 10, 0),
        );
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [e2, e1],
          initialReplies: {
            'e1': [r1],
          },
        );

        final album = await journal.createAlbum(title: 'december trip');
        expect(album, isNotNull);
        await journal.addEntryToAlbum(album!.id, e2.id);
        await journal.addReplyToAlbum(album.id, r1.id);
        await journal.addEntryToAlbum(album.id, e1.id);

        final items = journal.itemsForAlbum(album.id);
        expect(items.length, 3);
        expect(items[0].id, 'e1');
        expect(items[0].isReply, isFalse);
        expect(items[1].id, 'r1');
        expect(items[1].isReply, isTrue);
        expect(items[1].parentEntryId, 'e1');
        expect(items[2].id, 'e2');
        expect(journal.isReplyInAlbum(album.id, 'r1'), isTrue);

        await journal.removeReplyFromAlbum(album.id, 'r1');
        expect(journal.itemsForAlbum(album.id).length, 2);
        expect(journal.isReplyInAlbum(album.id, 'r1'), isFalse);
      });

      testWidgets(
        'HealthTagFilterPill renders compact tag dropdown and selects/resets tags',
        (tester) async {
          String? selected;
          final tags = [
            HealthTag(
              id: 't1',
              name: 'study',
              color: AppColors.lavender.toARGB32(),
              createdAt: DateTime(2026, 12, 1),
            ),
            HealthTag(
              id: 't2',
              name: 'health',
              color: AppColors.sage.toARGB32(),
              createdAt: DateTime(2026, 12, 1),
            ),
          ];

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) => Center(
                    child: HealthTagFilterPill(
                      tags: tags,
                      selectedTagId: selected,
                      onChanged: (v) => setState(() => selected = v),
                    ),
                  ),
                ),
              ),
            ),
          );

          expect(find.text('tag: all'), findsOneWidget);
          await tester.tap(find.text('tag: all'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('#study'));
          await tester.pumpAndSettle();
          expect(selected, 't1');
          expect(find.text('tag: #study'), findsOneWidget);

          await tester.tap(find.text('tag: #study'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('all tags'));
          await tester.pumpAndSettle();
          expect(selected, isNull);
          expect(find.text('tag: all'), findsOneWidget);
        },
      );
    },
  );

  group('Part 18 — Split-ABI UpdateChecker Asset Selection', () {
    test('findBestApkUrl prioritizes arm64-v8a split APK and falls back to universal APK', () {
      final splitAssets = [
        {
          'name': 'app-armeabi-v7a-release.apk',
          'browser_download_url': 'https://example.com/v7a.apk',
        },
        {
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/arm64.apk',
        },
        {
          'name': 'app-x86_64-release.apk',
          'browser_download_url': 'https://example.com/x86_64.apk',
        },
      ];
      expect(
        UpdateChecker.findBestApkUrl(splitAssets),
        'https://example.com/arm64.apk',
      );

      final universalFallback = [
        {
          'name': 'app-x86_64-release.apk',
          'browser_download_url': 'https://example.com/x86_64.apk',
        },
        {
          'name': 'daeri-v5.5.0.apk',
          'browser_download_url': 'https://example.com/universal.apk',
        },
      ];
      expect(
        UpdateChecker.findBestApkUrl(universalFallback),
        'https://example.com/universal.apk',
      );
    });
  });

  group('Part 19 & 20 — Tower Boss x10, Gear Perks & Reroll, Upgrade Transfer & Boss Codex', () {
    test('Starlight Tower Floor 10 is a Tower Boss Floor with guaranteed min. Epic gear + perk', () async {
      SharedPreferences.setMockInitialValues({
        'rpg_level': 60,
        'rpg_tower_floor': 9,
        'rpg_tower_month': '2026-12',
        'rpg_tower_attempts_used': 0,
        'rpg_tower_attempts_date': '2026-12-09',
      });
      final store = <RpgGear>[
        RpgGear(
          id: 'op_w',
          templateId: 'sakura_katana',
          name: 'sakura katana',
          slot: GearSlot.weapon,
          rarity: GearRarity.legendary,
          level: 10,
          atk: 600,
          hp: 500,
          def: 200,
          crit: 40,
          perkId: GearPerk.bossSlayer.name,
          isEquipped: true,
          obtainedAt: DateTime(2026, 12, 1),
        ),
      ];
      final rpg = _makeRpg(
        store: store,
        random: _SeqRandom(ints: [0, 0, 2], doubles: [0.5]),
      );
      await rpg.load();

      final bossDef = rpg.nextTowerBoss;
      expect(bossDef.isTowerBoss, isTrue);
      expect(bossDef.effectiveCodexId, 'tower_starlight_seraph');
      expect(bossDef.dropMinRarity, GearRarity.epic);

      final result = await rpg.fightTowerFloor();
      expect(result, isNotNull);
      expect(result!.victory, isTrue);
      expect(result.towerFloorCleared, 10);
      expect(result.droppedGear, isNotNull);
      expect(
        result.droppedGear!.rarity.index,
        greaterThanOrEqualTo(GearRarity.epic.index),
      );
      expect(result.droppedGear!.perk, isNotNull);
      expect(result.jobScrollsGained, 1);
      expect(result.starPrismsGained, 1);
    });

    test('Epic/Legendary perk reroll guarantees a different perk and affects stats', () async {
      SharedPreferences.setMockInitialValues({'rpg_star_shards': 120});
      final epicGear = RpgGear(
        id: 'ep1',
        templateId: 'sakura_katana',
        name: 'sakura katana',
        slot: GearSlot.weapon,
        rarity: GearRarity.epic,
        level: 3,
        atk: 45,
        hp: 10,
        def: 5,
        crit: 8,
        perkId: GearPerk.keenEdge.name,
        isEquipped: true,
        obtainedAt: DateTime(2026, 12, 1),
      );
      final rpg = _makeRpg(
        store: [epicGear],
        random: _SeqRandom(
          ints: [0],
        ), // picks first non-excluded perk -> bossSlayer
      );
      await rpg.load();

      final critWithKeenEdge = rpg.totalCrit;
      expect(rpg.equippedPerkCritBonus, 5);

      final res = await rpg.rerollGearPerk('ep1');
      expect(res.success, isTrue);
      expect(res.resultGear!.perk, isNot(GearPerk.keenEdge));
      expect(rpg.starShards, 85); // 120 - 35
      expect(rpg.totalCrit, critWithKeenEdge - 5);
    });

    test('CodexProvider tracks boss defeats in the bosses tab', () async {
      final map = <String, CodexDiscovery>{};
      final codex = CodexProvider(
        loadDiscoveries: () async => map.values.toList(),
        upsertDiscovery: (d) async => map[d.key] = d,
      );
      await codex.load();
      expect(codex.totalBossesCount, kCodexBosses.length);
      expect(codex.discoveredBossesCount, 0);

      await codex.recordBossDefeat('sleepy_slime');
      await codex.recordBossDefeat('sleepy_slime');
      await codex.recordBossDefeat('tower_starlight_seraph');

      expect(codex.discoveredBossesCount, 2);
      expect(
        codex.discoveryFor(CodexEntryType.boss, 'sleepy_slime')?.timesObtained,
        2,
      );
      expect(CodexTab.fromQuery('bosses'), CodexTab.bosses);
    });

    testWidgets(
      'DayRecapSheet & ThrowbackMemorySheet render unlocked memories cleanly',
      (tester) async {
        final date = DateTime(2026, 12, 9, 14, 0);
        final e1 = EntryModel(
          id: 'e1',
          body: 'sunny matcha afternoon',
          createdAt: date,
          updatedAt: date,
        );
        final locked = EntryModel(
          id: 'e_locked',
          body: 'top secret future note',
          unlockAt: DateTime(2030, 1, 1),
          createdAt: date,
          updatedAt: date,
        );
        final journal = JournalProvider(
          inMemoryOnly: true,
          initialEntries: [e1, locked],
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<JournalProvider>.value(value: journal),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(body: DayRecapSheet(date: date)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('that day in daeri'), findsOneWidget);
        expect(find.text('sunny matcha afternoon'), findsOneWidget);
        expect(find.text('sealed time capsule'), findsOneWidget);
        expect(find.text('top secret future note'), findsNothing);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<JournalProvider>.value(value: journal),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(body: ThrowbackMemorySheet(random: _SeqRandom())),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('shuffle again'), findsOneWidget);
        expect(find.text('open daets'), findsOneWidget);
        expect(find.text('top secret future note'), findsNothing);
      },
    );
  });
}
