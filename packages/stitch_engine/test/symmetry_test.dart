import 'dart:math';
import 'dart:typed_data';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = StitchColor(Rgb(255, 0, 0));

StitchPattern bare(int width, int height) =>
    StitchPattern(width, height, [], Uint16List(width * height));

void main() {
  test('squares appear on the other side of a line or a square', () {
    // Between columns 1 and 2 of 4, and through column 1 of 3.
    expect(const Symmetry(4, 2, x: 4).cells([0, 5]), {0, 5, 3, 6});
    expect(const Symmetry(3, 2, x: 3).cells([0, 1]), {0, 1, 2});
    expect(const Symmetry(4, 2, y: 2).cells([1]), {1, 5});
    expect(const Symmetry(4, 2, x: 4, y: 2).cells([0]), {0, 3, 4, 7});
    expect(const Symmetry(4, 2).cells([0]), {0});
    // What would lie outside is left out.
    expect(const Symmetry(4, 2, x: 2).cells([0, 3]), {0, 1, 3});
  });

  test('a stitch and its mirror image meet on the middle', () {
    const middle = Symmetry(3, 1, x: 3);
    expect(middle.parts({0: PartStitch.slash}), {
      0: PartStitch.slash,
      2: PartStitch.backslash,
    });
    expect(middle.parts({1: 1 << topLeft}), {1: 1 << topLeft | 1 << topRight});
    expect(middle.parts({1: PartStitch.slash}), {1: 15});
  });

  test('lines, knots and beads that would lie outside are left out', () {
    const left = Symmetry(4, 4, x: 2);
    expect(left.lines([StitchLine(0, 0, 1, 1), StitchLine(3, 0, 4, 0)]), {
      StitchLine(0, 0, 1, 1),
      StitchLine(2, 0, 1, 1),
      StitchLine(3, 0, 4, 0),
    });
    expect(left.points([StitchPoint(0.5, 1), StitchPoint(4, 4)]), {
      StitchPoint(0.5, 1),
      StitchPoint(1.5, 1),
      StitchPoint(4, 4),
    });
  });

  // The same as mirroring the finished pattern, which Piece does its own way.
  test('whatever is drawn, the pattern looks the same mirrored', () {
    final random = Random(21);
    for (var i = 0; i < 300; i++) {
      final width = 1 + random.nextInt(9), height = 1 + random.nextInt(9);
      final way = 1 + random.nextInt(3);
      final symmetry = Symmetry(
        width,
        height,
        x: way & 1 != 0 ? width : null,
        y: way & 2 != 0 ? height : null,
      );
      final editor = PatternEditor(bare(width, height));
      int cell() => random.nextInt(width * height);
      Point<int> square() =>
          Point(random.nextInt(width + 4) - 2, random.nextInt(height + 4) - 2);
      editor.paint(symmetry.cells([cell(), cell()]), red);
      editor.paintParts(
        symmetry.parts({
          cell(): 1 + random.nextInt(15),
          cell(): 1 + random.nextInt(15),
        }),
        random.nextBool() ? red : null,
      );
      final rows = symmetry.rows(
        random.nextBool()
            ? lineBetween(square(), square())
            : ovalBetween(square(), square(), filled: random.nextBool()),
      );
      editor.paint({
        for (final MapEntry(key: y, value: parts) in rows.entries)
          if (y >= 0 && y < height)
            for (final (left, right) in parts)
              for (var x = max(0, left); x < min(width, right); x++)
                y * width + x,
      }, red);
      editor.drawLines(
        symmetry.lines([
          StitchLine(0, 0, random.nextInt(width) + 1, random.nextInt(height)),
        ]),
        red,
      );
      editor.putOrnaments(
        symmetry.points([
          StitchPoint(random.nextInt(width * 2) / 2, random.nextInt(height)),
        ]),
        OrnamentKind.bead,
        red,
      );
      editor.fillAll(symmetry.cells([cell()]), red);

      final piece = Piece.of(editor.pattern, Rectangle(0, 0, width, height));
      for (final other in [
        if (symmetry.x != null) piece.mirrored(),
        if (symmetry.y != null) piece.flipped(),
      ]) {
        final (a, b) = (piece.pattern, other.pattern);
        expect(b.cells, a.cells);
        expect(b.partStitches, a.partStitches);
        expect(b.backstitches, a.backstitches);
        expect(b.ornaments, a.ornaments);
      }
    }
  });

  test('filling several areas is one step', () {
    final editor = PatternEditor(bare(5, 1))..paint([2], red);
    const blue = StitchColor(Rgb(0, 0, 255));
    expect(editor.fillAll([0, 4, 1], blue), isTrue);
    expect(editor.pattern.stitchCounts(), {red: 1, blue: 4});
    editor.undo();
    expect(editor.pattern.stitchCounts(), {red: 1});
    expect(editor.fillAll([2], red), isFalse);
    expect(() => editor.fillAll([5], red), throwsRangeError);
  });
}
