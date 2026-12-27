import 'dart:math';

/// The squares of a shape: for each row, the parts from one column up to but
/// not including another. They may lie outside a pattern.
typedef StitchRows = Map<int, List<(int, int)>>;

/// The squares on a straight line, each touching the next.
StitchRows lineBetween(Point<int> from, Point<int> to) {
  // The same squares, whichever end it starts from.
  if (from.y > to.y || from.y == to.y && from.x > to.x) {
    (from, to) = (to, from);
  }
  final (dx, dy) = (to.x - from.x, to.y - from.y);
  final steps = max(dx.abs(), dy);
  final rows = <int, List<(int, int)>>{};
  for (var i = 0; i <= steps; i++) {
    final x = from.x + (steps == 0 ? 0 : (dx * i / steps).round());
    final y = from.y + (steps == 0 ? 0 : (dy * i / steps).round());
    rows.update(
      y,
      (parts) => [(min(parts.single.$1, x), max(parts.single.$2, x + 1))],
      ifAbsent: () => [(x, x + 1)],
    );
  }
  return rows;
}

/// A rectangle with [a] and [b] in opposite corners.
StitchRows rectangleBetween(
  Point<int> a,
  Point<int> b, {
  required bool filled,
}) {
  final box = Rectangle.fromPoints(a, b);
  final (left, right) = (box.left, box.right + 1);
  return {
    for (var y = box.top; y <= box.bottom; y++)
      y: filled || y == box.top || y == box.bottom || right - left <= 2
          ? [(left, right)]
          : [(left, left + 1), (right - 1, right)],
  };
}

/// The circle or oval that fits in the rectangle with [a] and [b] in opposite
/// corners.
StitchRows ovalBetween(Point<int> a, Point<int> b, {required bool filled}) {
  final box = Rectangle.fromPoints(a, b);
  final (width, height) = (box.width + 1, box.height + 1);
  // A little smaller, or a circle of 3 squares wide would be a square.
  final (rx, ry) = (width / 2 - 0.1, height / 2 - 0.1);
  // The first column of each row, counted from the left. It's symmetrical.
  final starts = [
    for (var y = 0; y < height; y++)
      () {
        final dy = (y + 0.5 - height / 2).abs();
        // The middle always reaches the sides.
        if (dy <= 0.5) return 0;
        final reach = rx * sqrt(max(0, 1 - dy * dy / (ry * ry)));
        final start = (width / 2 - reach - 0.5).ceil();
        // The first and last row have at least the middle.
        return min(start, (width - 1) ~/ 2);
      }(),
  ];
  List<(int, int)> partsOf(int y) {
    final left = starts[y], right = width - left;
    // Squares with others of the shape on all four sides are inside it.
    var inside = left + 1;
    if (y > 0 && y < height - 1) {
      inside = max(inside, max(starts[y - 1], starts[y + 1]));
    } else {
      inside = width;
    }
    return filled || inside >= width - inside
        ? [(box.left + left, box.left + right)]
        : [
            (box.left + left, box.left + inside),
            (box.left + width - inside, box.left + right),
          ];
  }

  return {for (var y = 0; y < height; y++) box.top + y: partsOf(y)};
}
