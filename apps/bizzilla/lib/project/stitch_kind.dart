import 'dart:math';
import 'dart:ui' show Offset;

import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

/// How thick backstitches are drawn, compared to a square.
const backstitchWidth = 0.3;

/// What the draw tool makes.
enum StitchKind {
  full,
  threeQuarter,
  half,
  quarter,
  line;

  String get label => switch (this) {
    full => texts.fullStitch,
    threeQuarter => texts.threeQuarterStitch,
    half => texts.halfStitch,
    quarter => texts.quarterStitch,
    line => texts.backstitch,
  };

  /// Whether it covers only a part of a square.
  bool get isPart => this != full && this != line;

  /// The corners that a stitch covers if the user points at [point]. It's the
  /// one that reaches the nearest corner of the square.
  int cornersAt(Offset point) {
    final corner = cornerAt(point);
    return switch (this) {
      full || line => 15,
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
