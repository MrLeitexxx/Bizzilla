import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;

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
  ColorMatching matching = ColorMatching.classic,
  OnProgress? onProgress,
}) {
  final indexOf = switch (matching) {
    ColorMatching.classic => NearestColor(colors).indexOf,
    ColorMatching.natural => NaturalNearestColor(colors).indexOf,
  };
  final indexes = Uint16List(image.pixelCount);
  // One entry per possible colour, 0 if not yet known. Photos have hundreds of
  // thousands of colours, so this is much faster than a map.
  final known = Uint16List(1 << 24);
  for (var i = 0, y = 0; y < image.height; y++) {
    if (y % 64 == 0) onProgress?.call(y / image.height);
    for (var x = 0; x < image.width; x++, i++) {
      final color = image[i];
      var found = known[color.value];
      if (found == 0) known[color.value] = found = indexOf(color) + 1;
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

/// Finds the colour that looks nearest to people, by its distance in OKLab.
/// See https://bottosson.github.io/posts/oklab/.
class NaturalNearestColor {
  NaturalNearestColor(List<Rgb> colors) {
    if (colors.isEmpty || colors.length >= 0xffff) {
      throw ArgumentError('Cannot match with ${colors.length} colours');
    }
    final labs = [for (final color in colors) toLab(color)];
    _index = List.generate(colors.length, (i) => i)
      ..sort((x, y) => labs[x].$1.compareTo(labs[y].$1));
    _lab = Float64List.fromList([
      for (final i in _index) ...[labs[i].$1, labs[i].$2, labs[i].$3],
    ]);
  }

  /// The colours from dark to light: their positions, and three values each.
  late final List<int> _index;
  late final Float64List _lab;

  int indexOf(Rgb color) {
    final (l, a, b) = toLab(color);
    var low = 0, high = _index.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (_lab[middle * 3] < l) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    // As in NearestColor, search outwards until the lightness alone differs
    // more than the best colour does.
    var best = -1;
    var smallest = double.infinity;
    for (final (start, step) in [(high, 1), (high - 1, -1)]) {
      for (var i = start; i >= 0 && i < _index.length; i += step) {
        final dl = _lab[i * 3] - l;
        if (dl * dl > smallest) break;
        final da = _lab[i * 3 + 1] - a, db = _lab[i * 3 + 2] - b;
        final distance = dl * dl + da * da + db * db;
        if (distance < smallest || distance == smallest && _index[i] < best) {
          smallest = distance;
          best = _index[i];
        }
      }
    }
    return best;
  }
}

/// How much light each value from 0 to 255 stands for, from 0 to 1.
double brightnessOf(int value) => _linear[value];

final _linear = Float64List.fromList([
  for (var i = 0; i < 256; i++)
    i <= 10 ? i / 255 / 12.92 : pow((i / 255 + 0.055) / 1.055, 2.4) as double,
]);

/// Lightness, green to red, and blue to yellow.
typedef LabColor = (double, double, double);

/// [color] in OKLab, where distances are as large as they look.
LabColor toLab(Rgb color) {
  final r = _linear[color.r], g = _linear[color.g], b = _linear[color.b];
  double root(double x) => pow(x, 1 / 3) as double;
  final l = root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}
