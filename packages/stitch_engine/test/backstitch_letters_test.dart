import 'package:stitch_engine/src/letter_data.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const _red = StitchColor(Rgb(255, 0, 0));

void main() {
  test('writes lines from hole to hole, and knots for dots', () {
    final piece = writeInBackstitch('Li', _red)!;
    expect((piece.width, piece.height), (3, 5));
    expect(piece.pattern.backstitches.keys, {
      for (var y = 0; y < 5; y++) StitchLine(0, y, 0, y + 1),
      StitchLine(0, 5, 1, 5),
      StitchLine(1, 5, 2, 5),
      for (var y = 2; y < 5; y++) StitchLine(3, y, 3, y + 1),
    });
    expect(piece.pattern.ornaments, {
      StitchPoint(3, 0): isA<Ornament>().having(
        (o) => o.kind,
        'kind',
        OrnamentKind.knot,
      ),
    });
    expect(piece.stitches.nonNulls, isEmpty);
    expect(piece.isEmpty, isFalse);
  });

  test('larger letters have more stitches, not longer ones', () {
    final small = writeInBackstitch('Bizzilla & ż', _red)!;
    final large = writeInBackstitch('Bizzilla & ż', _red, scale: 3)!;
    expect((large.width, large.height), (small.width * 3, small.height * 3));
    double longest(Piece piece) => piece.pattern.backstitches.keys
        .map((line) => line.length)
        .reduce((a, b) => a > b ? a : b);
    expect(longest(large), longest(small));
    expect(
      large.pattern.backstitches.length,
      small.pattern.backstitches.length * 3,
    );
  });

  test('puts lines in the middle, below each other', () {
    final piece = writeInBackstitch('HHH\nI', _red)!;
    expect((piece.width, piece.height), (8, 15));
    expect(piece.pattern.backstitches, contains(StitchLine(3, 10, 4, 10)));
    expect(writeInBackstitch(' \n ', _red), isNull);
    expect(writeInBackstitch('☃', _red), isNull);
    // Nothing but the edge of a square.
    final narrow = writeInBackstitch('ı', _red)!;
    expect((narrow.width, narrow.height), (1, 3));
  });

  test('has the same characters as the other letters, each with a shape of '
      'its own', () {
    expect(backstitchLetters.keys.toSet(), letterData.keys.toSet());
    expect(backstitchMarks.keys, {...marksAbove.keys, ...marksBelow.keys});
    final shapes = <String, String>{};
    for (final letter in [
      ...letterData.keys,
      for (final (marked, _) in markedLetters.values) ...marked.split(''),
    ]) {
      final Piece(:pattern) = writeInBackstitch(letter, _red)!;
      expect(pattern.height, lessThanOrEqualTo(9), reason: letter);
      expect(pattern.width, lessThanOrEqualTo(4), reason: letter);
      // Their place in the line is different.
      if ('–_.°'.contains(letter)) continue;
      final shape =
          '${pattern.backstitches.keys.toList()..sort(StitchLine.compare)} '
          '${pattern.ornaments.keys.toList()..sort(StitchPoint.compare)}';
      final other = shapes[shape];
      expect(other, isNull, reason: '$letter looks like $other');
      shapes[shape] = letter;
    }
  });
}
