import 'package:bizzilla_format/bizzilla_format.dart'
    show StitchLine, StitchPoint;

import 'shapes.dart';

/// Repeats what is drawn on the other side of a middle: left and right, top
/// and bottom, or both.
class Symmetry {
  const Symmetry(this.width, this.height, {this.x, this.y});

  /// The size of the pattern. Whatever would lie outside is left out.
  final int width, height;

  /// Twice the distance from the left edge to the upright middle, and from the
  /// top to the level one. Even numbers lie between squares, and odd ones go
  /// through them. Null if that side isn't mirrored.
  final int? x, y;

  /// The middles to mirror at, for the original and each of its copies.
  List<(int?, int?)> get _copies => [
    (null, null),
    if (x != null) (x, null),
    if (y != null) (null, y),
    if (x != null && y != null) (x, y),
  ];

  Set<int> cells(Iterable<int> cells) => {
    for (final (x, y) in _copies)
      for (final cell in cells) ?_cell(cell, x, y),
  };

  int? _cell(int cell, int? middleX, int? middleY) {
    final x = _square(cell % width, middleX);
    final y = _square(cell ~/ width, middleY);
    return x < 0 || y < 0 || x >= width || y >= height ? null : y * width + x;
  }

  static int _square(int at, int? middle) =>
      middle == null ? at : middle - 1 - at;

  static num _point(num at, int? middle) => middle == null ? at : middle - at;

  /// Part stitches, as squares with a bit for each corner. In a square on the
  /// middle, a stitch and its mirror image come together.
  Map<int, int> parts(Map<int, int> corners) {
    final all = <int, int>{};
    for (final (x, y) in _copies) {
      corners.forEach((cell, bits) {
        final to = _cell(cell, x, y);
        if (to == null) return;
        // Left and right corners differ in 1, and top and bottom ones in 2.
        final turned = (x == null ? 0 : 1) + (y == null ? 0 : 2);
        for (var corner = 0; corner < 4; corner++) {
          if (bits & 1 << corner != 0) {
            all[to] = (all[to] ?? 0) | 1 << (corner ^ turned);
          }
        }
      });
    }
    return all;
  }

  /// Shapes keep what lies outside the pattern.
  StitchRows rows(StitchRows rows) {
    final all = <int, List<(int, int)>>{};
    for (final (x, y) in _copies) {
      rows.forEach((row, parts) {
        (all[_square(row, y)] ??= []).addAll([
          for (final (left, right) in parts)
            x == null ? (left, right) : (x - right, x - left),
        ]);
      });
    }
    return all;
  }

  Set<StitchLine> lines(Iterable<StitchLine> lines) => {
    for (final (x, y) in _copies)
      for (final line in lines)
        if (StitchLine(
              _point(line.x1, x),
              _point(line.y1, y),
              _point(line.x2, x),
              _point(line.y2, y),
            )
            case final copy when copy.fits(width, height))
          copy,
  };

  /// French knots and beads.
  Set<StitchPoint> points(Iterable<StitchPoint> points) => {
    for (final (x, y) in _copies)
      for (final point in points)
        if (StitchPoint(_point(point.x, x), _point(point.y, y)) case final copy
            when copy.fits(width, height))
          copy,
  };
}
