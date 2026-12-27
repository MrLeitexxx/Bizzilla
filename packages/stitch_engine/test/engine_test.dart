import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:stitch_engine/src/match_colors.dart' show NearestColor;
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = Rgb(255, 0, 0);
const green = Rgb(0, 255, 0);
const blue = Rgb(0, 0, 255);
const black = Rgb(0, 0, 0);
const white = Rgb(255, 255, 255);

RgbImage image(int width, List<Rgb> pixels) => RgbImage(
  width,
  pixels.length ~/ width,
  Uint8List.fromList([
    for (final p in pixels) ...[p.r, p.g, p.b],
  ]),
);

RgbImage noise(int width, int height, int seed) {
  final random = Random(seed);
  return image(width, [
    for (var i = 0; i < width * height; i++)
      Rgb.fromValue(random.nextInt(1 << 24)),
  ]);
}

void main() {
  group('Rgb', () {
    test('keeps the three parts of a colour', () {
      const lemon = Rgb(253, 237, 84);
      expect((lemon.r, lemon.g, lemon.b), (253, 237, 84));
      expect(const Rgb.fromValue(0xfded54), lemon);
    });

    test('measures the classic distance both ways', () {
      expect(black.classicDistance(white), 765);
      expect(const Rgb(10, 20, 30).classicDistance(const Rgb(13, 15, 30)), 8);
      expect(const Rgb(13, 15, 30).classicDistance(const Rgb(10, 20, 30)), 8);
    });

    test('has a family that it fits', () {
      final random = Random(1);
      for (var i = 0; i < 10000; i++) {
        final color = Rgb.fromValue(random.nextInt(1 << 24));
        expect(color.fits(color.family), isTrue, reason: '$color');
      }
      expect(const Rgb(100, 105, 111).family, ColorFamily.gray);
      expect(const Rgb(200, 100, 50).family, ColorFamily.rgb);
    });
  });

  group('RgbImage', () {
    test('drops transparency', () {
      final rgba = Uint8List.fromList([1, 2, 3, 0, 4, 5, 6, 255]);
      final picture = RgbImage.fromRgba(2, 1, rgba);
      expect(picture.bytes, [1, 2, 3, 4, 5, 6]);
    });

    test('counts colours', () {
      expect(image(2, [red, green, red, black]).countColors(), 3);
      expect(image(2, [white, white]).countColors(), 1);
    });

    test('refuses the wrong amount of data', () {
      expect(() => RgbImage(2, 2, Uint8List(11)), throwsArgumentError);
      expect(() => RgbImage(0, 0, Uint8List(0)), throwsArgumentError);
    });
  });

  group('matching', () {
    test('finds the same colour as trying them all, ties included', () {
      final random = Random(2);
      for (final colors in [
        ThreadList.dmc.colors,
        // A small range of values, so that ties are common.
        [
          for (var i = 0; i < 60; i++)
            Rgb(random.nextInt(9), random.nextInt(9), random.nextInt(9)),
        ],
      ]) {
        final nearest = NearestColor(colors);
        for (var i = 0; i < 5000; i++) {
          final color = i.isEven
              ? Rgb.fromValue(random.nextInt(1 << 24))
              : Rgb(random.nextInt(9), random.nextInt(9), random.nextInt(9));
          var best = 0;
          for (var k = 1; k < colors.length; k++) {
            if (color.classicDistance(colors[k]) <
                color.classicDistance(colors[best])) {
              best = k;
            }
          }
          expect(nearest.indexOf(color), best);
        }
      }
    });

    test('natural matching finds exact colours, and grays for gray', () {
      final photo = image(489, ThreadList.dmc.colors);
      final matched = matchColors(
        photo,
        ThreadList.dmc.colors,
        matching: ColorMatching.natural,
      );
      expect(matched.indexes, List.generate(489, (i) => i));

      // Equally far in red, green and blue, but one of them looks much closer.
      final gray = image(1, [const Rgb(120, 120, 120)]);
      const options = [Rgb(120, 90, 120), Rgb(130, 130, 130)];
      expect(options[0].classicDistance(gray[0]), 30);
      expect(options[1].classicDistance(gray[0]), 30);
      expect(matchColors(gray, options).indexes, [0]);
      expect(
        matchColors(gray, options, matching: ColorMatching.natural).indexes,
        [1],
      );
    });

    test('matches every pixel', () {
      final matched = matchColors(
        image(2, [const Rgb(250, 9, 9), black, green, const Rgb(9, 9, 9)]),
        [black, red, green],
      );
      expect(matched.indexes, [1, 0, 2, 0]);
    });
  });

  group('squaring', () {
    test('median follows the photo, most common follows the count', () {
      const orange = Rgb(255, 80, 0);
      final photo = image(2, [
        const Rgb(255, 41, 0), const Rgb(255, 41, 0), //
        const Rgb(255, 0, 0), const Rgb(255, 0, 0),
      ]);
      final matched = matchColors(photo, [red, orange]);
      expect(matched.indexes, [1, 1, 0, 0]);
      final median = squareImage(photo, matched, SquareGrid.whole(2, 2, 2));
      expect(median.colorOf(0), const StitchColor(red));

      final photo3 = image(2, [red, red, red, blue]);
      final common = squareImage(
        photo3,
        matchColors(photo3, [blue, red]),
        SquareGrid.whole(2, 2, 2),
        method: SquareMethod.mostCommon,
      );
      expect(common.colorOf(0), const StitchColor(red));
    });

    test('drops incomplete squares and unused colours', () {
      final photo = image(5, List.filled(5 * 3, green));
      final pattern = squareImage(
        photo,
        matchColors(photo, [red, green]),
        SquareGrid.whole(5, 3, 2),
      );
      expect((pattern.width, pattern.height), (2, 1));
      expect(pattern.palette, [const StitchColor(green)]);
    });

    test('refuses impossible sizes', () {
      final photo = image(3, List.filled(9, green));
      final matched = matchColors(photo, [green]);
      expect(() => SquareGrid.whole(3, 3, 4), throwsArgumentError);
      expect(() => SquareGrid.exact(3, 3, 4, 3), throwsArgumentError);
      expect(() => SquareGrid.exact(3, 3, 0, 3), throwsArgumentError);
      expect(
        () => squareImage(photo, matched, SquareGrid.whole(4, 4, 2)),
        throwsArgumentError,
      );
    });

    test('divides the whole photo into any number of stitches', () {
      final grid = SquareGrid.exact(800, 533, 120, 80);
      expect((grid.left(120), grid.top(80)), (800, 533));
      var pixels = 0;
      for (var cell = 0; cell < 120 * 80; cell++) {
        final square = grid.pixelsOf(cell);
        expect(square.width, inInclusiveRange(6, 7));
        expect(square.height, inInclusiveRange(6, 7));
        pixels += square.width * square.height;
      }
      expect(pixels, 800 * 533);

      // Three stitches from five pixels: one, two and two wide.
      final photo = image(5, [red, green, green, blue, blue]);
      final pattern = squareImage(
        photo,
        matchColors(photo, [red, green, blue]),
        SquareGrid.exact(5, 1, 3, 1),
      );
      expect(
        [for (var i = 0; i < 3; i++) pattern.colorOf(i)!.color],
        [red, green, blue],
      );
    });

    test('is the same either way if the photo fits', () {
      final whole = SquareGrid.whole(60, 40, 5);
      final exact = SquareGrid.exact(60, 40, 12, 8);
      for (var cell = 0; cell < 96; cell++) {
        expect(exact.pixelsOf(cell), whole.pixelsOf(cell));
      }
    });
  });

  group('choosing colours', () {
    test('gives the number asked for, all different', () {
      for (final threads in [null, ...ThreadBrand.values.map(ThreadList.of)]) {
        final colors = chooseColors(noise(60, 60, 3), 25, threads: threads);
        expect(colors, hasLength(25));
        expect(colors.toSet(), hasLength(25));
        if (threads != null) {
          expect(colors.every((c) => threads.withColor(c) != null), isTrue);
        }
      }
    });

    test('keeps picked colours first, and does not count them', () {
      final colors = chooseColors(noise(40, 40, 4), 5, picked: [red, blue]);
      expect(colors, hasLength(7));
      expect(colors.take(2), [red, blue]);
      expect(colors.toSet(), hasLength(7));
    });

    test('stops when the photo has no more colours', () {
      expect(chooseColors(image(2, [red, blue]), 10).toSet(), {red, blue});
    });

    test('always gives the same answer', () {
      final photo = noise(50, 50, 5);
      expect(chooseColors(photo, 20), chooseColors(photo, 20));
    });
  });

  group('rare colours', () {
    test('suggests a similar common colour', () {
      const pink = Rgb(255, 30, 20);
      final pattern = StitchPattern(5, 1, const [
        StitchColor(blue),
        StitchColor(red),
        StitchColor(pink),
      ], Uint16List.fromList([1, 1, 2, 2, 3]));
      final [rare] = findRareColors(pattern, 1);
      expect(rare.color.color, pink);
      expect(rare.count, 1);
      expect(rare.replacement.color, red);
      expect(findRareColors(pattern, 5), isEmpty);
    });
  });
}
