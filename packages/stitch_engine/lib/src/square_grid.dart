import 'dart:math';

/// Which pixels of a photo belong to each stitch.
///
/// The photo has [columns] by [rows] stitches. The pattern has as many, unless
/// its size has changed since, as in [movedTo].
class SquareGrid {
  /// Squares of [squareSize] by [squareSize] pixels. Pixels left over at the
  /// right and bottom are dropped.
  SquareGrid.whole(int photoWidth, int photoHeight, int squareSize)
    : columns = photoWidth ~/ squareSize,
      rows = photoHeight ~/ squareSize,
      coveredWidth = photoWidth ~/ squareSize * squareSize,
      coveredHeight = photoHeight ~/ squareSize * squareSize,
      left = 0,
      top = 0,
      width = photoWidth ~/ squareSize,
      height = photoHeight ~/ squareSize {
    _check();
  }

  /// Divides the whole photo evenly. Some stitches get a pixel more than
  /// others.
  SquareGrid.exact(int photoWidth, int photoHeight, this.columns, this.rows)
    : coveredWidth = photoWidth,
      coveredHeight = photoHeight,
      left = 0,
      top = 0,
      width = columns,
      height = rows {
    _check();
  }

  SquareGrid._(SquareGrid photo, this.left, this.top, this.width, this.height)
    : columns = photo.columns,
      rows = photo.rows,
      coveredWidth = photo.coveredWidth,
      coveredHeight = photo.coveredHeight;

  /// The same squares of the photo, for a pattern of [width] by [height] that
  /// has the first of them at [left] and [top].
  SquareGrid movedTo(int left, int top, int width, int height) =>
      SquareGrid._(this, left, top, width, height);

  final int columns, rows;

  /// The part of the photo that is used, from the top left, in pixels.
  final int coveredWidth, coveredHeight;

  /// Where the first square of the photo is on the pattern, and the size of the
  /// pattern.
  final int left, top, width, height;

  void _check() {
    if (columns < 1 ||
        rows < 1 ||
        columns > coveredWidth ||
        rows > coveredHeight) {
      throw ArgumentError('The picture has too few pixels for this size');
    }
  }

  /// The first pixel of a column or row. That of the last one plus 1 is where
  /// the photo ends.
  int _startOf(int column) => column * coveredWidth ~/ columns;
  int _topOf(int row) => row * coveredHeight ~/ rows;

  /// The pixels of stitch number [cell] of the pattern. Empty if it lies beside
  /// the photo.
  Rectangle<int> pixelsOf(int cell) {
    final (x, y) = (cell % width - left, cell ~/ width - top);
    if (x < 0 || y < 0 || x >= columns || y >= rows) {
      return const Rectangle(0, 0, 0, 0);
    }
    return Rectangle(
      _startOf(x),
      _topOf(y),
      _startOf(x + 1) - _startOf(x),
      _topOf(y + 1) - _topOf(y),
    );
  }

  /// How many pixels a stitch is wide and tall, on average.
  double get stitchWidth => coveredWidth / columns;
  double get stitchHeight => coveredHeight / rows;
}
