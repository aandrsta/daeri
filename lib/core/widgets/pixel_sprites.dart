import 'package:material_ui/material_ui.dart';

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

  @override
  Widget build(BuildContext context) {
    final grid = _spriteMap[spriteId] ?? _spriteMap['star_shard']!;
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
  // Raid Key (10x10)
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
};
