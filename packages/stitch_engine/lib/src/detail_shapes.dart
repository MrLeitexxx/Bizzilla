import 'package:bizzilla_format/bizzilla_format.dart' show PartStitch, Quarters;

/// A point in a square, from (0, 0) at the top left to (1, 1).
typedef SquarePoint = (double x, double y);

/// How to draw a part stitch on a chart.
class DetailShape {
  const DetailShape(this.color, this.outline, this.center, this.symbolSize);

  /// As in [PartStitch.color].
  final int color;
  final List<SquarePoint> outline;

  /// The middle of the symbol, and its size compared to that of a full stitch.
  final SquarePoint center;
  final double symbolSize;

  /// Whether [point] is inside the outline. All of them are convex.
  bool contains(SquarePoint point) {
    final (x, y) = point;
    var before = 0.0;
    for (var i = 0; i < outline.length; i++) {
      final (x1, y1) = outline[i];
      final (x2, y2) = outline[(i + 1) % outline.length];
      final side = (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1);
      if (side * before < 0) return false;
      if (side != 0) before = side;
    }
    return true;
  }
}

const _corners = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)];

/// What [quarters] look like, the ones to draw first at the front.
List<DetailShape> shapesOf(Quarters quarters) {
  final stitches = quarters.stitches;
  final halves = stitches.where((stitch) => stitch.isHalf).length;
  final hasLarge = stitches.any((stitch) => stitch.isLarge);
  return [
    for (final stitch in stitches)
      if (stitch.isHalf)
        _half(stitch, crossed: halves == 2)
      else if (stitch.isLarge)
        _triangle(
          stitch.color,
          [
            for (var i = 0; i < 4; i++)
              if (stitch.corners >> i & 1 == 0) i,
          ].single,
          far: true,
        )
      else if (hasLarge)
        // Nothing shows between a three-quarter stitch and its neighbour.
        _triangle(stitch.color, _cornerOf(stitch), far: false)
      else
        _quarter(stitch, beside: halves > 0),
  ];
}

int _cornerOf(PartStitch quarter) => [1, 2, 4, 8].indexOf(quarter.corners);

/// A point [near] a corner: 0 for the corner itself, 1 for the opposite one.
SquarePoint _towards(int corner, double near) {
  final (x, y) = _corners[corner];
  return (x + (1 - 2 * x) * near, y + (1 - 2 * y) * near);
}

/// Half of the square: the side of [corner], or the [far] side.
DetailShape _triangle(int color, int corner, {required bool far}) {
  final tip = far ? 3 - corner : corner;
  // The corners next to it.
  final (a, b) = tip == 0 || tip == 3 ? (1, 2) : (0, 3);
  return DetailShape(
    color,
    [_corners[tip], _corners[a], _corners[b]],
    _towards(tip, 0.31),
    0.5,
  );
}

DetailShape _quarter(PartStitch stitch, {required bool beside}) {
  final corner = _cornerOf(stitch);
  final (x, y) = _corners[corner];
  const middle = 0.5;
  return DetailShape(
    stitch.color,
    [(x, y), (middle, y), (middle, middle), (x, middle)],
    _towards(corner, beside ? 0.19 : 0.25),
    beside ? 0.36 : 0.48,
  );
}

/// A band from corner to corner.
DetailShape _half(PartStitch stitch, {required bool crossed}) {
  const wide = 0.35;
  final isSlash = stitch.corners == PartStitch.slash;
  final outline = const [
    (0.0, 1.0),
    (0.0, 1 - wide),
    (1 - wide, 0.0),
    (1.0, 0.0),
    (1.0, wide),
    (wide, 1.0),
  ];
  return DetailShape(
    stitch.color,
    isSlash ? outline : [for (final (x, y) in outline) (1 - x, y)],
    // Two that cross have their symbols at the bottom.
    crossed ? _towards(isSlash ? 2 : 3, 0.22) : (0.5, 0.5),
    crossed ? 0.42 : 0.5,
  );
}
