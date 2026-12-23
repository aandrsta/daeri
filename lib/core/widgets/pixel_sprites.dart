import 'package:material_ui/material_ui.dart';

import '../models/rpg_models.dart';

part 'gear_sprites.dart';

/// Renders crisp 8x8 or 12x12 pixel-art sprites using [CustomPainter]
/// with zero external image assets required.
class PixelSprite extends StatelessWidget {
  const PixelSprite({
    super.key,
    required this.spriteId,
    this.size = 32,
    this.flashColor,
  });

  final String spriteId;
  final double size;
  final Color? flashColor;

  static List<String>? gridFor(String id) =>
      _spriteMap[id] ?? _collectionSprites[id];

  @override
  Widget build(BuildContext context) {
    final grid = gridFor(spriteId) ?? _spriteMap['star_shard']!;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PixelGridPainter(
          rows: grid,
          palette: _palette,
          flashColor: flashColor,
        ),
      ),
    );
  }
}

class _PixelGridPainter extends CustomPainter {
  const _PixelGridPainter({
    required this.rows,
    required this.palette,
    this.flashColor,
  });

  final List<String> rows;
  final Map<String, Color> palette;
  final Color? flashColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty) return;
    final rowCount = rows.length;
    final colCount = rows.first.length;
    final cellW = size.width / colCount;
    final cellH = size.height / rowCount;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var y = 0; y < rowCount; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        final ch = row[x];
        if (ch == '.') continue;
        final color = flashColor ?? palette[ch];
        if (color == null) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            (x * cellW).floorToDouble(),
            (y * cellH).floorToDouble(),
            cellW.ceilToDouble(),
            cellH.ceilToDouble(),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelGridPainter oldDelegate) =>
      oldDelegate.rows != rows || oldDelegate.flashColor != flashColor;
}

const Map<String, Color> _palette = {
  'k': Color(0xFF3E313D), // dark outline
  'w': Color(0xFFFFFFFF), // white highlight
  'c': Color(0xFFFAF3E0), // cream
  'p': Color(0xFFF3B5C8), // sakura pink
  'r': Color(0xFFD96B8D), // dusty rose dark
  'l': Color(0xFFCBB2E8), // lavender
  'v': Color(0xFF8C6BB1), // violet dark
  's': Color(0xFFA8D5BA), // sage
  'g': Color(0xFF4F9D69), // green dark
  'b': Color(0xFFA7D3F5), // sky blue
  'd': Color(0xFF4E89B8), // blue dark
  'y': Color(0xFFF6D365), // gold/star yellow
  'o': Color(0xFFE09F3E), // amber/orange
  'm': Color(0xFF9C7A63), // brown/wood
  'e': Color(0xFFE5596B), // crimson/red
};

const Map<String, List<String>> _spriteMap = {
  // Hero: cozy sakura adventurer (12x12)
  'hero': [
    '....pppp....',
    '...pwwwwp...',
    '..kppppppk..',
    '..kcccccck..',
    '..kckkkckk..',
    '..kcccccck..',
    '...kllllk...',
    '..kllvvllk..',
    '..kllyyllk..',
    '...kllllk...',
    '...kk..kk...',
    '..kmm..mmk..',
  ],
  // Sleepy Slime (12x12)
  'sleepy_slime': [
    '............',
    '....kkkk....',
    '..kkbbbbkk..',
    '.kbbwwwwbbk.',
    '.kbbbbbbbbk.',
    'kbbkkbbkkbbk',
    'kbbbbppbbbbk',
    'kbbbbbbbbbbk',
    'kbbddddddbbk',
    '.kddddddddk.',
    '..kkkkkkkk..',
    '............',
  ],
  // Deadline Goblin (12x12)
  'deadline_goblin': [
    '..k......k..',
    '.ksk....ksk.',
    '..kssssssk..',
    '..ksrrrrsk..',
    '..kskkkskk..',
    '..kssssssk..',
    '...kmmmmk...',
    '..kmmookmk..',
    '..kmmoommk..',
    '...kmmmmk...',
    '...kk..kk...',
    '..kee..eek..',
  ],
  // Midnight Overthinker (12x12)
  'midnight_overthinker': [
    '...kkkkkk...',
    '..kvvvvvvk..',
    '.kvvllllvvk.',
    '.kvvlkkvvvk.',
    'kvvlkwwklvvk',
    'kvvvllllvvvk',
    'kvvyvvvvyvvk',
    '.kvvvvvvvvk.',
    '..kvvvvvvk..',
    '...kvlvlk...',
    '..kv.kv.vk..',
    '............',
  ],
  // Burnout Dragon (12x12)
  'burnout_dragon': [
    '.yk......ky.',
    '.kpk....kpk.',
    '..keeeeeeek.',
    '.keekkkkeek.',
    '.keyekkeyek.',
    '..keeeeeeek.',
    '.koeooooeok.',
    'koeeyyyyeeok',
    '.keeeeeeeeek',
    '..keek.keek.',
    '..kkk...kkk.',
    '............',
  ],
  // Weekly Raid: Chaos Insomnia Lord (12x12)
  'weekly_chaos_insomnia': [
    '...yyyyyy...',
    '..ykkkkkky..',
    '.kvvvvvvvvk.',
    'kvvyyvvyyvvk',
    'kvvvvvvvvvvk',
    'kvvllkkllvvk',
    '.kvvvvvvvvk.',
    'kvvvvrrvvvvk',
    'kvvvlvvvlvvk',
    '.kvv.vv.vvk.',
    '..kk....kk..',
    '............',
  ],
  // Stage 5 Boss: Eclipse Seraph (12x12)
  'eclipse_seraph': [
    '....yyyy....',
    '.ww.ykkky.ww',
    'wllwkllkwllw',
    'wllkvvvvkllw',
    '.wlkvyyvklw.',
    '..kkvvvvkk..',
    '.wllvwwvllw.',
    'wllkvvvvkllw',
    '.ww.kvvk.ww.',
    '....kyyk....',
    '...kv..vk...',
    '............',
  ],
  // Dungeon Key (10x10 - silver/sage)
  'dungeon_key': [
    '..ssss....',
    '.swwwws...',
    '.sw..ws...',
    '.swwwws...',
    '..ssss....',
    '...gg.....',
    '...ggs....',
    '...gg.....',
    '...ggs....',
    '...gg.....',
  ],
  // Raid Key (10x10 - gold)
  'raid_key': [
    '..yyyy....',
    '.ywwwwy...',
    '.yw..wy...',
    '.ywwwwy...',
    '..yyyy....',
    '...yy.....',
    '...yyy....',
    '...yy.....',
    '...yyy....',
    '...yy.....',
  ],
  // Star Shard (10x10)
  'star_shard': [
    '....yy....',
    '....yy....',
    '..yyyyyy..',
    '.yywwwwyy.',
    'yywwwwwwyy',
    '.yywwwwyy.',
    '..yyyyyy..',
    '...yyyy...',
    '..yy..yy..',
    '.y......y.',
  ],
  // Sword / Quest (10x10)
  'sword': [
    '.......wwk',
    '......wwbk',
    '.....wwbk.',
    '....wwbk..',
    '.y.wwbk...',
    '.yywbk....',
    '..yyy.....',
    '.my.yy....',
    'mm........',
    '..........',
  ],
  // Gear templates (10x10)
  'matcha_wand': [
    '......ssss',
    '.....swwgs',
    '.....ssggs',
    '....mmsss.',
    '...mm.....',
    '..mm......',
    '.mm.......',
    'mm........',
    '..........',
    '..........',
  ],
  'pastel_parasol': [
    '...pppp...',
    '.ppwwwwpp.',
    'pppppppppp',
    'p.p.mm.p.p',
    '....mm....',
    '....mm....',
    '....mm....',
    '....mm....',
    '...mm.....',
    '..........',
  ],
  'starlight_staff': [
    '....yy....',
    '..yyyyyy..',
    '...ywwy...',
    '..yy..yy..',
    '....mm....',
    '....mm....',
    '....mm....',
    '....mm....',
    '....mm....',
    '..........',
  ],
  'cozy_cardigan': [
    '.pp....pp.',
    'pppppppppp',
    'pppwwwwppp',
    'pp.pppp.pp',
    'pp.pppp.pp',
    '...pppp...',
    '...pppp...',
    '...pppp...',
    '...pppp...',
    '..........',
  ],
  'cloud_cloak': [
    '...wwww...',
    '.wwwwwwww.',
    'wwbbbbbbww',
    'wbbbbbbbbw',
    '.bbbbbbbb.',
    '.bbbbbbbb.',
    '..bb..bb..',
    '..........',
    '..........',
    '..........',
  ],
  'ribbon_robe': [
    '..pp..pp..',
    '.pppppppp.',
    '..rrwwrr..',
    '..rrrrrr..',
    '.rrrrrrrr.',
    '.rrrrrrrr.',
    'rrrrrrrrrr',
    'rrrrrrrrrr',
    '..........',
    '..........',
  ],
  'boba_charm': [
    '....kk....',
    '...k..k...',
    '..pppppp..',
    '.pwwwwwwp.',
    '.pccccccp.',
    '.pccccccp.',
    '.pckcckcp.',
    '.pckckccp.',
    '..pppppp..',
    '..........',
  ],
  'sakura_pendant': [
    '....yy....',
    '..pp..pp..',
    '.pppppppp.',
    'pppwwwwppp',
    '.pppyyppp.',
    '..pppppp..',
    '...pppp...',
    '....pp....',
    '..........',
    '..........',
  ],
  'moon_crystal': [
    '...llll...',
    '..llwwll..',
    '.llvvvvll.',
    '.lvvvvvvl.',
    '.lvvyyvvl.',
    '..lvvvvl..',
    '...lvvl...',
    '....ll....',
    '..........',
    '..........',
  ],
  'mochi_bunny': [
    '..pp..pp..',
    '..pw..wp..',
    '..pw..wp..',
    '.wwwwwwww.',
    '.wwkwwkww.',
    '.wwpwwpww.',
    '.wwwwwwww.',
    '..wwwwww..',
    '..ww..ww..',
    '..........',
  ],
  'sleepy_kitten': [
    '.o......o.',
    '.oo....oo.',
    '.oooooooo.',
    '.ookookoo.',
    '.oopoopoo.',
    '..oooooo..',
    '..oooooo..',
    '..oo..oo..',
    '..........',
    '..........',
  ],
  'sprout_spirit': [
    '...ss.ss..',
    '..ssggss..',
    '....gg....',
    '..ssssss..',
    '.sswsswss.',
    '.ssksskss.',
    '.ssssssss.',
    '..ssssss..',
    '..........',
    '..........',
  ],
  // New Weapons
  'sakura_katana': [
    '........pp',
    '.......pww',
    '......pww.',
    '.....pww..',
    '....pww...',
    '...ryy....',
    '..mry.....',
    '.mm.......',
    'mm........',
    '..........',
  ],
  'honeycomb_bow': [
    '....yy....',
    '..yy..w...',
    '.yo...w...',
    'yo....w...',
    'yo....w...',
    '.yo...w...',
    '..yy..w...',
    '....yy....',
    '..........',
    '..........',
  ],
  'lavender_lantern': [
    '....kk....',
    '...kllk...',
    '..klwwlk..',
    '..klyylk..',
    '..klyylk..',
    '..kllllk..',
    '...kllk...',
    '....yy....',
    '..........',
    '..........',
  ],
  'crystal_dagger': [
    '.......bb.',
    '......bww.',
    '.....bww..',
    '....bww...',
    '...bvv....',
    '..yvy.....',
    '.my.......',
    'mm........',
    '..........',
    '..........',
  ],
  // New Armors
  'starlight_hoodie': [
    '...llll...',
    '..llwwll..',
    '.lvvvvvvl.',
    'lvvyyyyvvl',
    'lvvvvvvvvl',
    '.lvvvvvvl.',
    '..lvvvvl..',
    '..lvvvvl..',
    '..........',
    '..........',
  ],
  'matcha_kimono': [
    '..ss..ss..',
    '.ssssssss.',
    'ssggwwggss',
    '.ssggggss.',
    '.ssyyyyss.',
    '.ssssssss.',
    '.ssggggss.',
    '.ssssssss.',
    '..........',
    '..........',
  ],
  'petal_mantle': [
    '..pp..pp..',
    '.pppwwppp.',
    'ppprrrrppp',
    'pprrrrrrpp',
    '.prrrrrrp.',
    '.pprrrrpp.',
    '..pp..pp..',
    '..........',
    '..........',
    '..........',
  ],
  'velvet_cape': [
    '...rrrr...',
    '..ryyyyr..',
    '.rrrrrrrr.',
    'rreeeeeerr',
    'rreeeeeerr',
    'rreeeeeerr',
    '.rrrrrrrr.',
    '.rr....rr.',
    '..........',
    '..........',
  ],
  // New Charms
  'lucky_clover': [
    '..ss..ss..',
    '.sggs.sggs',
    '..ssggss..',
    '.sggs.sggs',
    '..ssggss..',
    '....gg....',
    '....gg....',
    '...gg.....',
    '..........',
    '..........',
  ],
  'starlight_bell': [
    '....yy....',
    '...ywwy...',
    '..yyyyyy..',
    '..yyyyyy..',
    '.yyyyyyyy.',
    '.oooooooo.',
    '....yy....',
    '..........',
    '..........',
    '..........',
  ],
  'aurora_brooch': [
    '....bb....',
    '..bbwwll..',
    '.bbwwwwll.',
    'bbwwppwwll',
    '.bbpppppl.',
    '..bbpppl..',
    '...bbbb...',
    '....bb....',
    '..........',
    '..........',
  ],
  'paper_crane': [
    '......ww..',
    '....wwww..',
    '..wwwwbb..',
    'wwwwwwbbw.',
    '..wwwwww..',
    '...wwww...',
    '..ww..ww..',
    '..........',
    '..........',
    '..........',
  ],
  // New Companions
  'cloud_puppy': [
    '.bb....bb.',
    'bwwbbbbwwb',
    'bwwwwwwwwb',
    '.wwkwwkww.',
    '.wwwppwww.',
    '.wwwwwwww.',
    '..wwwwww..',
    '..ww..ww..',
    '..........',
    '..........',
  ],
  'teacup_fox': [
    '.oo....oo.',
    'oowo..owoo',
    'oooooooooo',
    '.ookookoo.',
    '.oowppwoo.',
    '..wwwwww..',
    '..bbbbbb..',
    '...bbbb...',
    '..........',
    '..........',
  ],
  'star_owl': [
    '..vv..vv..',
    '.vvvvvvvv.',
    'vvykvykvvv',
    'vvvvoovvvv',
    '.vvwwwwvv.',
    '.vvwwwwvv.',
    '..vvvvvv..',
    '...yy.yy..',
    '..........',
    '..........',
  ],
  'strawberry_frog': [
    '..rr..rr..',
    '.rkr..rkr.',
    '.rrrrrrrr.',
    'rrryrryrrr',
    'rrrrrrrrrr',
    '.rrwwwwrr.',
    '..rrrrrr..',
    '..rr..rr..',
    '..........',
    '..........',
  ],
  // Shop Crates
  'weapon_crate': [
    '..rrrrrr..',
    '.rwwwwwwr.',
    'rrrmmmmrrr',
    'rrmrwwrmrr',
    'rrmrwwrmrr',
    'rrrmmmmrrr',
    '.rrrrrrrr.',
    '..........',
    '..........',
    '..........',
  ],
  'armor_crate': [
    '..bbbbbb..',
    '.bwwwwwwb.',
    'bbbmmmmbbb',
    'bbmbwwbmbb',
    'bbmbwwbmbb',
    'bbbmmmmbbb',
    '.bbbbbbbb.',
    '..........',
    '..........',
    '..........',
  ],
  // Shop items
  'mystery_box': [
    '..oooooo..',
    '.oyyyyyyo.',
    'ooyyyyyyoo',
    'oommmmmmoo',
    'ommyyyymmo',
    'ommywwymmo',
    'oommmmmmoo',
    '.oooooooo.',
    '..........',
    '..........',
  ],
  'royal_chest': [
    '..yyyyyy..',
    '.yvvvvvvy.',
    'yvvwwwwvvy',
    'yyyyyyyyyy',
    'yvvyyyyvvy',
    'yvvywwyvvy',
    'yvvvvvvvvy',
    '.yyyyyyyy.',
    '..........',
    '..........',
  ],
  'fertilizer': [
    '..ssssss..',
    '.swwwwwws.',
    '.ssggggss.',
    '.sgssssgs.',
    '.sgswwsgs.',
    '.sgssssgs.',
    '.ssssssss.',
    '..ssssss..',
    '..........',
    '..........',
  ],
  'exp_potion': [
    '...mmmm...',
    '....bb....',
    '...bwwb...',
    '..bllllb..',
    '.bllwwllb.',
    '.bllllllb.',
    '.bvvvvvvb.',
    '..bbbbbb..',
    '..........',
    '..........',
  ],
  // New Shop / Garden / Fusion Items (10x10)
  'charm_crate': [
    '..llllll..',
    '.lwwwwwwl.',
    'lllmmmmlll',
    'llmlwwlmll',
    'llmlwwlmll',
    'lllmmmmlll',
    '.llllllll.',
    '..........',
    '..........',
    '..........',
  ],
  'companion_crate': [
    '..ssssss..',
    '.swwwwwws.',
    'sssmmmmsss',
    'ssmswwsmss',
    'ssmswwsmss',
    'sssmmmmsss',
    '.ssssssss.',
    '..........',
    '..........',
    '..........',
  ],
  'star_prism': [
    '....bb....',
    '...bwwb...',
    '..bllllb..',
    '.blwwwwlb.',
    'bllwyywllb',
    '.blwwwwlb.',
    '..bllllb..',
    '...bvvv...',
    '....vv....',
    '..........',
  ],
  'morning_mist': [
    '....bb....',
    '...bwwb...',
    '..bwwwwb..',
    '.bbwwwwbb.',
    '.bbbbbbbb.',
    '.bbdddbbb.',
    '..bddddb..',
    '...dddd...',
    '..........',
    '..........',
  ],
  'sunbeam_bottle': [
    '...mmmm...',
    '....oo....',
    '...owwo...',
    '..oyyyyo..',
    '.oyywwyyo.',
    '.oyyyyyyo.',
    '.oooyyooo.',
    '..oooooo..',
    '..........',
    '..........',
  ],
  'job_scroll': [
    '..oooooo..',
    '.occcccco.',
    '.ocvllvco.',
    '.occyycco.',
    '.ocvllvco.',
    '.occcccco.',
    '..oooooo..',
    '...r..r...',
    '..rr..rr..',
    '..........',
  ],
  'flower_treat': [
    '....pp....',
    '..ppwwpp..',
    '.ppyyyypp.',
    'ppywwwwypp',
    '.ppyyyypp.',
    '..ppmmpp..',
    '...smms...',
    '....ss....',
    '..........',
    '..........',
  ],
  // Lunar Set (12x12)
  'crescent_scythe': [
    '....llllll..',
    '..llwwwwlll.',
    '.llww...vll.',
    '.lw....vvv..',
    '..w...vv....',
    '.....mv.....',
    '....mm......',
    '...mm.......',
    '..mm........',
    '.mm.........',
    'mm..........',
    '............',
  ],
  'midnight_mantle': [
    '...vvvvvv...',
    '..vvyyyyvv..',
    '.vvvvvvvvvv.',
    'vvvllllllvvv',
    'vvvlvvvvlvvv',
    'vvvlyyyylvvv',
    '.vvvvvvvvvv.',
    '.vvvllllvvv.',
    '..vv....vv..',
    '..vv....vv..',
    '............',
    '............',
  ],
  'eclipse_amulet': [
    '....yyyy....',
    '..yyvvvvyy..',
    '.yvvv..vvvy.',
    '.yvv....yvy.',
    '.yvv...yyvy.',
    '.yvvv.yyyvy.',
    '..yyvvvvyy..',
    '....yyyy....',
    '.....ll.....',
    '............',
    '............',
    '............',
  ],
  'lunar_moth': [
    '.ll......ll.',
    'lwwl....lwwl',
    'lwwll..llwwl',
    '.llvlvvlvll.',
    '..lvvyyvvl..',
    '.llvvvvvvll.',
    '.lvvllllvvl.',
    '..ll.vv.ll..',
    '.....vv.....',
    '............',
    '............',
    '............',
  ],
  // Honey Set (12x12)
  'honey_dipper_mace': [
    '.....yyyy...',
    '....yooyoy..',
    '...yyoooyyy.',
    '...yooyyoyy.',
    '....yyyyoo..',
    '....mmmy....',
    '...mmm......',
    '..mmm.......',
    '.mmm........',
    'mmm.........',
    '............',
    '............',
  ],
  'beeswax_vest': [
    '..yy....yy..',
    '.yyyyyyyyyy.',
    'yyoowwwwooyy',
    'yyoyyyyyyoyy',
    '.yoyyooyyoy.',
    '.yoyyyyyyoy.',
    '.yooyyyyooy.',
    '..yyyyyyyy..',
    '..yy....yy..',
    '............',
    '............',
    '............',
  ],
  'amber_locket': [
    '....yyyy....',
    '...y....y...',
    '..oooooooo..',
    '.ooywwwwyoo.',
    '.ooyyyyyyoo.',
    '.ooyyyyyyoo.',
    '..ooyyyyoo..',
    '...oooooo...',
    '....oooo....',
    '............',
    '............',
    '............',
  ],
  'bumble_bee': [
    '...ww..ww...',
    '..wbbwwbbw..',
    '...yyyyyy...',
    '.yykkyykkyy.',
    'yyykkyykkyyy',
    'yyykkyykkyyy',
    '.yykkyykkyy.',
    '..yyyyyyyy..',
    '....k..k....',
    '............',
    '............',
    '............',
  ],
  // Fusion-Exclusive Companions (12x12)
  'cloud_mochi_spirit': [
    '..pp....pp..',
    '.pbbp..pbbp.',
    '.bwwwwwwwwb.',
    'bwwwwwwwwwwb',
    'bwwkwwwwkwwb',
    'bwwpwwwwpwwb',
    '.bwwwwwwwwb.',
    '..bbwwwwbb..',
    '...bbbbbb...',
    '............',
    '............',
    '............',
  ],
  'astral_lynx': [
    '.vv......vv.',
    '.vvy....yvv.',
    '.vvvvvvvvvv.',
    'vvvykvvkyvvv',
    'vvvvwwwwvvvv',
    '.vvvppppvvv.',
    '..vvvyyvvv..',
    '..vvvllvvv..',
    '..vv....vv..',
    '............',
    '............',
    '............',
  ],
  'berry_dryad': [
    '...ss..ss...',
    '..ssggggss..',
    '..rrssssrr..',
    '.rrrwwwwrrr.',
    '.rrkrrrrkrr.',
    '.rrprrrrprr.',
    '..ssssssss..',
    '..ssggggss..',
    '...ss..ss...',
    '............',
    '............',
    '............',
  ],
  'sakura_kitsune': [
    '.pp......pp.',
    'pwwp....pwwp',
    'ppppwwwwpppp',
    '.ppkwwwwkpp.',
    '.ppprwwrppp.',
    '..wwppppww..',
    '.wwllyyllww.',
    '..wwppppww..',
    '...ww..ww...',
    '............',
    '............',
    '............',
  ],
  // Fusion-Exclusive Gear (12x12)
  'celestial_tea_scepter': [
    '.....yy.....',
    '...yyyyyy...',
    '..ssywwyss..',
    '..ssggggss..',
    '...ssmmss...',
    '.....mm.....',
    '....mm......',
    '...mm.......',
    '..mm........',
    '.mm.........',
    '............',
    '............',
  ],
  'prism_petal_blade': [
    '.........bb.',
    '........bwwp',
    '.......bwwp.',
    '......bwwp..',
    '.....bwwp...',
    '....lvvp....',
    '...yryy.....',
    '..mry.......',
    '.mm.........',
    'mm..........',
    '............',
    '............',
  ],
  'nebula_mantle': [
    '...bbbbbb...',
    '..bbwwwwbb..',
    '.bllvvvvllb.',
    'blvvyyyyvvlb',
    'blvvvwwvvvlb',
    '.bllvvvvllb.',
    '..bvvvvvvb..',
    '..bb....bb..',
    '............',
    '............',
    '............',
    '............',
  ],
  'eclipse_blossom_amulet': [
    '....yyyy....',
    '..ppvvvvpp..',
    '.ppvvwwvvpp.',
    'ppvvyyyyvvpp',
    '.ppvvwwvvpp.',
    '..ppvvvvpp..',
    '...pppppp...',
    '....llll....',
    '............',
    '............',
    '............',
    '............',
  ],
  // ── New Weapons ────────────────────────────────────────────────
  'clover_crossbow': [
    '....kkkk....',
    '..kksssskk..',
    '.ksgwwwwgsk.',
    'ksg..yy..gsk',
    'kk.kmmmmk.kk',
    '..kmmmmmmk..',
    '..km.yy.mk..',
    '....kmmk....',
    '...kmmmmk...',
    '..kmm..mmk..',
    '..kk....kk..',
    '............',
  ],
  'cloud_halberd': [
    '.....kk.....',
    '....kwwk....',
    '...kwbbwk...',
    '..kbbddbbk..',
    '..kbbwwbbk..',
    '...kdddk....',
    '....kmmk....',
    '....kmmk....',
    '....kmmk....',
    '....kmmk....',
    '....kmmk....',
    '.....kk.....',
  ],
  'lunar_eclipse_glaive': [
    '....yyyy....',
    '..yykllkyy..',
    '.ylkvvvvkly.',
    '.ykvvwwvvky.',
    '..ykvvvvky..',
    '...ykllky...',
    '....kmmk....',
    '....kmmk....',
    '....kmmk....',
    '...kmmmmk...',
    '....kmmk....',
    '.....kk.....',
  ],
  // ── New Armors ─────────────────────────────────────────────────
  'matcha_haori': [
    '..kk....kk..',
    '.ksskkkkssk.',
    'kssskwwksssk',
    'kssgssssgssk',
    '.kksssssskk.',
    '..kssggssk..',
    '..kssggssk..',
    '..kssyyssk..',
    '..kssssssk..',
    '..kssssssk..',
    '..kkkkkkkk..',
    '............',
  ],
  'sunlit_cuirass': [
    '..kk....kk..',
    '.kyykkkkyyk.',
    'kyyywwwwyyyk',
    'kyyoyyyyoyyk',
    '.kkyyyyyykk.',
    '..kyywwyyk..',
    '..kyyooyyk..',
    '..kyyyyyyk..',
    '..kkoooook..',
    '...kkkkkk...',
    '............',
    '............',
  ],
  'sakura_empress_robe': [
    '..kk....kk..',
    '.kppkkkkppk.',
    'kpppwwwwpppk',
    'kppryyyyyppk',
    '.kkppppppkk.',
    '..kppwwppk..',
    '..kpprrppk..',
    '.kppppppppk.',
    '.kpprrrrppk.',
    '.kkkkkkkkkk.',
    '............',
    '............',
  ],
  // ── New Charms ─────────────────────────────────────────────────
  'honey_compass': [
    '....kkkk....',
    '...kyyyyk...',
    '..koywwyok..',
    '.kyywyywyyk.',
    '.kywykkwywk.',
    '.kywyeewwyk.',
    '.kyywwwwyyk.',
    '..koyyyyok..',
    '...kyyyyk...',
    '....kkkk....',
    '............',
    '............',
  ],
  'cloud_pinwheel': [
    '....kkkk....',
    '..kkbbbbkk..',
    '.kbbwwwwbbk.',
    'kbwwkbbkwwbk',
    'kbkbbwwbbkbk',
    '.kkwwyywwkk.',
    'kbkbbwwbbkbk',
    'kbwwkbbkwwbk',
    '.kbbwwwwbbk.',
    '..kkmmmmkk..',
    '....kmmk....',
    '....kmmk....',
  ],
  'matcha_jade_seal': [
    '...kkkkkk...',
    '..kssssssk..',
    '.ksgwwwwgsk.',
    '.ksgyyyygsk.',
    '.ksgywwygsk.',
    '.ksgyyyygsk.',
    '.ksgssssgsk.',
    '..kggggggk..',
    '...kkkkkk...',
    '....kppk....',
    '....krrk....',
    '............',
  ],
  // ── New Companions ─────────────────────────────────────────────
  'peach_shiba': [
    '..kk....kk..',
    '.kooo..oook.',
    '.kowooooowk.',
    '.kooooooook.',
    '.kokwookwok.',
    '.koowccwook.',
    '..kppppppk..',
    '..koooooook.',
    '..koccccook.',
    '..koo..oook.',
    '...kk..kk...',
    '............',
  ],
  'star_jellyfish': [
    '....kkkk....',
    '..kkllllkk..',
    '.kllwwwwllk.',
    'kllylllllylk',
    'kllllllllllk',
    '.kkkkkkkkkk.',
    '..kl.ll.lk..',
    '..kv.ll.vk..',
    '...k.vk.k...',
    '....k..k....',
    '............',
    '............',
  ],
  'honey_cloud_bear': [
    '..kk....kk..',
    '.kyyk..kyyk.',
    '.kyyyyyyyyk.',
    'kyyywwwwyyyk',
    'kyykcccckyyk',
    'kyyckkkckyyk',
    '.kyyccccyyk.',
    '..kbbbbbbk..',
    '.kbbwwwwbbk.',
    '..kbbbbbbk..',
    '...kk..kk...',
    '............',
  ],
  // ── New Shop Item ──────────────────────────────────────────────
  'grand_exp_elixir': [
    '....kkkk....',
    '....kmmk....',
    '...kwwwwk...',
    '....kllk....',
    '..kkllllkk..',
    '.kllyyyyllk.',
    'kllywwwwyllk',
    'kllvvyyvvllk',
    '.kllvvvvllk.',
    '..kkkkkkkk..',
    '............',
    '............',
  ],
};

/// Composite 16x16 pixel hero that dynamically reflects equipped armor, weapon,
/// charm aura, companion pet, and active [HeroJob] crest/accessory.
class DynamicHeroPixelSprite extends StatelessWidget {
  const DynamicHeroPixelSprite({
    super.key,
    required this.equippedBySlot,
    this.heroJob,
    this.jobTier = 1,
    this.hasMaxBondAura = false,
    this.size = 52,
    this.flashColor,
  });

  final Map<GearSlot, RpgGear?> equippedBySlot;
  final HeroJob? heroJob;
  final int jobTier;
  final bool hasMaxBondAura;
  final double size;
  final Color? flashColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DynamicHeroPainter(
          weaponId: equippedBySlot[GearSlot.weapon]?.templateId,
          armorId: equippedBySlot[GearSlot.armor]?.templateId,
          charmId: equippedBySlot[GearSlot.charm]?.templateId,
          companionId: equippedBySlot[GearSlot.companion]?.templateId,
          heroJob: heroJob,
          jobTier: jobTier,
          hasMaxBondAura: hasMaxBondAura,
          flashColor: flashColor,
        ),
      ),
    );
  }
}

class _DynamicHeroPainter extends CustomPainter {
  const _DynamicHeroPainter({
    this.weaponId,
    this.armorId,
    this.charmId,
    this.companionId,
    this.heroJob,
    this.jobTier = 1,
    this.hasMaxBondAura = false,
    this.flashColor,
  });

  final String? weaponId;
  final String? armorId;
  final String? charmId;
  final String? companionId;
  final HeroJob? heroJob;
  final int jobTier;
  final bool hasMaxBondAura;
  final Color? flashColor;

  ({Color main, Color accent, Color trim}) _armorColors() {
    final dyes = _equippedDyes(armorId);
    if (dyes != null) {
      return (main: dyes.light, accent: dyes.dark, trim: _palette['y']!);
    }
    return switch (armorId) {
      'cozy_cardigan' => (
        main: const Color(0xFFF3B5C8),
        accent: const Color(0xFFD96B8D),
        trim: const Color(0xFFFFFFFF),
      ),
      'cloud_cloak' => (
        main: const Color(0xFFA7D3F5),
        accent: const Color(0xFF4E89B8),
        trim: const Color(0xFFFFFFFF),
      ),
      'ribbon_robe' => (
        main: const Color(0xFFE57A9E),
        accent: const Color(0xFFB5486F),
        trim: const Color(0xFFF6D365),
      ),
      'starlight_hoodie' => (
        main: const Color(0xFF8C6BB1),
        accent: const Color(0xFF5D4C7A),
        trim: const Color(0xFFF6D365),
      ),
      'matcha_kimono' => (
        main: const Color(0xFFA8D5BA),
        accent: const Color(0xFF4F9D69),
        trim: const Color(0xFFF6D365),
      ),
      'petal_mantle' => (
        main: const Color(0xFFF7C5D8),
        accent: const Color(0xFFD96B8D),
        trim: const Color(0xFFA8D5BA),
      ),
      'velvet_cape' => (
        main: const Color(0xFFD9536F),
        accent: const Color(0xFF8E243B),
        trim: const Color(0xFFF6D365),
      ),
      'midnight_mantle' => (
        main: const Color(0xFF5D4C7A),
        accent: const Color(0xFF3E313D),
        trim: const Color(0xFFF6D365),
      ),
      'beeswax_vest' => (
        main: const Color(0xFFF6D365),
        accent: const Color(0xFFE09F3E),
        trim: const Color(0xFFFFFFFF),
      ),
      'nebula_mantle' => (
        main: const Color(0xFF8C6BB1),
        accent: const Color(0xFF4E89B8),
        trim: const Color(0xFFF6D365),
      ),
      'matcha_haori' => (
        main: const Color(0xFFA8D5BA),
        accent: const Color(0xFF4F9D69),
        trim: const Color(0xFFFFFFFF),
      ),
      'sunlit_cuirass' => (
        main: const Color(0xFFF6D365),
        accent: const Color(0xFFE09F3E),
        trim: const Color(0xFFFFFFFF),
      ),
      'sakura_empress_robe' => (
        main: const Color(0xFFF3B5C8),
        accent: const Color(0xFFD96B8D),
        trim: const Color(0xFFF6D365),
      ),
      _ => (
        main: const Color(0xFFCBB2E8),
        accent: const Color(0xFF8C6BB1),
        trim: const Color(0xFFF6D365),
      ),
    };
  }

  Color _weaponTipColor() =>
      _equippedDyes(weaponId)?.light ??
      switch (weaponId) {
        'matcha_wand' => const Color(0xFF4F9D69),
        'pastel_parasol' => const Color(0xFFF3B5C8),
        'starlight_staff' => const Color(0xFFF6D365),
        'sakura_katana' => const Color(0xFFF3B5C8),
        'honeycomb_bow' => const Color(0xFFE09F3E),
        'lavender_lantern' => const Color(0xFFCBB2E8),
        'crystal_dagger' => const Color(0xFFA7D3F5),
        'crescent_scythe' => const Color(0xFFCBB2E8),
        'honey_dipper_mace' => const Color(0xFFF6D365),
        'celestial_tea_scepter' => const Color(0xFFA8D5BA),
        'prism_petal_blade' => const Color(0xFFF3B5C8),
        'clover_crossbow' => const Color(0xFF4F9D69),
        'cloud_halberd' => const Color(0xFFA7D3F5),
        'lunar_eclipse_glaive' => const Color(0xFFCBB2E8),
        _ => const Color(0xFFF6D365),
      };

  Color _charmAuraColor() =>
      _equippedDyes(charmId)?.light ??
      switch (charmId) {
        'boba_charm' => const Color(0xFFD9B38C),
        'sakura_pendant' => const Color(0xFFF3B5C8),
        'moon_crystal' => const Color(0xFFCBB2E8),
        'lucky_clover' => const Color(0xFF4F9D69),
        'starlight_bell' => const Color(0xFFF6D365),
        'aurora_brooch' => const Color(0xFFA7D3F5),
        'paper_crane' => const Color(0xFFFFFFFF),
        'eclipse_amulet' => const Color(0xFF8C6BB1),
        'amber_locket' => const Color(0xFFE09F3E),
        'eclipse_blossom_amulet' => const Color(0xFFF3B5C8),
        'honey_compass' => const Color(0xFFF6D365),
        'cloud_pinwheel' => const Color(0xFFA7D3F5),
        'matcha_jade_seal' => const Color(0xFF4F9D69),
        _ => const Color(0xFFF6D365),
      };

  ({Color body, Color ear}) _companionColors() {
    final dyes = _equippedDyes(companionId);
    if (dyes != null) return (body: dyes.light, ear: dyes.dark);
    return switch (companionId) {
      'mochi_bunny' => (
        body: const Color(0xFFFFFFFF),
        ear: const Color(0xFFF3B5C8),
      ),
      'sleepy_kitten' => (
        body: const Color(0xFFE09F3E),
        ear: const Color(0xFFF6D365),
      ),
      'sprout_spirit' => (
        body: const Color(0xFFA8D5BA),
        ear: const Color(0xFF4F9D69),
      ),
      'cloud_puppy' => (
        body: const Color(0xFFFFFFFF),
        ear: const Color(0xFFA7D3F5),
      ),
      'teacup_fox' => (
        body: const Color(0xFFE09F3E),
        ear: const Color(0xFFFFFFFF),
      ),
      'star_owl' => (
        body: const Color(0xFF8C6BB1),
        ear: const Color(0xFFF6D365),
      ),
      'strawberry_frog' => (
        body: const Color(0xFFE5596B),
        ear: const Color(0xFFA8D5BA),
      ),
      'lunar_moth' => (
        body: const Color(0xFFCBB2E8),
        ear: const Color(0xFFFFFFFF),
      ),
      'bumble_bee' => (
        body: const Color(0xFFF6D365),
        ear: const Color(0xFF3E313D),
      ),
      'cloud_mochi_spirit' => (
        body: const Color(0xFFFFFFFF),
        ear: const Color(0xFFA7D3F5),
      ),
      'astral_lynx' => (
        body: const Color(0xFF8C6BB1),
        ear: const Color(0xFFF6D365),
      ),
      'berry_dryad' => (
        body: const Color(0xFFA8D5BA),
        ear: const Color(0xFFE5596B),
      ),
      'sakura_kitsune' => (
        body: const Color(0xFFF3B5C8),
        ear: const Color(0xFFFFFFFF),
      ),
      'peach_shiba' => (
        body: const Color(0xFFE09F3E),
        ear: const Color(0xFFF3B5C8),
      ),
      'star_jellyfish' => (
        body: const Color(0xFFCBB2E8),
        ear: const Color(0xFFF6D365),
      ),
      'honey_cloud_bear' => (
        body: const Color(0xFFF6D365),
        ear: const Color(0xFFA7D3F5),
      ),
      _ => (body: const Color(0xFFFFFFFF), ear: const Color(0xFFF3B5C8)),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 16;
    final cell = size.width / grid;
    final paint = Paint()..style = PaintingStyle.fill;

    void px(int x, int y, Color c) {
      if (x < 0 || y < 0 || x >= grid || y >= grid) return;
      paint.color = flashColor ?? c;
      canvas.drawRect(
        Rect.fromLTWH(
          (x * cell).floorToDouble(),
          (y * cell).floorToDouble(),
          cell.ceilToDouble(),
          cell.ceilToDouble(),
        ),
        paint,
      );
    }

    const outline = Color(0xFF3E313D);
    const skin = Color(0xFFFAF3E0);
    const hair = Color(0xFFF3B5C8);
    const hairHi = Color(0xFFFFFFFF);
    const boots = Color(0xFF9C7A63);
    final armor = _armorColors();

    // 1. Charm floating aura (top-left sparkle)
    if (charmId != null) {
      final aura = _charmAuraColor();
      px(1, 2, aura);
      px(2, 1, aura);
      px(2, 3, aura);
      px(3, 2, aura);
      px(2, 2, const Color(0xFFFFFFFF));
    }

    // 2. Hero head & hair (centered at x: 4..11, y: 1..7)
    const heroRows = [
      '....pppp....',
      '...pwwwwp...',
      '..kppppppk..',
      '..kcccccck..',
      '..kckkkckk..',
      '..kcccccck..',
      '...kAAAAk...',
      '..kAAaaAAk..',
      '..kAAttAAk..',
      '...kAAAAk...',
      '...kk..kk...',
      '..kmm..mmk..',
    ];

    for (var r = 0; r < heroRows.length; r++) {
      final row = heroRows[r];
      for (var c = 0; c < row.length; c++) {
        final ch = row[c];
        if (ch == '.') continue;
        final color = switch (ch) {
          'k' => outline,
          'p' => hair,
          'w' => hairHi,
          'c' => skin,
          'A' => armor.main,
          'a' => armor.accent,
          't' => armor.trim,
          'm' => boots,
          _ => null,
        };
        if (color != null) {
          px(c + 2, r + 2, color);
        }
      }
    }

    // 3. Equipped Weapon in right hand (x: 12..15, y: 4..11)
    if (weaponId != null) {
      final tip = _weaponTipColor();
      const handle = Color(0xFF9C7A63);
      final shape = findGearTemplate(weaponId!)?.shape;
      if (weaponId == 'sakura_katana' ||
          weaponId == 'crystal_dagger' ||
          shape == GearShape.blade ||
          shape == GearShape.spear) {
        px(12, 10, handle);
        px(13, 9, const Color(0xFFF6D365));
        px(13, 8, tip);
        px(14, 7, const Color(0xFFFFFFFF));
        px(14, 6, tip);
        if (weaponId == 'sakura_katana' || shape == GearShape.spear) {
          px(15, 5, tip);
          px(15, 4, const Color(0xFFFFFFFF));
        }
      } else if (weaponId == 'honeycomb_bow' || shape == GearShape.bow) {
        px(13, 5, tip);
        px(14, 6, tip);
        px(14, 7, tip);
        px(14, 8, tip);
        px(14, 9, tip);
        px(13, 10, tip);
        px(12, 6, const Color(0xFFFFFFFF));
        px(12, 7, const Color(0xFFFFFFFF));
        px(12, 8, const Color(0xFFFFFFFF));
        px(12, 9, const Color(0xFFFFFFFF));
      } else if (weaponId == 'pastel_parasol' || shape == GearShape.maul) {
        px(13, 10, handle);
        px(13, 9, handle);
        px(13, 8, handle);
        px(12, 7, tip);
        px(13, 7, const Color(0xFFFFFFFF));
        px(14, 7, tip);
        px(13, 6, tip);
      } else {
        // Wand / Staff / Lantern
        px(12, 11, handle);
        px(13, 10, handle);
        px(13, 9, handle);
        px(14, 8, handle);
        px(14, 7, tip);
        px(13, 6, tip);
        px(14, 6, const Color(0xFFFFFFFF));
        px(15, 6, tip);
        px(14, 5, tip);
      }
    }

    // 4. Equipped Companion mini pet at bottom-left (x: 0..3, y: 11..14)
    if (companionId != null) {
      final pet = _companionColors();
      px(0, 11, pet.ear);
      px(2, 11, pet.ear);
      px(0, 12, pet.body);
      px(1, 12, pet.body);
      px(2, 12, pet.body);
      px(0, 13, outline);
      px(1, 13, pet.body);
      px(2, 13, outline);
      px(0, 14, pet.body);
      px(1, 14, pet.body);
      px(2, 14, pet.body);
    }

    // 5. Job-specific pixel headpiece / crest accent (y: 0..2)
    switch (heroJob) {
      case HeroJob.petalBlade:
        // Sakura ribbon headband & trailing petal bow
        px(5, 2, const Color(0xFFD96B8D));
        px(6, 2, const Color(0xFFF3B5C8));
        px(7, 2, const Color(0xFFFFFFFF));
        px(8, 2, const Color(0xFFF3B5C8));
        px(9, 2, const Color(0xFFD96B8D));
        px(10, 1, const Color(0xFFD96B8D));
        px(11, 2, const Color(0xFFF3B5C8));
      case HeroJob.starlightMage:
        // Mini lavender wizard hat with gold star band
        px(7, 0, const Color(0xFF8C6BB1));
        px(8, 0, const Color(0xFF8C6BB1));
        px(6, 1, const Color(0xFF8C6BB1));
        px(7, 1, const Color(0xFFCBB2E8));
        px(8, 1, const Color(0xFFF6D365));
        px(9, 1, const Color(0xFF8C6BB1));
        px(5, 2, const Color(0xFF5D4C7A));
        px(6, 2, const Color(0xFFF6D365));
        px(7, 2, const Color(0xFFF6D365));
        px(8, 2, const Color(0xFFF6D365));
        px(9, 2, const Color(0xFFF6D365));
        px(10, 2, const Color(0xFF5D4C7A));
      case HeroJob.honeyGuardian:
        // Golden honeycomb crown & small buckler glint on left arm
        px(6, 1, const Color(0xFFF6D365));
        px(7, 0, const Color(0xFFE09F3E));
        px(8, 0, const Color(0xFFF6D365));
        px(9, 1, const Color(0xFFE09F3E));
        px(6, 2, const Color(0xFFE09F3E));
        px(7, 2, const Color(0xFFFFFFFF));
        px(8, 2, const Color(0xFFF6D365));
        px(9, 2, const Color(0xFFE09F3E));
        px(3, 9, const Color(0xFFF6D365));
        px(3, 10, const Color(0xFFE09F3E));
      case HeroJob.cloverRanger:
        // Cozy sage clover beret + leaf plume
        px(6, 1, const Color(0xFF4F9D69));
        px(7, 1, const Color(0xFFA8D5BA));
        px(8, 1, const Color(0xFFA8D5BA));
        px(9, 1, const Color(0xFF4F9D69));
        px(10, 0, const Color(0xFFA8D5BA));
        px(11, 0, const Color(0xFF4F9D69));
        px(10, 1, const Color(0xFF4F9D69));
      case null:
        break;
    }

    // 6. Bond Lv. 10 Companion Sparkle Aura (golden & sakura heart glints)
    if (hasMaxBondAura && companionId != null) {
      px(0, 9, const Color(0xFFF6D365));
      px(1, 8, const Color(0xFFF3B5C8));
      px(3, 10, const Color(0xFFF6D365));
      px(14, 1, const Color(0xFFF6D365));
      px(15, 2, const Color(0xFFF3B5C8));
    }

    // 7. Multi-Tier Job Awakening Crest & Radiant Mastery Aura (Tier 2 / 3 / 4)
    if (heroJob != null && jobTier >= 2) {
      // Tier 2+: golden shoulder crest glint
      px(4, 7, const Color(0xFFF6D365));
      px(11, 7, const Color(0xFFF6D365));
    }
    if (heroJob != null && jobTier >= 3) {
      // Tier 3+: floating starlight twin motes
      px(3, 2, const Color(0xFFCBB2E8));
      px(12, 2, const Color(0xFFCBB2E8));
      px(2, 5, const Color(0xFFF6D365));
      px(13, 5, const Color(0xFFF6D365));
    }
    if (heroJob != null && jobTier >= 4) {
      // Tier 4 Mastery: transcendent prism halo & radiant aura sparkles
      px(5, 0, const Color(0xFFF6D365));
      px(10, 0, const Color(0xFFF6D365));
      px(1, 3, const Color(0xFFF3B5C8));
      px(14, 3, const Color(0xFFA7D3F5));
      px(1, 14, const Color(0xFFF6D365));
      px(14, 14, const Color(0xFFF6D365));
    }
  }

  @override
  bool shouldRepaint(covariant _DynamicHeroPainter oldDelegate) =>
      oldDelegate.weaponId != weaponId ||
      oldDelegate.armorId != armorId ||
      oldDelegate.charmId != charmId ||
      oldDelegate.companionId != companionId ||
      oldDelegate.heroJob != heroJob ||
      oldDelegate.jobTier != jobTier ||
      oldDelegate.hasMaxBondAura != hasMaxBondAura ||
      oldDelegate.flashColor != flashColor;
}
