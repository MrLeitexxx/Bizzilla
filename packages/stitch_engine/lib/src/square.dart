import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show maxChartSquares;

import 'match_colors.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'threads.dart';

enum SquareMethod {
  /// The colour that is nearest to the whole square of the photo.
  median,

  /// The colour that covers most of the square.
  mostCommon,
}

/// The largest square size offered, in pixels.
const maxSquareSize = 50;

/// Turns each square of [squareSize] pixels into one stitch. Pixels left over
/// at the right and bottom are dropped.
///
/// [photo] is the original and [matched] the same picture in fewer colours.
/// [brand] says which threads the colours of [matched] belong to, if any.
StitchPattern squareImage(
  RgbImage photo,
  MatchedImage matched,
  int squareSize, {
  SquareMethod method = SquareMethod.median,
  ThreadBrand? brand,
  OnProgress? onProgress,
}) {
  if (photo.width != matched.width || photo.height != matched.height) {
    throw ArgumentError('The two pictures have different sizes');
  }
  if (squareSize < 1 || squareSize > maxSquareSize) {
    throw RangeError.range(squareSize, 1, maxSquareSize, 'squareSize');
  }
  final width = photo.width ~/ squareSize;
  final height = photo.height ~/ squareSize;
  if (width == 0 || height == 0) {
    throw ArgumentError('The picture is smaller than one square');
  }
  if (width * height > maxChartSquares) {
    throw ArgumentError('The pattern would be too large to save');
  }
  final squarer = _Squarer(photo, matched, squareSize);
  final palette = <StitchColor>[];
  final paletteIndex = Uint16List(matched.colors.length);
  final cells = Uint16List(width * height);
  for (var cell = 0, y = 0; y < height; y++) {
    if (y % 8 == 0) onProgress?.call(y / height);
    for (var x = 0; x < width; x++, cell++) {
      final chosen = switch (method) {
        SquareMethod.median => squarer.median(x, y),
        SquareMethod.mostCommon => squarer.mostCommon(x, y),
      };
      if (paletteIndex[chosen] == 0) {
        palette.add(StitchColor(matched.colors[chosen], brand));
        paletteIndex[chosen] = palette.length;
      }
      cells[cell] = paletteIndex[chosen];
    }
  }
  return StitchPattern(width, height, palette, cells);
}

class _Squarer {
  _Squarer(this.photo, this.matched, this.size)
    : _seen = Int32List(matched.colors.length),
      _count = Int32List(matched.colors.length);

  final RgbImage photo;
  final MatchedImage matched;
  final int size;

  // The number of the last square in which each colour was seen.
  final Int32List _seen;
  final Int32List _count;
  var _square = 0;

  int median(int x, int y) {
    _square++;
    final start = y * size * photo.width + x * size;
    var best = 0;
    var smallest = 1 << 30;
    for (var j = 0; j < size; j++) {
      for (var i = 0; i < size; i++) {
        final color = matched.indexes[start + j * photo.width + i];
        if (_seen[color] == _square) continue;
        _seen[color] = _square;
        final sum = squareDistance(
          photo,
          start,
          size,
          matched.colors[color],
          smallest,
        );
        // In a tie the last one wins, as in Cstitch.
        if (sum <= smallest) {
          smallest = sum;
          best = color;
        }
      }
    }
    return best;
  }

  int mostCommon(int x, int y) {
    _square++;
    final start = y * size * photo.width + x * size;
    final found = <int>[];
    for (var j = 0; j < size; j++) {
      for (var i = 0; i < size; i++) {
        final color = matched.indexes[start + j * photo.width + i];
        if (_seen[color] != _square) {
          _seen[color] = _square;
          _count[color] = 0;
          found.add(color);
        }
        _count[color]++;
      }
    }
    var best = found.first;
    for (final color in found.skip(1)) {
      if (_count[color] > _count[best] ||
          _count[color] == _count[best] &&
              _matchedDistance(found, color) < _matchedDistance(found, best)) {
        best = color;
      }
    }
    return best;
  }

  /// How far [color] is from the other matched colours in the square.
  int _matchedDistance(List<int> found, int color) => found.fold(
    0,
    (sum, other) =>
        sum +
        _count[other] *
            matched.colors[color].classicDistance(matched.colors[other]),
  );
}

/// How far [color] is from a square of the photo that starts at pixel [start].
/// Stops early, with a value above [limit], once the total exceeds that.
int squareDistance(RgbImage photo, int start, int size, Rgb color, int limit) {
  final bytes = photo.bytes;
  final r = color.r, g = color.g, b = color.b;
  var sum = 0;
  for (var j = 0; j < size; j++) {
    var at = (start + j * photo.width) * 3;
    for (var i = 0; i < size; i++, at += 3) {
      sum +=
          (bytes[at] - r).abs() +
          (bytes[at + 1] - g).abs() +
          (bytes[at + 2] - b).abs();
    }
    if (sum > limit) return sum;
  }
  return sum;
}
