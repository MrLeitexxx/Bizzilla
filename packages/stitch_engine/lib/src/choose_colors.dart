import 'dart:typed_data';

import 'rgb.dart';
import 'rgb_image.dart';
import 'threads.dart';

/// Picks [count] colours that suit [image], in Cstitch's way: common colours
/// first, but not too alike.
///
/// The result starts with [picked], the user's own choices, which don't count
/// towards [count]. With [threads], every other colour is one of those
/// threads. There may be fewer colours than asked for.
List<Rgb> chooseColors(
  RgbImage image,
  int count, {
  List<Rgb> picked = const [],
  ThreadList? threads,
}) {
  // One counter per possible colour, which is much faster than a map.
  final counts = Uint32List(1 << 24);
  var distinct = 0;
  for (var i = 0; i < image.pixelCount; i++) {
    if (counts[image[i].value]++ == 0) distinct++;
  }
  final colors = Uint32List(distinct), colorCounts = Uint32List(distinct);
  for (var color = 0, at = 0; at < distinct; color++) {
    if (counts[color] == 0) continue;
    colors[at] = color;
    colorCounts[at++] = counts[color];
  }
  return _choose(colors, colorCounts, count, picked, threads);
}

/// As [chooseColors], for colours that have been counted already.
List<Rgb> chooseFromCounts(
  Map<Rgb, int> counts,
  int count, {
  List<Rgb> picked = const [],
  ThreadList? threads,
}) {
  final colors = Uint32List.fromList([
    for (final color in counts.keys) color.value,
  ])..sort();
  return _choose(
    colors,
    Uint32List.fromList([for (final c in colors) counts[Rgb.fromValue(c)]!]),
    count,
    picked,
    threads,
  );
}

/// The [colors] must be in ascending order.
List<Rgb> _choose(
  Uint32List colors,
  Uint32List counts,
  int count,
  List<Rgb> picked,
  ThreadList? threads,
) {
  if (colors.isEmpty) return [...picked];

  // Colours close to the same DMC thread support each other. Otherwise a large
  // smooth area, where no colour repeats, would count for nothing.
  final areas = Uint32List(colors.length);
  final areaCounts = <int, int>{};
  for (var i = 0; i < colors.length; i++) {
    final area = areas[i] = ThreadList.dmc
        .closestTo(Rgb.fromValue(colors[i]))
        .color
        .value;
    areaCounts[area] = (areaCounts[area] ?? 0) + counts[i];
  }

  final scores = Uint32List(colors.length);
  for (var i = 0; i < colors.length; i++) {
    scores[i] = counts[i] + areaCounts[areas[i]]!;
  }
  // The order of equal scores is arbitrary in Cstitch. Here it's fixed, so a
  // photo always gives the same colours.
  final order = _highestFirst(scores);

  final middle = scores[order[order.length ~/ 2]];
  final ranked = <({Rgb color, int score})>[];
  final seen = <Rgb>{};
  for (final at in order) {
    final color = switch (threads) {
      null => Rgb.fromValue(colors[at]),
      _ when threads == ThreadList.dmc => Rgb.fromValue(areas[at]),
      _ => threads.closestTo(Rgb.fromValue(colors[at])).color,
    };
    // Many colours lead to the same thread. Only the best score matters.
    if (threads == null || seen.add(color)) {
      ranked.add((color: color, score: scores[at]));
    }
  }

  final chosen = [...picked];
  final chosenSet = {...picked};
  final wanted = picked.length + count;
  var minScore = middle < 50 ? 0 : 50;

  // Start with very different colours, then allow them closer and closer.
  for (
    var separation = 90;
    separation >= 0 && chosen.length < wanted;
    separation -= separation > 10 ? 10 : 5
  ) {
    if (separation == 0) minScore = 0;
    final rejected = <Rgb>{};
    for (var i = 0; i < ranked.length && chosen.length < wanted; i++) {
      final candidate = ranked[i];
      if (candidate.score < minScore) break;
      var color = candidate.color;
      if (chosenSet.contains(color) || rejected.contains(color)) continue;
      if (chosen.any((c) => c.classicDistance(color) < separation)) {
        rejected.add(color);
        continue;
      }
      if (separation >= 10) {
        // Prefer a clearly more common colour if it looks nearly the same.
        final better = (candidate.score * 1.1).toInt();
        for (final other in ranked.take(i)) {
          if (other.score < better) break;
          if (other.color.classicDistance(color) <= 7 &&
              !chosenSet.contains(other.color)) {
            color = other.color;
            break;
          }
        }
      }
      chosen.add(color);
      chosenSet.add(color);
    }
  }
  return chosen;
}

/// The positions of [scores] from high to low. Equal scores keep their order.
///
/// A radix sort: it needs no numbers above 32 bits, which are slow on Android.
Uint32List _highestFirst(Uint32List scores) {
  const digits = 1 << 11;
  var from = Uint32List(scores.length), to = Uint32List(scores.length);
  for (var i = 0; i < from.length; i++) {
    from[i] = i;
  }
  for (var shift = 0; shift < 32; shift += 11) {
    int digit(int i) => digits - 1 - (scores[i] >> shift & (digits - 1));
    final next = Uint32List(digits + 1);
    for (final i in from) {
      next[digit(i) + 1]++;
    }
    for (var d = 0; d < digits; d++) {
      next[d + 1] += next[d];
    }
    for (final i in from) {
      to[next[digit(i)]++] = i;
    }
    (from, to) = (to, from);
  }
  return from;
}
