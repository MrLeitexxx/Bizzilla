import 'pattern.dart';
import 'piece.dart';
import 'threads.dart';

/// Motifs that come with the app. They were drawn for Bizzilla.
///
/// `#` is the colour that the user chose, and a letter is one of [_colors].
/// Each row is separated by a slash.
enum BuiltInMotif {
  heart(
    '.##...##./####.####/#########/#########/.#######./..#####../...###'
    '.../....#....',
  ),
  star(
    '......#....../......#....../......#....../...#.###.#.../....#####.'
    '.../...#######.../#############/...#######.../....#####..../...#.#'
    '##.#.../......#....../......#....../......#......',
  ),
  snowflake(
    '.......#......./.....#.#.#...../..#..#.#.#..#../...#...#...#.../..'
    '..#.###.#..../.##..#.#.#..##./....#.###.#..../###############/....'
    '#.###.#..../.##..#.#.#..##./....#.###.#..../...#...#...#.../..#..#'
    '.#.#..#../.....#.#.#...../.......#.......',
  ),
  flower(
    '....##.##..../...#######.../.###.###.###./#####.#.#####/######y###'
    '###/.####yyy####./..##yyyyy##../.####yyy####./######y######/#####.'
    '#.#####/.###.###.###./...#######.../....##.##....',
  ),
  tulip(
    '..#...#...#../..##.###.##../..#########../..#########../..########'
    '#../...#######.../....#####..../......d....../.gg...d...gg./.ggg..'
    'd..ggg./..ggg.d.ggg../...gggdggg.../....ggdgg..../......d......',
  ),
  butterfly(
    '...k.....k.../....k...k..../.###.k.k.###./#####.k.#####/##y###k###'
    'y##/#yyy##k##yyy#/##y###k###y##/.#####k#####./...###k###.../..####'
    'k####../.##y##k##y##./.#####k#####./..###.k.###../......k......',
  ),
  tree(
    '......y....../.....yyy...../......g....../.....ggg...../....ggggg.'
    '.../...ggggrgg.../.....ggg...../....gyggg..../...ggggggg.../..ggrg'
    'ggggg../....ggggg..../...gggggyg.../..ggggggggg../.gggygggrggg./gg'
    'ggggggggggg/.....bbb...../.....bbb.....',
  ),
  house(
    '..........bb.../..........bb.../......#...bb.../.....###..bb.../..'
    '..#####.bb.../...#######bb.../..###########../.#############./####'
    '###########/.ccccccccccccc./.cssscccccsssc./.csssccbccsssc./.csssc'
    'bbbcsssc./.cccccbbbccccc./.cccccbybccccc./.cccccbbbccccc./.cccccbb'
    'bccccc.',
  ),
  bird(
    '......nn...../.....nnnn..../....nnnknn.../....nnnnnnoo./....nnnnnn'
    '.../nn.nnnnwww.../nnnnnnwwww.../.nnsssnwww.../..nssssnw..../...nss'
    'snn..../....nnnn...../.....k.k...../.....k.k.....',
  ),
  zigzag('..#./.#.#/#...', isBorder: true),
  waves('..####../.######./##....##/#......#', isBorder: true),
  diamonds(
    '...#.../..#.#../.#.#.#./#.###.#/.#.#.#./..#.#../...#...',
    isBorder: true,
  ),
  greekKey(
    '########/#......#/#.####.#/#.#..#.#/#.##.#.#/#....#.#/######.#',
    isBorder: true,
  ),
  vine(
    '............g.../............g.../..dddd.....ggg../.d..d.d....ggg.'
    './d...d..dd...d..d/...###...d..d.d./...#y#....dddd../...###.......'
    '.../................',
    isBorder: true,
  ),
  heartRow('.#.#..../#####.../#####.#./.###..../..#.....', isBorder: true),
  checks('##../##../..##/..##', isBorder: true);

  const BuiltInMotif(this._rows, {this.isBorder = false});

  final String _rows;

  /// Whether it joins the next one to its left and right.
  final bool isBorder;

  /// Whether any of it is in the colour that the user chose.
  bool get usesColor => _rows.contains('#');

  static const _colors = {
    'g': '702',
    'd': '699',
    'y': '743',
    'b': '433',
    'k': '310',
    'w': 'B5200',
    'r': '321',
    'o': '740',
    's': '3325',
    'n': '797',
    'c': '437',
  };

  Piece piece(StitchColor color) {
    final rows = _rows.split('/');
    StitchColor? read(String character) => switch (character) {
      '.' => null,
      '#' => color,
      _ => StitchColor(
        ThreadList.dmc.withCode(_colors[character]!)!.color,
        ThreadBrand.dmc,
      ),
    };
    return Piece(rows.first.length, rows.length, [
      for (final row in rows)
        for (final character in row.split('')) read(character),
    ]);
  }
}
