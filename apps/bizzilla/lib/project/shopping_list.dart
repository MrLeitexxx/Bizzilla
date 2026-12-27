import 'package:bizzilla_format/bizzilla_format.dart' hide Fabric;
import 'package:stitch_engine/stitch_engine.dart';

import '../export/threads_in_use.dart';
import 'my_threads.dart';
import 'stitched_size.dart';

/// A thread that a pattern needs.
class NeededThread {
  const NeededThread(
    this.name,
    this.color,
    this.skeins, [
    this.brand,
    this.code = '',
  ]);

  /// Such as `DMC 310 Black`.
  final String name;
  final int color;
  final int skeins;

  /// Null for a colour that isn't a thread the app knows, which can't be in
  /// the user's own list.
  final ThreadBrand? brand;
  final String code;

  bool isIn(MyThreads mine) =>
      brand != null && mine.hasEnough(brand!, code, skeins);

  /// How many skeins to buy.
  int missingFrom(MyThreads mine) => switch (brand) {
    null => skeins,
    _ when isIn(mine) => 0,
    final brand => skeins - mine.skeinsOf(brand, code),
  };
}

typedef NeededBeads = ({String name, int color, int count});

/// What it takes to stitch [chart].
(List<NeededThread>, List<NeededBeads>) needsOf(Chart chart) {
  // Colours can share a thread, if they were blended in another program.
  final amounts = <String, double>{};
  final first = <String, NeededThread Function(int skeins)>{};
  final beads = <NeededBeads>[];
  for (final used in threadsInUse(chart)) {
    if (used.use.beads > 0) {
      beads.add((name: '$used', color: used.color, count: used.use.beads));
    }
    final amount = threadFor(used.use);
    if (amount == 0) continue;
    final threads = chart.palette[used.cell - 1].threads;
    if (threads.isEmpty) {
      amounts[used.number] = amount;
      first[used.number] = (skeins) =>
          NeededThread('$used', used.color, skeins);
    }
    final strands = threads.fold(0, (sum, thread) => sum + thread.strands);
    for (final thread in threads) {
      final key = thread.number;
      amounts[key] = (amounts[key] ?? 0) + amount * thread.strands / strands;
      first.putIfAbsent(key, () {
        final brand = ThreadBrand.values
            .where((brand) => brand.label == thread.brand)
            .firstOrNull;
        final known = brand == null
            ? null
            : ThreadList.of(brand).withCode(thread.code);
        return (skeins) => NeededThread(
          '${thread.number} ${thread.name}'.trimRight(),
          known?.color.value ?? used.color,
          skeins,
          known?.brand,
          thread.code,
        );
      });
    }
  }
  final perInch = chart.fabric.countPerInch.toDouble();
  return (
    [
      for (final MapEntry(:key, value: amount) in amounts.entries)
        first[key]!(skeinsFor(amount, perInch)),
    ],
    beads,
  );
}
