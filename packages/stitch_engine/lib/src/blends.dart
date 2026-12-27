import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show ChartThread, ColorMatching;

import 'match_colors.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'threads.dart';

/// How stitches look with one strand of each colour, from a distance. Light
/// mixes there, not paint.
Rgb mixColors(Rgb a, Rgb b) {
  int mix(int a, int b) {
    final light = (brightnessOf(a) + brightnessOf(b)) / 2;
    final value = light <= 0.0031308
        ? light * 12.92
        : 1.055 * pow(light, 1 / 2.4) - 0.055;
    return (value * 255).round().clamp(0, 255);
  }

  return Rgb(mix(a.r, b.r), mix(a.g, b.g), mix(a.b, b.b));
}

/// One strand each of [a] and [b] in the same needle, in either order. Just the
/// thread itself if both are the same.
StitchColor blendOf(Thread a, Thread b) {
  if (a.brand == b.brand && a.code == b.code) {
    return StitchColor(a.color, a.brand);
  }
  int place(Thread thread) =>
      thread.brand.index << 16 |
      ThreadList.of(thread.brand).threads.indexOf(thread);
  final threads = place(a) <= place(b) ? [a, b] : [b, a];
  return StitchColor(mixColors(a.color, b.color), null, [
    for (final thread in threads)
      ChartThread(
        brand: thread.brand.label,
        code: thread.code,
        name: thread.name,
        strands: 1,
      ),
  ]);
}

/// The threads of a blend. Null for any other colour, and if this app doesn't
/// have one of them.
List<Thread>? threadsOfBlend(StitchColor color) {
  if (color.otherThreads.length < 2) return null;
  final threads = [
    for (final thread in color.otherThreads)
      if (ThreadBrand.values.where((b) => b.label == thread.brand).firstOrNull
          case final brand?)
        ?ThreadList.of(brand).withCode(thread.code),
  ];
  return threads.length == color.otherThreads.length ? threads : null;
}

/// Very different threads make a speckled surface instead of a new colour.
bool _goTogether(LabColor a, LabColor b) => _distance(a, b) < 0.2;

double _distance(LabColor a, LabColor b) {
  final (l, green, blue) = (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
  return sqrt(l * l + green * green + blue * blue);
}

/// Every two of [threads] that go well together.
Iterable<(Thread, Thread)> _pairs(List<Thread> threads) sync* {
  final labs = [for (final thread in threads) toLab(thread.color)];
  for (var i = 0; i < threads.length; i++) {
    for (var j = i + 1; j < threads.length; j++) {
      if (_goTogether(labs[i], labs[j])) yield (threads[i], threads[j]);
    }
  }
}

/// The two of [threads] whose blend looks most like [color]. Null if there are
/// no two that go together.
(Thread, Thread)? nearestBlend(Rgb color, ThreadList threads) {
  final wanted = toLab(color);
  (Thread, Thread)? best;
  var smallest = double.infinity;
  for (final pair in _pairs(threads.threads)) {
    final mixed = toLab(mixColors(pair.$1.color, pair.$2.color));
    final distance = _distance(mixed, wanted);
    if (distance < smallest) {
      smallest = distance;
      best = pair;
    }
  }
  return best;
}

/// Up to [count] blends of threads with [colors], which are all in [threads],
/// that bring those closest to [image]. They need no other threads.
List<StitchColor> chooseBlends(
  RgbImage image,
  List<Rgb> colors,
  int count, {
  required ThreadList threads,
  ColorMatching matching = ColorMatching.classic,
}) {
  if (count < 1) return const [];
  final distance = switch (matching) {
    ColorMatching.classic => (
      _Shade a,
      _Shade b,
    ) => a.color.classicDistance(b.color).toDouble(),
    ColorMatching.natural => (_Shade a, _Shade b) => _distance(a.lab, b.lab),
  };
  final shades = _shadesOf(image);
  final known = [for (final color in colors) _Shade(color, 0)];

  // How far each part of the photo is from its nearest thread, and how much of
  // it each thread is the nearest to.
  final left = Float64List(shades.length);
  final used = List.filled(known.length, 0);
  for (final (i, shade) in shades.indexed) {
    var nearest = 0;
    var smallest = double.infinity;
    for (final (j, color) in known.indexed) {
      final d = distance(shade, color);
      if (d < smallest) {
        smallest = d;
        nearest = j;
      }
    }
    left[i] = smallest;
    used[nearest] += shade.count;
  }
  // With every thread of a brand, trying all pairs would take too long.
  final order = [
    for (final (i, count) in used.indexed)
      if (count > 0) i,
  ]..sort((a, b) => used[b] - used[a]);
  final candidates = <(_Shade, StitchColor)>[];
  final seen = {...colors};
  for (final (a, b) in _pairs([
    for (final i in order.take(120)) ?threads.withColor(colors[i]),
  ])) {
    final blend = blendOf(a, b);
    // Each colour can be only one thing.
    if (seen.add(blend.color)) candidates.add((_Shade(blend.color, 0), blend));
  }

  double gainOf(_Shade candidate) {
    var gain = 0.0;
    for (final (i, shade) in shades.indexed) {
      final better = left[i] - distance(shade, candidate);
      if (better > 0) gain += better * shade.count;
    }
    return gain;
  }

  final ranked = [
    for (final (shade, blend) in candidates)
      (gain: gainOf(shade), shade: shade, blend: blend),
  ]..sort((a, b) => b.gain.compareTo(a.gain));
  final chosen = <StitchColor>[];
  while (chosen.length < count && ranked.isNotEmpty) {
    // Others were chosen since, so it may help less now, but never more.
    final (gain: _, :shade, :blend) = ranked.removeAt(0);
    final gain = gainOf(shade);
    if (gain <= 0) continue;
    if (ranked.isNotEmpty && gain < ranked.first.gain) {
      final at = ranked.indexWhere((other) => other.gain <= gain);
      ranked.insert(at < 0 ? ranked.length : at, (
        gain: gain,
        shade: shade,
        blend: blend,
      ));
      continue;
    }
    chosen.add(blend);
    for (final (i, part) in shades.indexed) {
      left[i] = min(left[i], distance(part, shade));
    }
  }
  return chosen;
}

/// A colour, and how many pixels have about that one.
class _Shade {
  _Shade(this.color, this.count) : lab = toLab(color);

  final Rgb color;
  final int count;
  final LabColor lab;
}

/// The colours of [image], with those that are nearly the same as one.
List<_Shade> _shadesOf(RgbImage image) {
  const sides = 1 << 12;
  final counts = Uint32List(sides);
  final r = Float64List(sides), g = Float64List(sides), b = Float64List(sides);
  for (var i = 0; i < image.pixelCount; i++) {
    final color = image[i];
    final at = color.r >> 4 << 8 | color.g >> 4 << 4 | color.b >> 4;
    counts[at]++;
    r[at] += color.r;
    g[at] += color.g;
    b[at] += color.b;
  }
  return [
    for (var i = 0; i < sides; i++)
      if (counts[i] > 0)
        _Shade(
          Rgb(
            (r[i] / counts[i]).round(),
            (g[i] / counts[i]).round(),
            (b[i] / counts[i]).round(),
          ),
          counts[i],
        ),
  ];
}
