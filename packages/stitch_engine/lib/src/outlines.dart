import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart' show StitchLine;

import 'rgb.dart';
import 'rgb_image.dart';
import 'stitch_pixels.dart';
import 'thin_lines.dart';

/// The thin dark lines of a picture, as backstitches.
class Outlines {
  const Outlines(this.lines, this.without, this.touched);

  /// The colour that each line has in the picture.
  final Map<StitchLine, Rgb> lines;

  /// The picture with the lines taken out, so that they aren't stitched twice.
  final RgbImage without;

  /// The squares that had a line in them.
  final Set<int> touched;
}

/// What to accept at each strength: how much darker than its surroundings a
/// line must be, out of 255, how long, in squares, together with the lines that
/// it joins, and how wide, in squares. Wider ones look better as full stitches,
/// and in a busy picture they are often no lines at all.
const _limits = [
  (depth: 80, length: 14.0, width: 0.5),
  (depth: 62, length: 9.0, width: 0.6),
  (depth: 46, length: 5.0, width: 0.6),
  (depth: 34, length: 3.0, width: 0.8),
  (depth: 24, length: 2.0, width: 0.8),
];

/// Finds drawn lines in [pixels]. A higher [strength], from 1 to 5, finds more
/// of them, but also more that aren't really lines.
Outlines findOutlines(StitchPixels pixels, int strength) {
  final StitchPixels(:image, :side) = pixels;
  final RgbImage(:width, :height) = image;
  final limits = _limits[strength - 1];
  final brightness = brightnessOf(image);
  // Lightening and then darkening the picture removes whatever is thin and
  // dark, and nothing else.
  final reach = max(1, (limits.width * side / 2).floor());
  final around = spread(
    spread(brightness, width, height, reach, highest: true),
    width,
    height,
    reach,
    highest: false,
  );
  // Faint parts may join clear ones, so ask for less here than below.
  final mask = Uint8List(brightness.length);
  for (var i = 0; i < mask.length; i++) {
    if (around[i] - brightness[i] > limits.depth * 0.6) mask[i] = 1;
  }
  thin(mask, width, height);

  final fitted = <_Fitted>[];
  for (final path in tracePaths(mask, width)) {
    final length = path.pixels.length / side;
    // Loose ends that stick out of another line are only a blot in it.
    if (length < const [2, 1.5, 0.4][path.crossings]) continue;
    final depths = [for (final i in path.pixels) around[i] - brightness[i]]
      ..sort();
    if (depths[depths.length ~/ 2] < limits.depth) continue;
    final lines = _fit(path.pixels, width, side);
    if (lines.isNotEmpty) fitted.add(_Fitted(path.pixels, lines));
  }

  final lines = <StitchLine, Rgb>{};
  final kept = Uint8List(mask.length);
  for (final group in _connected(fitted)) {
    final found = {for (final path in group) ...path.lines};
    final length = found.fold(0.0, (sum, line) => sum + line.length);
    if (length < limits.length) continue;
    // One colour for lines that belong together, however faint in places.
    final color = _colorOf(image, [for (final path in group) ...path.pixels]);
    for (final line in _withoutTriangles(found)) {
      lines[line] = color;
    }
    for (final i in group.expand((path) => path.pixels)) {
      kept[i] = 1;
    }
  }
  final near = spread(kept, width, height, reach, highest: true);
  for (var i = 0; i < near.length; i++) {
    if (around[i] - brightness[i] <= limits.depth / 4) near[i] = 0;
  }
  // The pixels beside a line often have some of its colour too.
  final gone = spread(near, width, height, 1, highest: true);
  final holes = [
    for (var i = 0; i < gone.length; i++)
      if (gone[i] != 0) i,
  ];
  return Outlines(lines, _fill(image, holes), {
    for (final i in holes)
      i ~/ width ~/ side * pixels.columns + i % width ~/ side,
  });
}

class _Fitted {
  _Fitted(this.pixels, this.lines);
  final List<int> pixels;
  final Set<StitchLine> lines;
}

/// The backstitches from corner to corner that follow [path] most closely.
Set<StitchLine> _fit(List<int> path, int width, int side) {
  // A few points for each square are enough.
  final step = max(1, side ~/ 3);
  final points = [
    for (var i = 0; i < path.length - 1; i += step) path[i],
    path.last,
  ];
  final x = [for (final i in points) (i % width + 0.5) / side];
  final y = [for (final i in points) (i ~/ width + 0.5) / side];
  final last = points.length - 1;
  // Corners that the line could go through near each point.
  final corners = [
    for (var i = 0; i <= last; i++)
      if (i == 0 || i == last)
        // Lines that meet must end at the same corner.
        [Point(x[i].round(), y[i].round())]
      else
        [
          for (final cx in {x[i].floor(), x[i].ceil()})
            for (final cy in {y[i].floor(), y[i].ceil()})
              if (pow(cx - x[i], 2) + pow(cy - y[i], 2) < 0.5) Point(cx, cy),
        ],
  ];

  /// How far the points from [i] to [j] are from the line between [a] and [b].
  /// Points beyond its ends count too, or lines would turn back on themselves.
  double cost(int i, int j, Point<int> a, Point<int> b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final square = dx * dx + dy * dy;
    // Few long stitches are better than many short ones.
    var sum = 0.12;
    for (var k = i; k <= j; k++) {
      final px = x[k] - a.x, py = y[k] - a.y;
      final along = ((px * dx + py * dy) / square).clamp(0.0, 1.0);
      final offX = px - along * dx, offY = py - along * dy;
      sum += offX * offX + offY * offY;
    }
    return sum;
  }

  // The cheapest way to each corner, and where it comes from.
  final costs = [
    for (final options in corners) List.filled(options.length, double.infinity),
  ];
  final from = [
    for (final options in corners) List.filled(options.length, (-1, -1)),
  ];
  costs[0][0] = 0;
  for (var j = 1; j <= last; j++) {
    for (final (b, end) in corners[j].indexed) {
      for (var i = max(0, j - 8); i < j; i++) {
        for (final (a, start) in corners[i].indexed) {
          if (costs[i][a] >= costs[j][b]) continue;
          final dx = (end.x - start.x).abs(), dy = (end.y - start.y).abs();
          if (dx > 2 || dy > 2 || dx + dy == 0) continue;
          final total = costs[i][a] + cost(i, j, start, end);
          if (total < costs[j][b]) {
            costs[j][b] = total;
            from[j][b] = (i, a);
          }
        }
      }
    }
  }
  if (costs[last][0].isInfinite) return {};
  final way = <(int, Point<int>)>[];
  for (var (j, b) = (last, 0); j >= 0; (j, b) = from[j][b]) {
    way.add((j, corners[j][b]));
  }
  _smooth(way, (a, b) => cost(b.$1, a.$1, b.$2, a.$2));

  final lines = <StitchLine>{};
  for (var k = 1; k < way.length; k++) {
    final (start, end) = (way[k - 1].$2, way[k].$2);
    final dx = end.x - start.x, dy = end.y - start.y;
    // A line that passes a corner is stitched in two parts.
    final parts = dx.gcd(dy);
    for (var k = 0; k < parts; k++) {
      lines.add(
        StitchLine(
          start.x + dx ~/ parts * k,
          start.y + dy ~/ parts * k,
          start.x + dx ~/ parts * (k + 1),
          start.y + dy ~/ parts * (k + 1),
        ),
      );
    }
  }
  return lines;
}

/// Leaves out corners where the [way] turns sharply back, or that stick out of
/// a straight line, unless the photo really has a point there.
void _smooth(
  List<(int, Point<int>)> way,
  double Function((int, Point<int>), (int, Point<int>)) cost,
) {
  Point<int> stepTo(int k) => way[k].$2 - way[k - 1].$2;
  bool isParallel(Point<int> a, Point<int> b) =>
      a.x * b.y == a.y * b.x && a.x * b.x + a.y * b.y > 0;
  for (var k = 1; k < way.length - 1;) {
    final (a, b, c) = (way[k - 1], way[k], way[k + 1]);
    final before = a.$2 - b.$2, after = c.$2 - b.$2, across = c.$2 - a.$2;
    final along = before.x * after.x + before.y * after.y;
    final isSharp = along > 0.7 * before.magnitude * after.magnitude;
    final isTooth =
        along >= 0 &&
        (k > 1 && isParallel(stepTo(k - 1), across) ||
            k < way.length - 2 && isParallel(stepTo(k + 2), across));
    final extra = isTooth
        ? 1.6
        : isSharp
        ? 1
        : 0;
    if (extra == 0 ||
        across.x.abs() > 2 ||
        across.y.abs() > 2 ||
        across.magnitude > 0 && cost(a, c) > cost(a, b) + cost(b, c) + extra) {
      k++;
      continue;
    }
    way.removeAt(k);
    if (across.magnitude == 0) way.removeAt(k);
    // The corner before may be a sharp one now.
    k = max(1, k - 1);
  }
}

/// The groups of [paths] whose lines meet.
List<List<_Fitted>> _connected(List<_Fitted> paths) {
  final parent = List.generate(paths.length, (i) => i);
  int rootOf(int i) {
    while (parent[i] != i) {
      i = parent[i] = parent[parent[i]];
    }
    return i;
  }

  final at = <(num, num), int>{};
  for (final (i, path) in paths.indexed) {
    for (final line in path.lines) {
      for (final corner in [(line.x1, line.y1), (line.x2, line.y2)]) {
        parent[rootOf(i)] = rootOf(at.putIfAbsent(corner, () => i));
      }
    }
  }
  final groups = <int, List<_Fitted>>{};
  for (final (i, path) in paths.indexed) {
    (groups[rootOf(i)] ??= []).add(path);
  }
  return groups.values.toList();
}

/// Leaves out diagonals where two other lines go around the corner.
Set<StitchLine> _withoutTriangles(Set<StitchLine> lines) {
  bool isExtra(StitchLine line) {
    final StitchLine(:x1, :y1, :x2, :y2) = line;
    if ((x1 - x2).abs() != 1 || (y1 - y2).abs() != 1) return false;
    return [(x1, y2), (x2, y1)].any(
      (corner) =>
          lines.contains(StitchLine(x1, y1, corner.$1, corner.$2)) &&
          lines.contains(StitchLine(corner.$1, corner.$2, x2, y2)),
    );
  }

  return {
    for (final line in lines)
      if (!isExtra(line)) line,
  };
}

/// The colour of a line through [pixels]. Where it's thin, the photo mixes it
/// with what is beside it, so this looks at its darker pixels.
Rgb _colorOf(RgbImage image, List<int> pixels) {
  int dark(int part) {
    final values = [for (final i in pixels) image.bytes[i * 3 + part]]..sort();
    return values[values.length ~/ 10];
  }

  return Rgb(dark(0), dark(1), dark(2));
}

/// Gives the pixels in [holes] the colours around them, from the edges inwards.
RgbImage _fill(RgbImage image, List<int> holes) {
  if (holes.isEmpty) return image;
  final RgbImage(:width, :height) = image;
  final bytes = Uint8List.fromList(image.bytes);
  final isHole = Uint8List(image.pixelCount);
  for (final i in holes) {
    isHole[i] = 1;
  }
  for (var left = holes; left.isNotEmpty;) {
    final filled = <int>[], later = <int>[];
    for (final i in left) {
      final x = i % width, y = i ~/ width;
      // One of them, not a mixture, which would be a new colour.
      final next = [
        if (x > 0) i - 1,
        if (x < width - 1) i + 1,
        if (y > 0) i - width,
        if (y < height - 1) i + width,
      ].where((next) => isHole[next] == 0).firstOrNull;
      if (next == null) {
        later.add(i);
        continue;
      }
      bytes.setRange(i * 3, i * 3 + 3, bytes, next * 3);
      filled.add(i);
    }
    // Nothing but holes.
    if (filled.isEmpty) break;
    for (final i in filled) {
      isHole[i] = 0;
    }
    left = later;
  }
  return RgbImage(width, height, bytes);
}
