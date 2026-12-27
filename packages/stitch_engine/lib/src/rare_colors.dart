import 'pattern.dart';
import 'rgb.dart';

/// A suggestion to replace a colour that is hardly used.
typedef RareColor = ({StitchColor color, int count, StitchColor replacement});

/// The colours with at most [threshold] stitches, darkest first, each with the
/// most suitable of the other colours. Empty if every colour is rare.
List<RareColor> findRareColors(StitchPattern pattern, int threshold) {
  final uses = pattern.uses();
  final counts = pattern.stitchCounts();
  final common = [
    for (final MapEntry(key: color, value: n) in counts.entries)
      if (n > threshold) color,
  ];
  if (common.isEmpty) return const [];
  final rare = [
    for (final MapEntry(key: color, value: n) in counts.entries)
      // Lines, knots and beads are only there because someone wanted them.
      if (n <= threshold &&
          uses[color]!.lines + uses[color]!.knots + uses[color]!.beads == 0)
        (color: color, count: n, replacement: _closest(color.color, common)),
  ];
  return rare
    ..sort((a, b) => a.color.color.intensity - b.color.color.intensity);
}

/// The nearest of [colors], preferring one with a similar hue if it's not too
/// far away.
StitchColor _closest(Rgb color, List<StitchColor> colors) {
  StitchColor? nearest(Iterable<StitchColor> options, int limit) {
    StitchColor? best;
    for (final option in options) {
      final distance = color.classicDistance(option.color);
      if (distance < limit) {
        limit = distance;
        best = option;
      }
    }
    return best;
  }

  return nearest(colors.where((c) => c.color.family == color.family), 100) ??
      nearest(colors, 766)!;
}
