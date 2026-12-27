import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show maxChartSquares;

import 'match_colors.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'square_grid.dart';
import 'threads.dart';

enum SquareMethod {
  /// The colour that is nearest to the whole square of the photo.
  median,

  /// The colour that covers most of the square.
  mostCommon,
}

/// The largest square size offered, in pixels.
const maxSquareSize = 50;

/// Turns each square of [grid] into one stitch.
///
/// [photo] is the original and [matched] the same picture in fewer colours.
/// [brand] says which threads the colours of [matched] belong to, if any, and
/// [blends] which of them are blends instead.
StitchPattern squareImage(
  RgbImage photo,
  MatchedImage matched,
  SquareGrid grid, {
  SquareMethod method = SquareMethod.median,
  ThreadBrand? brand,
  Map<Rgb, StitchColor> blends = const {},
  OnProgress? onProgress,
}) {
  if (photo.width != matched.width || photo.height != matched.height) {
    throw ArgumentError('The two pictures have different sizes');
  }
  if (grid.coveredWidth > photo.width || grid.coveredHeight > photo.height) {
    throw ArgumentError('The squares belong to another picture');
  }
  final width = grid.columns;
  final height = grid.rows;
  if (width * height > maxChartSquares) {
    throw ArgumentError('The pattern would be too large to save');
  }
  final squarer = _Squarer(photo, matched);
  final palette = <StitchColor>[];
  final paletteIndex = Uint16List(matched.colors.length);
  final cells = Uint16List(width * height);
  for (var cell = 0, y = 0; y < height; y++) {
    if (y % 8 == 0) onProgress?.call(y / height);
    for (var x = 0; x < width; x++, cell++) {
      final square = grid.pixelsOf(cell);
      final chosen = switch (method) {
        SquareMethod.median => squarer.median(square),
        SquareMethod.mostCommon => squarer.mostCommon(square),
      };
      if (paletteIndex[chosen] == 0) {
        final color = matched.colors[chosen];
        palette.add(blends[color] ?? StitchColor(color, brand));
        paletteIndex[chosen] = palette.length;
      }
      cells[cell] = paletteIndex[chosen];
    }
  }
  return StitchPattern(width, height, palette, cells);
}

class _Squarer {
  _Squarer(this.photo, this.matched)
    : _seen = Int32List(matched.colors.length),
      _count = Int32List(matched.colors.length);

  final RgbImage photo;
  final MatchedImage matched;

  // The number of the last square in which each colour was seen.
  final Int32List _seen;
  final Int32List _count;
  var _square = 0;

  int median(Rectangle<int> square) {
    _square++;
    final start = square.top * photo.width + square.left;
    var best = 0;
    var smallest = 1 << 30;
    for (var j = 0; j < square.height; j++) {
      for (var i = 0; i < square.width; i++) {
        final color = matched.indexes[start + j * photo.width + i];
        if (_seen[color] == _square) continue;
        _seen[color] = _square;
        final sum = squareDistance(
          photo,
          square,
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

  int mostCommon(Rectangle<int> square) {
    _square++;
    final start = square.top * photo.width + square.left;
    final found = <int>[];
    for (var j = 0; j < square.height; j++) {
      for (var i = 0; i < square.width; i++) {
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

/// How far [color] is from a [square] of the photo.
/// Stops early, with a value above [limit], once the total exceeds that.
int squareDistance(
  RgbImage photo,
  Rectangle<int> square,
  Rgb color,
  int limit,
) {
  final bytes = photo.bytes;
  final r = color.r, g = color.g, b = color.b;
  var sum = 0;
  for (var j = 0; j < square.height; j++) {
    var at = ((square.top + j) * photo.width + square.left) * 3;
    for (var i = 0; i < square.width; i++, at += 3) {
      sum +=
          (bytes[at] - r).abs() +
          (bytes[at + 1] - g).abs() +
          (bytes[at + 2] - b).abs();
    }
    if (sum > limit) return sum;
  }
  return sum;
}
