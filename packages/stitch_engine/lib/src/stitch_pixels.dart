import 'dart:math';
import 'dart:typed_data';

import 'rgb_image.dart';
import 'square_grid.dart';

/// A photo made smaller or larger, so that every stitch has the same number of
/// pixels. That makes work on large photos much faster, and in small ones it
/// makes thin lines easier to follow.
class StitchPixels {
  StitchPixels(this.image, this.side, this.columns, this.rows);

  /// The pixels along a side of a stitch, unless the pattern is very large.
  /// More don't give better results.
  static const goodSide = 10;

  /// A photo isn't made larger than this many pixels.
  static const _most = 5000000;

  /// The part of [photo] that [grid] covers.
  factory StitchPixels.of(RgbImage photo, SquareGrid grid) {
    final own = min(grid.stitchWidth, grid.stitchHeight).floor();
    final possible = sqrt(_most / (grid.columns * grid.rows)).floor();
    final side = min(goodSide, max(own, possible));
    final (width, height) = (grid.columns * side, grid.rows * side);
    final image = side > own
        ? _enlarge(photo, grid, width, height)
        : _shrink(photo, grid, width, height);
    return StitchPixels(image, side, grid.columns, grid.rows);
  }

  final RgbImage image;

  /// How many pixels each stitch is wide and tall.
  final int side;
  final int columns, rows;

  SquareGrid get grid =>
      SquareGrid.exact(image.width, image.height, columns, rows);
}

/// Gives each new pixel a mixture of the four that are nearest to it.
RgbImage _enlarge(RgbImage photo, SquareGrid grid, int width, int height) {
  final SquareGrid(:coveredWidth, :coveredHeight) = grid;
  final bytes = photo.bytes;
  final result = Uint8List(width * height * 3);

  /// Where the middle of new pixel [n] is, in 256ths of an old one.
  int placeOf(int n, int from, int to) =>
      ((2 * n + 1) * from * 128 ~/ to - 128).clamp(0, (from - 1) * 256);
  final left = Int32List(width), right = Int32List(width);
  final share = Int32List(width);
  for (var x = 0; x < width; x++) {
    final place = placeOf(x, coveredWidth, width);
    left[x] = (place >> 8) * 3;
    right[x] = min((place >> 8) + 1, coveredWidth - 1) * 3;
    share[x] = place & 255;
  }
  for (var y = 0, to = 0; y < height; y++) {
    final place = placeOf(y, coveredHeight, height);
    final top = (place >> 8) * photo.width * 3;
    final bottom = min((place >> 8) + 1, coveredHeight - 1) * photo.width * 3;
    final low = place & 255, high = 256 - low;
    for (var x = 0; x < width; x++) {
      final b = share[x], a = 256 - b;
      for (var l = left[x], r = right[x], end = l + 3; l < end; l++, r++) {
        final above = bytes[top + l] * a + bytes[top + r] * b;
        final below = bytes[bottom + l] * a + bytes[bottom + r] * b;
        result[to++] = (above * high + below * low) >> 16;
      }
    }
  }
  return RgbImage(width, height, result);
}

/// Gives each new pixel the average of the ones that it covers.
RgbImage _shrink(RgbImage photo, SquareGrid grid, int width, int height) {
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
