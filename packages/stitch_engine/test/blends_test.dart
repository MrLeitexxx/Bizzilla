import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

Thread _dmc(String code) => ThreadList.dmc.withCode(code)!;

void main() {
  test('a blend is one colour of two threads, in either order', () {
    final blend = blendOf(_dmc('321'), _dmc('310'));
    expect(blend, blendOf(_dmc('310'), _dmc('321')));
    expect(blend.brand, isNull);
    expect(blend.otherThreads.map((t) => '${t.number} x${t.strands}'), [
      'DMC 310 x1',
      'DMC 321 x1',
    ]);
    expect(threadsOfBlend(blend), [_dmc('310'), _dmc('321')]);
    expect(blendOf(_dmc('310'), _dmc('310')).thread, _dmc('310'));
    expect(threadsOfBlend(blendOf(_dmc('310'), _dmc('310'))), isNull);
    // Light mixes to something brighter than halfway.
    expect(
      mixColors(const Rgb(0, 0, 0), const Rgb(255, 255, 255)),
      const Rgb(188, 188, 188),
    );
    for (var i = 0; i < 256; i++) {
      expect(mixColors(Rgb(i, 0, i), Rgb(i, 0, i)), Rgb(i, 0, i));
    }
  });

  test('finds the blend that is most like a colour', () {
    final wanted = blendOf(_dmc('321'), _dmc('666'));
    final (a, b) = nearestBlend(wanted.color, ThreadList.dmc)!;
    final found = blendOf(a, b);
    expect(found.color.classicDistance(wanted.color), lessThan(6));
    // Black and white would only be speckled.
    expect(
      nearestBlend(
        const Rgb(188, 188, 188),
        ThreadList.dmc.only(['310', 'B5200']),
      ),
      isNull,
    );
  });

  for (final matching in ColorMatching.values) {
    test('blends bring the colours closer to a photo, ${matching.name}', () {
      final random = Random(7);
      final photo = RgbImage.fromRgba(
        120,
        90,
        Uint8List.fromList([
          for (var y = 0; y < 90; y++)
            for (var x = 0; x < 120; x++) ...[
              60 + x + random.nextInt(9),
              90 + y,
              200 - x + random.nextInt(9),
              255,
            ],
        ]),
      );
      final colors = chooseColors(photo, 10, threads: ThreadList.dmc);
      double error(List<Rgb> colors) {
        final matched = matchColors(photo, colors, matching: matching);
        var sum = 0;
        for (var i = 0; i < photo.pixelCount; i++) {
          sum += photo[i].classicDistance(colors[matched.indexes[i]]);
        }
        return sum / photo.pixelCount;
      }

      final blends = chooseBlends(
        photo,
        colors,
        8,
        threads: ThreadList.dmc,
        matching: matching,
      );
      expect(blends, hasLength(8));
      expect({...colors, for (final b in blends) b.color}, hasLength(18));
      // Only of threads that the pattern has anyway.
      for (final thread in blends.expand((b) => threadsOfBlend(b)!)) {
        expect(colors, contains(thread.color));
      }
      final all = [...colors, for (final b in blends) b.color];
      expect(error(all), lessThan(error(colors) * 0.9));

      // Fewer are the first of these.
      expect(
        chooseBlends(
          photo,
          colors,
          3,
          threads: ThreadList.dmc,
          matching: matching,
        ),
        blends.take(3),
      );
      expect(chooseBlends(photo, colors, 0, threads: ThreadList.dmc), isEmpty);

      final pattern = squareImage(
        photo,
        matchColors(photo, all, matching: matching),
        SquareGrid.whole(120, 90, 3),
        brand: ThreadBrand.dmc,
        blends: {for (final b in blends) b.color: b},
      );
      expect(pattern.palette.any((c) => threadsOfBlend(c) != null), isTrue);
      expect(
        pattern.palette.every(
          (c) => c.thread != null || threadsOfBlend(c) != null,
        ),
        isTrue,
      );
    });
  }
}
