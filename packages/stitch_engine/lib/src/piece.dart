import 'dart:math';

import 'pattern.dart';

/// Some stitches that were taken from a pattern, or made from text, to put
/// somewhere else.
class Piece {
  Piece(this.width, this.height, this.stitches) {
    if (width < 1 || height < 1 || stitches.length != width * height) {
      throw ArgumentError('${stitches.length} squares in $width x $height');
    }
  }

  /// Copies [area] of [pattern].
  factory Piece.of(StitchPattern pattern, Rectangle<int> area) =>
      Piece(area.width, area.height, [
        for (var y = area.top; y < area.bottom; y++)
          for (var x = area.left; x < area.right; x++)
            pattern.colorOf(pattern.cellAt(x, y)),
      ]);

  final int width, height;

  /// Row by row. Null leaves what is under it as it is.
  final List<StitchColor?> stitches;

  bool get isEmpty => stitches.every((stitch) => stitch == null);

  /// Left becomes right.
  Piece mirrored() => _rearranged(width, height, (x, y) => (width - 1 - x, y));

  /// Top becomes bottom.
  Piece flipped() => _rearranged(width, height, (x, y) => (x, height - 1 - y));

  /// A quarter turn to the right.
  Piece turned() => _rearranged(height, width, (x, y) => (y, height - 1 - x));

  /// [source] says where each square of the new piece comes from.
  Piece _rearranged(
    int newWidth,
    int newHeight,
    (int, int) Function(int x, int y) source,
  ) => Piece(newWidth, newHeight, [
    for (var y = 0; y < newHeight; y++)
      for (var x = 0; x < newWidth; x++)
        switch (source(x, y)) {
          (final x, final y) => stitches[y * width + x],
        },
  ]);

  /// The squares that change if this goes on [pattern] with its corner at
  /// [left] and [top]. What falls outside is left out.
  Map<int, StitchColor> placedOn(StitchPattern pattern, int left, int top) => {
    for (var y = max(0, -top); y < min(height, pattern.height - top); y++)
      for (var x = max(0, -left); x < min(width, pattern.width - left); x++)
        (top + y) * pattern.width + left + x: ?stitches[y * width + x],
  };
}
