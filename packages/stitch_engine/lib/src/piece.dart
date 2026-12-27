import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show Quarters, StitchLine, StitchPoint;

import 'pattern.dart';

/// Some stitches that were taken from a pattern, or made from text, to put
/// somewhere else.
class Piece {
  /// Row by row. Null leaves what is under it as it is.
  factory Piece(int width, int height, List<StitchColor?> stitches) {
    final palette = {...stitches.nonNulls}.toList();
    final numbers = {for (final (i, color) in palette.indexed) color: i + 1};
    return Piece._(
      StitchPattern(
        width,
        height,
        palette,
        Uint16List.fromList([for (final s in stitches) numbers[s] ?? 0]),
      ),
    );
  }

  Piece._(this.pattern);

  /// Everything that is on [pattern], which mustn't change after this.
  Piece.whole(StitchPattern pattern) : this._(pattern);

  /// Copies [area] of [pattern], with the backstitches, French knots and beads
  /// that lie inside it.
  factory Piece.of(StitchPattern pattern, Rectangle<int> area) => Piece._(
    StitchPattern(
      area.width,
      area.height,
      [...pattern.palette],
      Uint16List.fromList([
        for (var y = area.top; y < area.bottom; y++)
          for (var x = area.left; x < area.right; x++)
            pattern.cells[pattern.cellAt(x, y)],
      ]),
      partStitches: {
        for (final MapEntry(key: cell, value: quarters)
            in pattern.partStitches.entries)
          if ((
                cell % pattern.width - area.left,
                cell ~/ pattern.width - area.top,
              )
              case (final x, final y)
              when x >= 0 && y >= 0 && x < area.width && y < area.height)
            y * area.width + x: quarters,
      },
      backstitches: {
        for (final MapEntry(key: line, value: color)
            in pattern.backstitches.entries)
          if (isInside(line, area))
            StitchLine(
              line.x1 - area.left,
              line.y1 - area.top,
              line.x2 - area.left,
              line.y2 - area.top,
            ): color,
      },
      ornaments: {
        for (final MapEntry(key: point, value: ornament)
            in pattern.ornaments.entries)
          if (isPointInside(point, area))
            StitchPoint(point.x - area.left, point.y - area.top): ornament,
      },
    ),
  );

  /// What it consists of. Bare squares leave what is under them as it is.
  final StitchPattern pattern;

  int get width => pattern.width;
  int get height => pattern.height;

  /// The full stitches, row by row.
  late final List<StitchColor?> stitches = [
    for (var i = 0; i < pattern.cells.length; i++) pattern.colorOf(i),
  ];

  bool get isEmpty => !pattern.hasStitches;

  /// The same without the empty edges. Null if there is nothing on it.
  Piece? trimmed() => switch (pattern.stitchedArea) {
    null => null,
    final area => Piece.of(pattern, area),
  };

  /// The same in other colours.
  Piece recolored(StitchColor Function(StitchColor color) change) => Piece._(
    StitchPattern(
      width,
      height,
      [for (final color in pattern.palette) change(color)],
      pattern.cells,
      partStitches: pattern.partStitches,
      backstitches: pattern.backstitches,
      ornaments: pattern.ornaments,
    ),
  );

  /// Left becomes right.
  Piece mirrored() => _rearranged(
    width,
    height,
    (x, y) => (width - 1 - x, y),
    const [1, 0, 3, 2],
    (x, y) => (width - x, y),
  );

  /// Top becomes bottom.
  Piece flipped() => _rearranged(
    width,
    height,
    (x, y) => (x, height - 1 - y),
    const [2, 3, 0, 1],
    (x, y) => (x, height - y),
  );

  /// A quarter turn to the right.
  Piece turned() => _rearranged(
    height,
    width,
    (x, y) => (y, height - 1 - x),
    const [2, 0, 3, 1],
    (x, y) => (height - y, x),
  );

  /// [source] says where each square of the new piece comes from, and
  /// [corners] the same for the corners in it. [move] says where a point of
  /// this piece goes.
  Piece _rearranged(
    int newWidth,
    int newHeight,
    (int, int) Function(int x, int y) source,
    List<int> corners,
    (num, num) Function(num x, num y) move,
  ) {
    final cells = Uint16List(newWidth * newHeight);
    final partStitches = <int, Quarters>{};
    for (var y = 0; y < newHeight; y++) {
      for (var x = 0; x < newWidth; x++) {
        final (fromX, fromY) = source(x, y);
        final from = fromY * width + fromX, to = y * newWidth + x;
        cells[to] = pattern.cells[from];
        if (pattern.partStitches[from] case final old?) {
          var quarters = Quarters.none;
          for (var i = 0; i < 4; i++) {
            quarters = quarters.painted(1 << i, old[corners[i]]);
          }
          partStitches[to] = quarters;
        }
      }
    }
    return Piece._(
      StitchPattern(
        newWidth,
        newHeight,
        pattern.palette,
        cells,
        partStitches: partStitches,
        backstitches: pattern.backstitches.map((line, color) {
          final (x1, y1) = move(line.x1, line.y1);
          final (x2, y2) = move(line.x2, line.y2);
          return MapEntry(StitchLine(x1, y1, x2, y2), color);
        }),
        ornaments: pattern.ornaments.map((point, ornament) {
          final (x, y) = move(point.x, point.y);
          return MapEntry(StitchPoint(x, y), ornament);
        }),
      ),
    );
  }

  /// The squares that get a full stitch if this goes on [pattern] with its
  /// corner at [left] and [top]. What falls outside is left out.
  Map<int, StitchColor> placedOn(StitchPattern pattern, int left, int top) => {
    for (var y = max(0, -top); y < min(height, pattern.height - top); y++)
      for (var x = max(0, -left); x < min(width, pattern.width - left); x++)
        (top + y) * pattern.width + left + x: ?stitches[y * width + x],
  };
}

/// Whether both ends of [line] are in [area] or on its edge.
bool isInside(StitchLine line, Rectangle<int> area) =>
    area.containsPoint(Point(line.x1, line.y1)) &&
    area.containsPoint(Point(line.x2, line.y2));

/// Whether [point] is in [area] or on its edge.
bool isPointInside(StitchPoint point, Rectangle<int> area) =>
    area.containsPoint(Point(point.x, point.y));
