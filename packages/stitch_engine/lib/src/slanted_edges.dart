import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show Quarters, StitchLine, bottomLeft, bottomRight, topLeft, topRight;

import 'match_colors.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'stitch_pixels.dart';

/// What to accept at each strength: the least part of the error that a split
/// must take away, and how different its two colours must be, out of 765.
const _limits = [
  (gain: 0.55, contrast: 150),
  (gain: 0.42, contrast: 110),
  (gain: 0.30, contrast: 80),
  (gain: 0.20, contrast: 60),
  (gain: 0.12, contrast: 45),
];

/// Two colours less different than this count as the same area.
const _alike = 45;

/// Finds squares that are better in two colours, divided from corner to
/// corner: a three-quarter stitch and a quarter stitch. The values of the
/// result are positions in the colours of [matched], plus 1.
///
/// [colorOf] tells the colour of a square that isn't divided. Splits follow
/// [outlines] that go through a square. A higher [strength], from 1 to 5,
/// finds more squares.
Map<int, Quarters> findSlantedEdges(
  StitchPixels pixels,
  MatchedImage matched,
  Rgb Function(int cell) colorOf,
  int strength, {
  Iterable<StitchLine> outlines = const [],
}) {
  final StitchPixels(:image, :side, :columns, :rows) = pixels;
  final limits = _limits[strength - 1];
  // Whether a line goes through a square like a backslash.
  final lines = <int, bool>{
    for (final StitchLine(:x1, :y1, :x2, :y2) in outlines)
      if ((x1 - x2).abs() == 1 && (y1 - y2).abs() == 1)
        y1.toInt() * columns + (x1 < x2 ? x1 : x2).toInt(): x1 < x2,
  };
  final colors = matched.colors;
  final counts = Int32List(colors.length);
  final squares = _Square(image, side);
  final result = <int, Quarters>{};
  for (var cell = 0; cell < columns * rows; cell++) {
    final column = cell % columns, row = cell ~/ columns;
    final start = row * side * image.width + column * side;
    final found = <int>[];
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final color = matched.indexes[start + y * image.width + x];
        if (counts[color]++ == 0) found.add(color);
      }
    }
    found.sort((a, b) => counts[b] - counts[a]);
    final most = counts[found.first];
    for (final color in found) {
      counts[color] = 0;
    }
    if (found.length < 2 || most > side * side * 0.88) continue;
    final options = found.take(4).toList();
    squares.measure(start, [for (final i in options) colors[i]]);

    final whole = squares.whole(options.length);
    _Split? best;
    for (final backslash in const [true, false]) {
      if (lines[cell] case final line? when line != backslash) continue;
      final split = squares.split(options.length, backslash: backslash);
      if (best == null || split.error < best.error) best = split;
    }
    if (best == null || best.upper == best.lower) continue;
    final upper = colors[options[best.upper]];
    final lower = colors[options[best.lower]];
    // A line makes a change of colour likely here.
    final gain = lines.containsKey(cell) ? limits.gain / 2 : limits.gain;
    if (upper.classicDistance(lower) < limits.contrast ||
        whole - best.error < gain * whole) {
      continue;
    }

    // Both colours must go on beside the square. Otherwise the quarter would
    // be one more single stitch.
    bool goesOn(Rgb color, List<(int, int)> ways) => ways.any((way) {
      final x = column + way.$1, y = row + way.$2;
      return x >= 0 &&
          y >= 0 &&
          x < columns &&
          y < rows &&
          colorOf(y * columns + x).classicDistance(color) < _alike;
    });
    final right = best.backslash ? 1 : -1;
    if (!goesOn(upper, [(0, -1), (right, 0), (right, -1)]) ||
        !goesOn(lower, [(0, 1), (-right, 0), (-right, 1)])) {
      continue;
    }
    final (upperCorner, lowerCorner) = best.backslash
        ? (topRight, bottomLeft)
        : (topLeft, bottomRight);
    final (a, b) = (options[best.upper] + 1, options[best.lower] + 1);
    // The larger stitch goes to the colour that covers more of the middle.
    result[cell] = best.upperIsLarge
        ? Quarters.of(15, a).painted(1 << lowerCorner, b)
        : Quarters.of(15, b).painted(1 << upperCorner, a);
  }
  return result;
}

class _Split {
  const _Split(
    this.backslash,
    this.upper,
    this.lower,
    this.error, {
    required this.upperIsLarge,
  });

  final bool backslash;

  /// Positions in the options.
  final int upper, lower;
  final int error;
  final bool upperIsLarge;
}

/// Measures how well colours suit each side of a square.
class _Square {
  _Square(this.image, this.side) : _part = Uint8List(side * side) {
    // The two diagonals make four parts. Pixels on a diagonal belong to none,
    // because they are as much on one side as on the other.
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        final other = side - 1 - y;
        _part[y * side + x] = x == y || x == other
            ? _none
            : x > y
            ? (x < other ? _top : _right)
            : (x < other ? _left : _bottom);
      }
    }
  }

  static const _top = 0, _right = 1, _bottom = 2, _left = 3, _none = 4;

  final RgbImage image;
  final int side;
  final Uint8List _part;

  /// For each option, the error in each part.
  final _errors = List.generate(4, (_) => Int32List(5));

  void measure(int start, List<Rgb> options) {
    for (var k = 0; k < options.length; k++) {
      final errors = _errors[k]..fillRange(0, 5, 0);
      final r = options[k].r, g = options[k].g, b = options[k].b;
      for (var y = 0, i = 0; y < side; y++) {
        var at = (start + y * image.width) * 3;
        for (var x = 0; x < side; x++, i++, at += 3) {
          errors[_part[i]] +=
              (image.bytes[at] - r).abs() +
              (image.bytes[at + 1] - g).abs() +
              (image.bytes[at + 2] - b).abs();
        }
      }
    }
  }

  (int, int) _best(int count, int partA, int partB) {
    var best = 0, smallest = 1 << 30;
    for (var k = 0; k < count; k++) {
      final error = _errors[k][partA] + _errors[k][partB];
      if (error < smallest) (best, smallest) = (k, error);
    }
    return (best, smallest);
  }

  /// The error of the one colour that suits the whole square best.
  int whole(int count) {
    var smallest = 1 << 30;
    for (var k = 0; k < count; k++) {
      final e = _errors[k];
      final error = e[_top] + e[_right] + e[_bottom] + e[_left];
      if (error < smallest) smallest = error;
    }
    return smallest;
  }

  _Split split(int count, {required bool backslash}) {
    final (upper, a) = _best(count, _top, backslash ? _right : _left);
    final (lower, b) = _best(count, _bottom, backslash ? _left : _right);
    int total(int k) => _errors[k].fold(0, (sum, error) => sum + error);
    return _Split(
      backslash,
      upper,
      lower,
      a + b,
      upperIsLarge: total(upper) <= total(lower),
    );
  }
}
