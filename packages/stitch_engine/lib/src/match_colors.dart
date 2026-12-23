import 'dart:typed_data';

import 'rgb.dart';
import 'rgb_image.dart';

/// Called now and then during slow work, with a value from 0 to 1.
typedef OnProgress = void Function(double done);

/// A picture in which every pixel has one of a fixed list of colours.
class MatchedImage {
  MatchedImage._(this.width, this.height, this.colors, this.indexes);

  final int width;
  final int height;
  final List<Rgb> colors;

  /// For each pixel, the position of its colour in [colors].
  final Uint16List indexes;
}

/// Gives every pixel of [image] the nearest of [colors]. If several are
/// equally near, the first one wins.
MatchedImage matchColors(
  RgbImage image,
  List<Rgb> colors, {
  OnProgress? onProgress,
}) {
  final nearest = NearestColor(colors);
  final indexes = Uint16List(image.pixelCount);
  // One entry per possible colour, 0 if not yet known. Photos have hundreds of
  // thousands of colours, so this is much faster than a map.
  final known = Uint16List(1 << 24);
  for (var i = 0, y = 0; y < image.height; y++) {
    if (y % 64 == 0) onProgress?.call(y / image.height);
    for (var x = 0; x < image.width; x++, i++) {
      final color = image[i];
      var found = known[color.value];
      if (found == 0) known[color.value] = found = nearest.indexOf(color) + 1;
      indexes[i] = found - 1;
    }
  }
  return MatchedImage._(image.width, image.height, colors, indexes);
}

/// Finds the nearest of a list of colours. If several are equally near, the
/// first one wins.
class NearestColor {
  NearestColor(List<Rgb> colors)
    : _index = Uint16List(colors.length),
      _r = Uint8List(colors.length),
      _g = Uint8List(colors.length),
      _b = Uint8List(colors.length),
      _intensity = Uint16List(colors.length) {
    if (colors.isEmpty || colors.length >= 0xffff) {
      throw ArgumentError('Cannot match with ${colors.length} colours');
    }
    final order = List.generate(colors.length, (i) => i)
      ..sort((a, b) => colors[a].intensity - colors[b].intensity);
    for (final (at, i) in order.indexed) {
      _index[at] = i;
      _r[at] = colors[i].r;
      _g[at] = colors[i].g;
      _b[at] = colors[i].b;
      _intensity[at] = colors[i].intensity;
    }
  }

  // The colours from dark to light, with their positions in the list.
  final Uint16List _index;
  final Uint8List _r, _g, _b;
  final Uint16List _intensity;

  int indexOf(Rgb color) {
    final r = color.r, g = color.g, b = color.b;
    final intensity = r + g + b;
    var low = 0, high = _intensity.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (_intensity[middle] < intensity) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    var best = 0;
    var smallest = 1 << 30;
    // Look at lighter and darker colours in turn, starting with the most
    // similar. Colours are at least as far apart as their intensities, so a
    // direction is finished once those differ by more than the best distance.
    var up = high, down = high - 1;
    var goUp = up < _intensity.length, goDown = down >= 0;
    while (goUp || goDown) {
      if (goUp) {
        if (_intensity[up] - intensity > smallest) {
          goUp = false;
        } else {
          final distance =
              (r - _r[up]).abs() + (g - _g[up]).abs() + (b - _b[up]).abs();
          if (distance < smallest ||
              distance == smallest && _index[up] < best) {
            smallest = distance;
            best = _index[up];
          }
          goUp = ++up < _intensity.length;
        }
      }
      if (goDown) {
        if (intensity - _intensity[down] > smallest) {
          goDown = false;
        } else {
          final distance =
              (r - _r[down]).abs() +
              (g - _g[down]).abs() +
              (b - _b[down]).abs();
          if (distance < smallest ||
              distance == smallest && _index[down] < best) {
            smallest = distance;
            best = _index[down];
          }
          goDown = --down >= 0;
        }
      }
    }
    return best;
  }
}
