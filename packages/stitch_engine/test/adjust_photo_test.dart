import 'dart:math';
import 'dart:typed_data';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

/// Every pixel says where it is.
RgbImage _photo(int width, int height) => RgbImage(
  width,
  height,
  Uint8List.fromList([
    for (var y = 0; y < height; y++)
      for (var x = 0; x < width; x++) ...[x, y, 7],
  ]),
);

List<(int, int)> _places(RgbImage image) => [
  for (var i = 0; i < image.pixelCount; i++) (image[i].r, image[i].g),
];

void main() {
  test('changes nothing unless asked to', () {
    final photo = _photo(5, 4);
    final same = adjustPhoto(photo, const PhotoAdjustment());
    expect((same.width, same.height), (5, 4));
    expect(same.bytes, photo.bytes);
    expect(const PhotoAdjustment().isNone, isTrue);
  });

  test('turns by quarters', () {
    // 0 1 2
    // 3 4 5   becomes 3 0, 4 1, 5 2 when turned to the right.
    final photo = _photo(3, 2);
    final right = const PhotoAdjustment().turnedRight();
    expect(_places(adjustPhoto(photo, right)), [
      (0, 1), (0, 0), //
      (1, 1), (1, 0),
      (2, 1), (2, 0),
    ]);
    final left = const PhotoAdjustment().turnedLeft();
    expect(_places(adjustPhoto(photo, left)), [
      (2, 0), (2, 1), //
      (1, 0), (1, 1),
      (0, 0), (0, 1),
    ]);
    final around = right.turnedRight();
    expect(
      _places(adjustPhoto(photo, around)),
      _places(photo).reversed.toList(),
    );
    expect(around.turnedRight().turnedRight().isNone, isTrue);
  });

  test('keeps only the chosen part, which turns with the photo', () {
    final photo = _photo(10, 10);
    const crop = PhotoAdjustment(
      crop: (left: 0.2, top: 0.5, right: 0.5, bottom: 0.7),
    );
    final part = adjustPhoto(photo, crop);
    expect((part.width, part.height), (3, 2));
    expect(_places(part), [
      (2, 5), (3, 5), (4, 5), //
      (2, 6), (3, 6), (4, 6),
    ]);
    final turned = adjustPhoto(photo, crop.turnedRight());
    expect((turned.width, turned.height), (2, 3));
    expect(_places(turned).toSet(), _places(part).toSet());
  });

  test('a crop always leaves at least one pixel', () {
    for (final at in [0.0, 0.5, 1.0]) {
      final part = adjustPhoto(
        _photo(7, 3),
        PhotoAdjustment(crop: (left: at, top: at, right: at, bottom: at)),
      );
      expect((part.width, part.height), (1, 1));
    }
  });

  test('straightening leaves no empty corners', () {
    for (final (width, height) in [(100, 60), (60, 100), (80, 80), (200, 9)]) {
      for (final degrees in [-45.0, -12.5, 0.1, 30.0, 45.0]) {
        for (final turns in [0, 1]) {
          final adjustment = PhotoAdjustment(
            degrees: degrees,
            quarterTurns: turns,
          );
          final size = adjustment.turnedSize(width, height);
          final scale = adjustment.enlargement(width, height);
          final angle = degrees * pi / 180;
          // Each corner of the frame must be on the photo.
          for (final sx in [-1, 1]) {
            for (final sy in [-1, 1]) {
              final x = sx * size.width / 2, y = sy * size.height / 2;
              final px = (x * cos(angle) + y * sin(angle)) / scale;
              final py = (-x * sin(angle) + y * cos(angle)) / scale;
              expect(px.abs(), lessThanOrEqualTo(size.width / 2 + 1e-9));
              expect(py.abs(), lessThanOrEqualTo(size.height / 2 + 1e-9));
            }
          }
        }
      }
    }
  });

  test('straightens to the right for positive degrees', () {
    final photo = _photo(101, 101);
    final turned = adjustPhoto(photo, const PhotoAdjustment(degrees: 30));
    final middle = turned[50 * 101 + 50];
    expect((middle.r, middle.g), (50, 50));
    // The middle of the top comes from further left, as with a clock hand
    // that has moved on.
    final top = turned[50];
    expect(top.r, lessThan(50));
    expect(top.g, lessThan(50));
    // Ninety degrees in small steps is a quarter turn.
    final quarter = adjustPhoto(photo, const PhotoAdjustment(quarterTurns: 1));
    expect(quarter[50].r, 0);
  });

  test('changes brightness, contrast and colour strength', () {
    Rgb adjusted(Rgb color, PhotoAdjustment adjustment) => adjustPhoto(
      RgbImage(1, 1, Uint8List.fromList([color.r, color.g, color.b])),
      adjustment,
    )[0];

    const color = Rgb(100, 150, 200);
    expect(
      adjusted(color, const PhotoAdjustment(brightness: 0.5)),
      const Rgb(150, 200, 250),
    );
    expect(
      adjusted(color, const PhotoAdjustment(brightness: 1)),
      const Rgb(200, 250, 255),
    );
    final contrast = adjusted(color, const PhotoAdjustment(contrast: 1));
    expect(contrast.r, lessThan(100));
    expect(contrast.b, 255);
    final grey = adjusted(color, const PhotoAdjustment(saturation: -1));
    expect({grey.r, grey.g, grey.b}, hasLength(1));
    expect(
      adjusted(const Rgb(90, 90, 90), const PhotoAdjustment(saturation: 1)),
      const Rgb(90, 90, 90),
    );
  });
}
