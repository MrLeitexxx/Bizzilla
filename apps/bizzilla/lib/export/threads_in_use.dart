import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

/// A line of the thread list.
class ChartThreadInUse {
  const ChartThreadInUse(
    this.cell,
    this.color,
    this.number,
    this.name,
    this.use, [
    this.threadCount = 1,
  ]);

  /// How the squares of the chart refer to this colour.
  final int cell;
  final int color;

  /// Such as `DMC 310`, or the colour itself if it isn't a thread.
  final String number;
  final String name;

  final ColorUse use;

  /// More than one for a blend, which takes less of each.
  final int threadCount;

  /// The number of stitches, part stitches included.
  int get count => use.stitches;

  @override
  String toString() => '$number $name'.trimRight();
}

/// The colours that [chart] uses, in order of their numbers.
List<ChartThreadInUse> threadsInUse(Chart chart) {
  final uses = chart.countUses();
  final threads = [
    for (final (i, color) in chart.palette.indexed)
      if (uses[i + 1].isUsed) _describe(i + 1, color, uses[i + 1]),
  ];
  final keys = {
    for (final t in threads) t: _sortKey(chart.palette[t.cell - 1]),
  };
  int compare(ChartThreadInUse a, ChartThreadInUse b) {
    final (brandA, numberA, codeA) = keys[a]!;
    final (brandB, numberB, codeB) = keys[b]!;
    final byBrand = brandA.compareTo(brandB);
    if (byBrand != 0) return byBrand;
    final byNumber = numberA.compareTo(numberB);
    return byNumber != 0 ? byNumber : codeA.compareTo(codeB);
  }

  return threads..sort(compare);
}

ChartThreadInUse _describe(int cell, ChartColor color, ColorUse use) {
  if (color.threads.isEmpty) {
    final near = ThreadList.dmc.closestTo(Rgb.fromValue(color.color));
    final hex = color.color.toRadixString(16).padLeft(6, '0').toUpperCase();
    return ChartThreadInUse(
      cell,
      color.color,
      '#$hex',
      texts.similarTo('$near ${near.name}').trimRight(),
      use,
    );
  }
  return ChartThreadInUse(
    cell,
    color.color,
    color.threads.map((t) => t.number).join(' + '),
    color.threads
        .map((t) => t.name.trim().replaceAll(RegExp(' +'), ' '))
        .where((n) => n.isNotEmpty)
        .join(' + '),
    use,
    color.threads.length,
  );
}

/// Codes that aren't numbers, such as `B5200`, come last.
(String, int, String) _sortKey(ChartColor color) {
  final thread = color.threads.firstOrNull;
  if (thread == null) return ('~', color.color, '');
  return (thread.brand, int.tryParse(thread.code) ?? 1 << 30, thread.code);
}
