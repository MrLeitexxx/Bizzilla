import 'dart:math';
import 'dart:ui' show Offset;

import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

/// How thick backstitches are drawn, compared to a square.
const backstitchWidth = 0.3;

/// Half the width of French knots and beads, compared to a square.
const ornamentRadius = 0.32;

/// The same if there is a symbol in them.
const ornamentSymbolRadius = 0.38;

/// What the draw tool makes.
enum StitchKind {
  full,
  threeQuarter,
  half,
  quarter,
  line,
  knot,
  bead;

  String get label => switch (this) {
    full => texts.fullStitch,
    threeQuarter => texts.threeQuarterStitch,
    half => texts.halfStitch,
    quarter => texts.quarterStitch,
    line => texts.backstitch,
    knot => texts.frenchKnot,
    bead => texts.bead,
  };

  /// Whether it covers only a part of a square.
  bool get isPart => switch (this) {
    threeQuarter || half || quarter => true,
    _ => false,
  };

  /// What it puts at a single point. Null for stitches.
  OrnamentKind? get ornament => switch (this) {
    knot => OrnamentKind.knot,
    bead => OrnamentKind.bead,
    _ => null,
  };

  /// The corners that a stitch covers if the user points at [point]. It's the
  /// one that reaches the nearest corner of the square.
  int cornersAt(Offset point) {
    final corner = cornerAt(point);
    return switch (this) {
      full || line || knot || bead => 15,
      quarter => 1 << corner,
      half =>
        corner == topLeft || corner == bottomRight
            ? PartStitch.backslash
            : PartStitch.slash,
      // Everything but the opposite corner.
      threeQuarter => 15 & ~(1 << (3 - corner)),
    };
  }
}

/// The corner of its square that is nearest to [point].
int cornerAt(Offset point) =>
    (point.dx % 1 < 0.5 ? 0 : 1) + (point.dy % 1 < 0.5 ? 0 : 2);

/// The straight backstitches between two corners of squares. A line that
/// passes other corners is stitched from one to the next.
List<StitchLine> linesBetween(Point<int> from, Point<int> to) {
  final (dx, dy) = (to.x - from.x, to.y - from.y);
  final steps = dx.gcd(dy);
  return [
    for (var i = 0; i < steps; i++)
      StitchLine(
        from.x + dx ~/ steps * i,
        from.y + dy ~/ steps * i,
        from.x + dx ~/ steps * (i + 1),
        from.y + dy ~/ steps * (i + 1),
      ),
  ];
}

/// The line that is nearest to [point], if that is at most [reach] away.
StitchLine? lineAt(Iterable<StitchLine> lines, Offset point, double reach) {
  StitchLine? nearest;
  var limit = reach;
  for (final line in lines) {
    final distance = _distance(line, point);
    if (distance <= limit) {
      limit = distance;
      nearest = line;
    }
  }
  return nearest;
}

/// The nearest middle, edge or corner of a square on a pattern of [width] by
/// [height].
StitchPoint ornamentPlace(Offset point, int width, int height) => StitchPoint(
  ((point.dx * 2).round() / 2).clamp(0, width),
  ((point.dy * 2).round() / 2).clamp(0, height),
);

/// The French knot or bead that is nearest to [point], if that is at most
/// [reach] away.
StitchPoint? ornamentAt(
  Iterable<StitchPoint> places,
  Offset point,
  double reach,
) {
  StitchPoint? nearest;
  var limit = reach;
  for (final place in places) {
    final distance = (offsetOf(place) - point).distance;
    if (distance <= limit) {
      limit = distance;
      nearest = place;
    }
  }
  return nearest;
}

Offset offsetOf(StitchPoint point) =>
    Offset(point.x.toDouble(), point.y.toDouble());

double _distance(StitchLine line, Offset point) {
  final from = Offset(line.x1.toDouble(), line.y1.toDouble());
  final way = Offset(line.x2.toDouble(), line.y2.toDouble()) - from;
  final to = point - from;
  final along = ((to.dx * way.dx + to.dy * way.dy) / way.distanceSquared).clamp(
    0.0,
    1.0,
  );
  return (to - way * along).distance;
}
