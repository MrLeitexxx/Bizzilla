import 'dart:math';

import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

/// What dragging draws with full stitches.
enum DrawShape {
  free,
  line,
  rectangle,
  filledRectangle,
  oval,
  filledOval;

  String get label => switch (this) {
    free => texts.shapeFree,
    line => texts.shapeLine,
    rectangle => texts.shapeRectangle,
    filledRectangle => texts.shapeFilledRectangle,
    oval => texts.shapeOval,
    filledOval => texts.shapeFilledOval,
  };

  /// The squares of the shape from [from] to [to].
  StitchRows between(Point<int> from, Point<int> to) => switch (this) {
    free => const {},
    line => lineBetween(from, to),
    rectangle => rectangleBetween(from, to, filled: false),
    filledRectangle => rectangleBetween(from, to, filled: true),
    oval => ovalBetween(from, to, filled: false),
    filledOval => ovalBetween(from, to, filled: true),
  };

  /// Moves [to] so that a line is level, upright or exactly slanted, and other
  /// shapes are as wide as they are tall.
  Point<int> evenEnd(Point<int> from, Point<int> to) {
    final (dx, dy) = (to.x - from.x, to.y - from.y);
    final longest = max(dx.abs(), dy.abs());
    if (this == line) {
      if (dy.abs() * 2 < longest) return Point(to.x, from.y);
      if (dx.abs() * 2 < longest) return Point(from.x, to.y);
    }
    return Point(
      from.x + (dx < 0 ? -longest : longest),
      from.y + (dy < 0 ? -longest : longest),
    );
  }
}
