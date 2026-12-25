import 'dart:math';
import 'dart:typed_data';

import 'rgb_image.dart';

/// How bright each pixel is, from 0 to 255.
Uint8List brightnessOf(RgbImage image) {
  final RgbImage(:bytes) = image;
  final result = Uint8List(image.pixelCount);
  for (var i = 0, at = 0; i < result.length; i++, at += 3) {
    result[i] =
        (bytes[at] * 77 + bytes[at + 1] * 150 + bytes[at + 2] * 29) >> 8;
  }
  return result;
}

/// Gives each pixel the [highest] or lowest value of the square around it that
/// reaches [reach] pixels each way.
Uint8List spread(
  Uint8List values,
  int width,
  int height,
  int reach, {
  required bool highest,
}) {
  final across = Uint8List(values.length);
  for (var y = 0; y < height; y++) {
    _spreadLine(values, across, y * width, 1, width, reach, highest);
  }
  final result = Uint8List(values.length);
  for (var x = 0; x < width; x++) {
    _spreadLine(across, result, x, width, height, reach, highest);
  }
  return result;
}

/// The method of van Herk, which takes as long for a large reach as for a
/// small one: the best value of a window is that of the end of one block and
/// the start of the next.
void _spreadLine(
  Uint8List from,
  Uint8List to,
  int start,
  int step,
  int length,
  int reach,
  bool highest,
) {
  final block = 2 * reach + 1;
  // Outside the picture there is nothing to choose.
  final padded = Uint8List(length + 2 * reach + block)
    ..fillRange(0, length + 2 * reach + block, highest ? 0 : 255);
  for (var i = 0; i < length; i++) {
    padded[i + reach] = from[start + i * step];
  }
  int best(int a, int b) => highest ? max(a, b) : min(a, b);
  final forward = Uint8List(padded.length), back = Uint8List(padded.length);
  for (var i = 0; i < padded.length; i++) {
    forward[i] = i % block == 0 ? padded[i] : best(forward[i - 1], padded[i]);
  }
  for (var i = padded.length - 1; i >= 0; i--) {
    back[i] = i == padded.length - 1 || i % block == block - 1
        ? padded[i]
        : best(back[i + 1], padded[i]);
  }
  for (var i = 0; i < length; i++) {
    to[start + i * step] = best(back[i], forward[i + block - 1]);
  }
}

/// Wears the marked areas of [mask] down to lines of one pixel, without
/// breaking them. This is the method of Zhang and Suen.
void thin(Uint8List mask, int width, int height) {
  // Clockwise, from the pixel above.
  final around = [
    -width,
    -width + 1,
    1,
    width + 1,
    width,
    width - 1,
    -1,
    -width - 1,
  ];
  // Every pixel must have neighbours all around.
  for (var x = 0; x < width; x++) {
    mask[x] = mask[(height - 1) * width + x] = 0;
  }
  for (var y = 0; y < height; y++) {
    mask[y * width] = mask[(y + 1) * width - 1] = 0;
  }
  bool canGo(int i, bool first) {
    var marked = 0, starts = 0;
    for (var k = 0; k < 8; k++) {
      final here = mask[i + around[k]];
      marked += here;
      if (here == 0 && mask[i + around[(k + 1) % 8]] == 1) starts++;
    }
    if (marked < 2 || marked > 6 || starts != 1) return false;
    final up = mask[i - width], down = mask[i + width];
    final right = mask[i + 1], left = mask[i - 1];
    return first
        ? up * right * down == 0 && right * down * left == 0
        : up * right * left == 0 && up * down * left == 0;
  }

  var active = [
    for (var i = 0; i < mask.length; i++)
      if (mask[i] != 0) i,
  ];
  for (var changed = true; changed;) {
    changed = false;
    for (final first in const [true, false]) {
      final gone = [
        for (final i in active)
          if (mask[i] != 0 && canGo(i, first)) i,
      ];
      for (final i in gone) {
        mask[i] = 0;
      }
      changed = changed || gone.isNotEmpty;
    }
    active = [
      for (final i in active)
        if (mask[i] != 0) i,
    ];
  }
}

/// A line of neighbouring pixels between two ends or crossings.
class LinePath {
  const LinePath(this.pixels, this.crossings);
  final List<int> pixels;

  /// How many of its two ends join other lines.
  final int crossings;
}

/// Follows the lines in a [mask] that [thin] has worked on.
List<LinePath> tracePaths(Uint8List mask, int width) {
  /// The pixels that a line can go to from [i]. Not diagonally if it can go
  /// around the corner, or every step in a line would look like a crossing.
  List<int> next(int i) {
    final up = mask[i - width] != 0, down = mask[i + width] != 0;
    final left = mask[i - 1] != 0, right = mask[i + 1] != 0;
    return [
      if (up) i - width,
      if (right) i + 1,
      if (down) i + width,
      if (left) i - 1,
      if (!up && !right && mask[i - width + 1] != 0) i - width + 1,
      if (!down && !right && mask[i + width + 1] != 0) i + width + 1,
      if (!down && !left && mask[i + width - 1] != 0) i + width - 1,
      if (!up && !left && mask[i - width - 1] != 0) i - width - 1,
    ];
  }

  final pixels = [
    for (var i = 0; i < mask.length; i++)
      if (mask[i] != 0) i,
  ];
  final ways = Uint8List(mask.length);
  for (final i in pixels) {
    ways[i] = next(i).length;
  }
  final seen = Uint8List(mask.length);
  final paths = <LinePath>[];
  void follow(int start, int second) {
    final path = [start, second];
    var before = start, at = second;
    while (ways[at] == 2) {
      seen[at] = 1;
      final to = next(at).where((i) => i != before).firstOrNull;
      if (to == null || seen[to] != 0 && to != start) break;
      before = at;
      at = to;
      path.add(at);
      if (at == start) break;
    }
    paths.add(LinePath(path, [start, at].where((i) => ways[i] > 2).length));
  }

  for (final i in pixels) {
    if (ways[i] == 2) continue;
    for (final to in next(i)) {
      // Two ends or crossings side by side are found from both.
      if (ways[to] == 2 ? seen[to] == 0 : i < to) follow(i, to);
    }
  }
  // What is left goes round in circles.
  for (final i in pixels) {
    if (ways[i] != 2 || seen[i] != 0) continue;
    seen[i] = 1;
    follow(i, next(i).first);
  }
  return paths;
}
