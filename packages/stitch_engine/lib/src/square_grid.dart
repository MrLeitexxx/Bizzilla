import 'dart:math';

/// Which pixels of a photo belong to each stitch.
class SquareGrid {
  /// Squares of [squareSize] by [squareSize] pixels. Pixels left over at the
  /// right and bottom are dropped.
  SquareGrid.whole(int photoWidth, int photoHeight, int squareSize)
    : columns = photoWidth ~/ squareSize,
      rows = photoHeight ~/ squareSize,
      coveredWidth = photoWidth ~/ squareSize * squareSize,
      coveredHeight = photoHeight ~/ squareSize * squareSize {
    _check();
  }

  /// Divides the whole photo evenly. Some stitches get a pixel more than
  /// others.
  SquareGrid.exact(int photoWidth, int photoHeight, this.columns, this.rows)
    : coveredWidth = photoWidth,
      coveredHeight = photoHeight {
    _check();
  }

  final int columns, rows;

  /// The part of the photo that is used, from the top left, in pixels.
  final int coveredWidth, coveredHeight;

  void _check() {
    if (columns < 1 ||
        rows < 1 ||
        columns > coveredWidth ||
        rows > coveredHeight) {
      throw ArgumentError('The picture has too few pixels for this size');
    }
  }

  /// The first pixel of a column or row. That of the last one plus 1 is where
  /// the pattern ends.
  int left(int column) => column * coveredWidth ~/ columns;
  int top(int row) => row * coveredHeight ~/ rows;

  /// The pixels of stitch number [cell].
  Rectangle<int> pixelsOf(int cell) {
    final (x, y) = (cell % columns, cell ~/ columns);
    return Rectangle(
      left(x),
      top(y),
      left(x + 1) - left(x),
      top(y + 1) - top(y),
    );
  }

  /// How many pixels a stitch is wide and tall, on average.
  double get stitchWidth => coveredWidth / columns;
  double get stitchHeight => coveredHeight / rows;
}
