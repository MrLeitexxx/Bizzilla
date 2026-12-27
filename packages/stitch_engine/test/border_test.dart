import 'dart:math';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = StitchColor(Rgb(255, 0, 0));
const blue = StitchColor(Rgb(0, 0, 255));

Piece draw(String rows) => Piece(rows.indexOf('/'), rows.split('/').length, [
  for (final character in rows.replaceAll('/', '').split(''))
    character == '#' ? red : null,
]);

String look(Piece piece) => [
  for (var y = 0; y < piece.height; y++)
    [
      for (var x = 0; x < piece.width; x++)
        piece.stitches[y * piece.width + x] == null ? '.' : '#',
    ].join(),
].join('\n');

void main() {
  test('motifs that join stay together, with the top outside', () {
    final border = repeatAround(draw('##/#.'), 10, 10)!;
    expect(look(border), '''
..######..
..#.#.#...
#.......##
##.......#
#.......##
##.......#
#.......##
##.......#
...#.#.#..
..######..''');
    // The same from every side.
    expect(look(border.turned()), look(border));
  });

  test('a gap spreads them evenly, with one in each corner', () {
    final border = repeatAround(
      draw('##/##'),
      14,
      10,
      gap: 2,
      turns: false,
      corners: true,
    )!;
    expect(look(border), '''
##..##..##..##
##..##..##..##
..............
..............
##..........##
##..........##
..............
..............
##..##..##..##
##..##..##..##''');
  });

  test('repeats side by side', () {
    expect(look(repeatAcross(draw('##/#.'), 3)), '######\n#.#.#.');
  });

  test('says when there is no room', () {
    final motif = draw('###/###');
    expect(repeatAround(motif, 3, 30), isNull);
    expect(repeatAround(motif, 5, 5), isNull);
    expect(repeatAround(motif, 7, 4), isNotNull);
    expect(repeatAround(motif, 6, 6, corners: true, gap: 9), isNotNull);
  });

  test('every motif goes round any size, and nothing sticks out', () {
    final random = Random(24);
    for (final motif in BuiltInMotif.values) {
      final piece = motif.piece(blue);
      expect(piece.isEmpty, isFalse);
      for (var i = 0; i < 12; i++) {
        final (width, height) = (
          20 + random.nextInt(60),
          20 + random.nextInt(60),
        );
        final border = repeatAround(
          piece,
          width,
          height,
          gap: random.nextInt(4),
          turns: i.isEven,
          corners: i % 3 == 0,
        );
        if (border == null) continue;
        expect((border.width, border.height), (width, height));
        // Whole motifs only.
        final one = piece.stitches.nonNulls.length;
        expect(border.stitches.nonNulls.length % one, 0, reason: '$motif');
      }
    }
  });

  test('takes lines, knots and beads along', () {
    final e = PatternEditor(StitchPattern.empty(3, 2))
      ..drawLines([StitchLine(0, 0, 3, 2)], red)
      ..putOrnaments([StitchPoint(1, 0)], OrnamentKind.bead, blue);
    final border = repeatAround(Piece.whole(e.pattern), 12, 12, gap: 1)!;
    final all = border.pattern.uses();
    expect(all[red]!.lines, all[blue]!.beads);
    expect(all[blue]!.beads, 4);
  });

  test('changes the colours of a piece', () {
    final piece = BuiltInMotif.tulip.piece(red);
    final changed = piece.recolored((color) => color == red ? blue : color);
    expect(changed.pattern.uses().keys, isNot(contains(red)));
    expect(changed.pattern.uses()[blue]!.full, piece.pattern.uses()[red]!.full);
  });
}
