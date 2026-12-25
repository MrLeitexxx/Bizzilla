import 'dart:math';
import 'dart:typed_data';

import 'rgb_image.dart';
import 'square_grid.dart';

/// A photo made smaller, so that every stitch has the same number of pixels.
/// That makes work on large photos much faster.
class StitchPixels {
  StitchPixels(this.image, this.side, this.columns, this.rows);

  /// The most pixels along a side of a stitch. More don't give better results.
  static const maxSide = 10;

  /// The part of [photo] that [grid] covers.
  factory StitchPixels.of(RgbImage photo, SquareGrid grid) {
    final side = min(maxSide, min(grid.stitchWidth, grid.stitchHeight).floor());
    final image = _resize(photo, grid, grid.columns * side, grid.rows * side);
    return StitchPixels(image, side, grid.columns, grid.rows);
  }

  final RgbImage image;

  /// How many pixels each stitch is wide and tall.
  final int side;
  final int columns, rows;

  SquareGrid get grid =>
      SquareGrid.exact(image.width, image.height, columns, rows);
}

/// Gives each new pixel the average of the ones that it covers.
RgbImage _resize(RgbImage photo, SquareGrid grid, int width, int height) {
  final SquareGrid(:coveredWidth, :coveredHeight) = grid;
  if (width == photo.width && height == photo.height) return photo;
  final columns = _shares(coveredWidth, width);
  final rows = _shares(coveredHeight, height);
  final bytes = photo.bytes;
  final result = Uint8List(width * height * 3);
  final row = Int32List(width * 3), sum = Int32List(width * 3);
  var known = -1;
  for (var y = 0, to = 0; y < height; y++) {
    sum.fillRange(0, sum.length, 0);
    for (var j = rows.start[y]; j < rows.start[y + 1]; j++) {
      final from = rows.from[j];
      if (from != known) {
        // What each new pixel covers of this row.
        known = from;
        final start = from * photo.width * 3;
        for (var x = 0, at = 0; x < width; x++, at += 3) {
          var r = 0, g = 0, b = 0;
          for (var i = columns.start[x]; i < columns.start[x + 1]; i++) {
            final pixel = start + columns.from[i] * 3;
            final share = columns.share[i];
            r += bytes[pixel] * share;
            g += bytes[pixel + 1] * share;
            b += bytes[pixel + 2] * share;
          }
          row[at] = r;
          row[at + 1] = g;
          row[at + 2] = b;
        }
      }
      final share = rows.share[j];
      for (var i = 0; i < sum.length; i++) {
        sum[i] += row[i] * share;
      }
    }
    for (var i = 0; i < sum.length; i++) {
      result[to++] = (sum[i] + _whole * _whole ~/ 2) ~/ (_whole * _whole);
    }
  }
  return RgbImage(width, height, result);
}

/// All shares of one new pixel together. Whole numbers are the fastest, and
/// this still fits in 32 bits when it's squared.
const _whole = 1 << 10;

/// Which of [from] old pixels each of [to] new ones covers, and how much. Those
/// of new pixel n go from `start[n]` up to `start[n + 1]`.
({Int32List start, Int32List from, Int32List share}) _shares(int from, int to) {
  final start = Int32List(to + 1);
  final pixels = <int>[], shares = <int>[];
  for (var n = 0; n < to; n++) {
    var left = _whole;
    final end = (n + 1) * from;
    for (var pixel = n * from ~/ to; pixel * to < end; pixel++) {
      final covered = min(end, (pixel + 1) * to) - max(n * from, pixel * to);
      // The last one gets the rest, so that the shares add up.
      final share = (pixel + 1) * to >= end ? left : covered * _whole ~/ from;
      left -= share;
      pixels.add(pixel);
      shares.add(share);
    }
    start[n + 1] = pixels.length;
  }
  return (
    start: start,
    from: Int32List.fromList(pixels),
    share: Int32List.fromList(shares),
  );
}
