import 'dart:math';
import 'dart:typed_data';

import 'package:stitch_engine/src/stitch_pixels.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const _white = Rgb(250, 250, 250);
const _blue = Rgb(40, 90, 200);
const _red = Rgb(210, 40, 40);
const _black = Rgb(10, 10, 10);
const _colors = [_white, _blue, _red, _black];

RgbImage _draw(int width, int height, Rgb Function(int x, int y) colorAt) {
  final bytes = Uint8List(width * height * 3);
  for (var i = 0; i < width * height; i++) {
    final color = colorAt(i % width, i ~/ width);
    bytes.setAll(i * 3, [color.r, color.g, color.b]);
  }
  return RgbImage(width, height, bytes);
}

/// The pattern without and with details.
(StitchPattern, StitchPattern) _convert(
  RgbImage photo,
  SquareGrid grid,
  PhotoDetails details,
) {
  final plain = squareImage(photo, matchColors(photo, _colors), grid);
  return (plain, addPhotoDetails(plain, photo, grid, _colors, details));
}

/// A blue area on white, from square (3, 3) to (13, 11), with [side] pixels
/// for each square and a black line of [line] pixels around it.
RgbImage _outlined(int side, int line) => _draw(16 * side, 14 * side, (x, y) {
  final left = 3 * side, right = 13 * side;
  final top = 3 * side, bottom = 11 * side;
  bool isIn(int more) =>
      x >= left - more &&
      x < right + more &&
      y >= top - more &&
      y < bottom + more;
  final half = line ~/ 2;
  if (isIn(-half)) return _blue;
  return line > 0 && isIn(line - half) ? _black : _white;
});

/// Red above a line from corner to corner, white below.
RgbImage _slanted(int side) =>
    _draw(12 * side, 12 * side, (x, y) => x > y ? _red : _white);

void main() {
  const both = PhotoDetails(outlines: 3, edges: 3);

  for (final side in [6, 10, 16, 24]) {
    test('a drawn outline becomes backstitch, $side pixels per stitch', () {
      final photo = _outlined(side, max(2, side ~/ 4));
      final grid = SquareGrid.whole(photo.width, photo.height, side);
      final (_, pattern) = _convert(photo, grid, both);
      final expected = {
        for (var x = 3; x < 13; x++) ...[
          StitchLine(x, 3, x + 1, 3),
          StitchLine(x, 11, x + 1, 11),
        ],
        for (var y = 3; y < 11; y++) ...[
          StitchLine(3, y, 3, y + 1),
          StitchLine(13, y, 13, y + 1),
        ],
      };
      expect(pattern.backstitches.keys.toSet(), expected);
      expect(
        {for (final c in pattern.backstitches.values) pattern.palette[c - 1]},
        {const StitchColor(_black)},
      );
      // The line itself isn't stitched as well.
      for (var cell = 0; cell < pattern.cells.length; cell++) {
        final x = cell % 16, y = cell ~/ 16;
        final isBlue = x >= 3 && x < 13 && y >= 3 && y < 11;
        expect(pattern.colorOf(cell)?.color, isBlue ? _blue : _white);
      }
      expect(pattern.partStitches, isEmpty);
    });
  }

  test('a thin round outline is found whole in a small photo', () {
    // White on grey, 5 pixels per stitch, and the line only 2 pixels wide.
    const middle = 150.0, radius = 100.0;
    double fromMiddle(num x, num y) =>
        sqrt(pow(x - middle, 2) + pow(y - middle, 2));
    final photo = _draw(300, 300, (x, y) {
      // Soft edges, as in any real picture.
      final off = (fromMiddle(x + 0.5, y + 0.5) - radius).abs();
      final ink = (1.5 - off).clamp(0.0, 1.0);
      final base = fromMiddle(x + 0.5, y + 0.5) < radius ? 245 : 165;
      final value = (base * (1 - ink) + 20 * ink).round();
      return Rgb(value, value, value);
    });
    const colors = [Rgb(245, 245, 245), Rgb(165, 165, 165), Rgb(66, 66, 66)];
    const all = [...colors, Rgb(20, 20, 20)];
    final grid = SquareGrid.whole(300, 300, 5);
    final plain = squareImage(photo, matchColors(photo, all), grid);
    final pattern = addPhotoDetails(
      plain,
      photo,
      grid,
      all,
      const PhotoDetails(outlines: 3),
    );
    final lines = pattern.backstitches.keys;
    final ends = <(num, num), int>{};
    for (final line in lines) {
      for (final (x, y) in [(line.x1, line.y1), (line.x2, line.y2)]) {
        expect(fromMiddle(x * 5, y * 5), closeTo(radius, 5));
        ends.update((x, y), (n) => n + 1, ifAbsent: () => 1);
      }
    }
    // No loose ends, and hardly longer than the circle itself.
    expect(ends.values, everyElement(2));
    final length = lines.fold(0.0, (sum, line) => sum + line.length) * 5;
    expect(length, inInclusiveRange(2 * pi * radius * 0.97, 700));
    // In the colour of the ink, not of its soft edges.
    expect(
      {for (final c in pattern.backstitches.values) pattern.palette[c - 1]},
      {const StitchColor(Rgb(20, 20, 20))},
    );
  });

  test('an area without an outline, or a wide one, stays as it is', () {
    for (final line in [0, 14]) {
      final photo = _outlined(12, line);
      final grid = SquareGrid.whole(photo.width, photo.height, 12);
      final (plain, pattern) = _convert(
        photo,
        grid,
        const PhotoDetails(outlines: 5),
      );
      expect(pattern.backstitches, isEmpty, reason: '$line');
      expect(pattern.cells, plain.cells, reason: '$line');
    }
  });

  test('a slanted edge becomes three-quarter and quarter stitches', () {
    final photo = _slanted(12);
    final grid = SquareGrid.whole(photo.width, photo.height, 12);
    final (_, pattern) = _convert(photo, grid, both);
    expect(pattern.partStitches.keys.toSet(), {
      for (var i = 0; i < 12; i++) i * 13,
    });
    for (final MapEntry(key: cell, value: quarters)
        in pattern.partStitches.entries) {
      expect(pattern.cells[cell], 0);
      final stitches = quarters.stitches;
      expect(stitches.where((s) => s.isLarge), hasLength(1));
      expect(stitches.where((s) => s.isQuarter), hasLength(1));
      expect(pattern.palette[quarters[topRight] - 1].color, _red);
      expect(pattern.palette[quarters[bottomLeft] - 1].color, _white);
    }
    expect(pattern.backstitches, isEmpty);
  });

  test('each kind of detail can be left out', () {
    final photo = _slanted(12);
    final grid = SquareGrid.whole(photo.width, photo.height, 12);
    final (plain, onlyLines) = _convert(
      photo,
      grid,
      const PhotoDetails(outlines: 5),
    );
    expect(onlyLines.hasDetails, isFalse);
    expect(onlyLines.cells, plain.cells);
    final (_, none) = _convert(photo, grid, const PhotoDetails());
    expect(none.hasDetails, isFalse);
    expect(none.cells, plain.cells);
  });

  test('more strength never finds less', () {
    final random = Random(4);
    // Lines of different lengths, some of them faint.
    final lines = [
      for (var i = 0; i < 24; i++)
        (
          y: 10 + i * 12,
          left: random.nextInt(60),
          length: 15 + random.nextInt(200),
          color: 20 + random.nextInt(210),
        ),
    ];
    final photo = _draw(320, 300, (x, y) {
      for (final line in lines) {
        if ((y == line.y || y == line.y + 1) &&
            x >= line.left &&
            x < line.left + line.length) {
          return Rgb(line.color, line.color, line.color);
        }
      }
      return _white;
    });
    final grid = SquareGrid.whole(320, 300, 10);
    var before = -1;
    for (var strength = 1; strength <= PhotoDetails.strongest; strength++) {
      final (_, pattern) = _convert(
        photo,
        grid,
        PhotoDetails(outlines: strength),
      );
      expect(pattern.backstitches.length, greaterThanOrEqualTo(before));
      before = pattern.backstitches.length;
    }
    expect(before, greaterThan(50));
  });

  test('any picture and size works', () {
    final random = Random(7);
    for (final (width, height) in [(90, 70), (61, 47), (40, 8), (9, 200)]) {
      final photo = _draw(
        width,
        height,
        (_, _) => Rgb.fromValue(random.nextInt(1 << 24)),
      );
      for (final columns in [1, 2, 7, width ~/ 4, width]) {
        final rows = max(1, columns * height ~/ width);
        final grid = SquareGrid.exact(width, height, columns, rows);
        final (plain, pattern) = _convert(
          photo,
          grid,
          const PhotoDetails(outlines: 5, edges: 5),
        );
        expect(
          pattern.backstitches.keys.every((l) => l.fits(columns, rows)),
          isTrue,
        );
        if (grid.stitchWidth < PhotoDetails.fewestPixels) {
          expect(pattern.hasDetails, isFalse);
          expect(pattern.cells, plain.cells);
        }
        // An editor accepts it, and can undo what comes after.
        final editor = PatternEditor(pattern);
        if (editor.clear(Rectangle(0, 0, columns, rows))) editor.undo();
        expect(editor.pattern.partStitches, pattern.partStitches);
        expect(editor.pattern.backstitches, pattern.backstitches);
      }
    }
  });

  test('a photo made smaller keeps its average colours', () {
    final photo = _draw(107, 83, (x, y) => Rgb(x * 2, y * 3, (x * y) % 256));
    final pixels = StitchPixels.of(photo, SquareGrid.exact(107, 83, 9, 7));
    expect(pixels.side, 10);
    expect((pixels.image.width, pixels.image.height), (90, 70));
    for (var part = 0; part < 3; part++) {
      double average(RgbImage image) {
        var sum = 0;
        for (var i = part; i < image.bytes.length; i += 3) {
          sum += image.bytes[i];
        }
        return sum / image.pixelCount;
      }

      expect(average(pixels.image), closeTo(average(photo), 0.6));
    }
  });
}
