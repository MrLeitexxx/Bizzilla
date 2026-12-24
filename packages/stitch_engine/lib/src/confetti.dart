import 'dart:typed_data';

import 'pattern.dart';

/// How different a group must be from everything around it to count as a
/// detail, such as the light in an eye. From 0 to 765.
const detailDistance = 150;

/// Finds groups of at most [largest] stitches that have no neighbour of the
/// same colour, and gives them the colour next to them that is most like their
/// own. Stitches that only touch at a corner count as neighbours too, which
/// keeps thin slanted lines.
///
/// Returns the new colour of each stitch that changes. With [keepDetails],
/// groups that stand out stay as they are. With [within], only those squares
/// change.
Map<int, StitchColor> removeConfetti(
  StitchPattern pattern,
  int largest, {
  bool keepDetails = true,
  Set<int>? within,
}) {
  final StitchPattern(:width, :height, :palette) = pattern;
  final cells = Uint16List.fromList(pattern.cells);

  void eachNeighbor(int cell, void Function(int cell) visit) {
    final (x, y) = (cell % width, cell ~/ width);
    for (var j = y == 0 ? 0 : y - 1; j <= y + 1 && j < height; j++) {
      for (var i = x == 0 ? 0 : x - 1; i <= x + 1 && i < width; i++) {
        if (i != x || j != y) visit(j * width + i);
      }
    }
  }

  /// The colour to give [group], or 0 to leave it.
  int replacementFor(List<int> group) {
    final own = cells[group.first];
    final around = <int, int>{};
    for (final cell in group) {
      eachNeighbor(cell, (next) {
        final value = cells[next];
        if (value != own && value != 0) {
          around.update(value, (n) => n + 1, ifAbsent: () => 1);
        }
      });
    }
    var best = 0;
    var nearest = keepDetails ? detailDistance : 1 << 30;
    for (final MapEntry(key: value, value: count) in around.entries) {
      final distance = palette[own - 1].color.classicDistance(
        palette[value - 1].color,
      );
      if (distance < nearest ||
          distance == nearest && best != 0 && count > around[best]!) {
        nearest = distance;
        best = value;
      }
    }
    return best;
  }

  // The smallest groups first, so that they join what is around them. That can
  // make the next ones large enough to stay.
  final stack = <int>[];
  for (var limit = 1; limit <= largest; limit++) {
    // Each change makes one group fewer, so this ends.
    for (var changed = true; changed;) {
      changed = false;
      final seen = Uint8List(cells.length);
      for (var start = 0; start < cells.length; start++) {
        if (seen[start] != 0 || cells[start] == 0) continue;
        final value = cells[start];
        final group = <int>[];
        seen[start] = 1;
        stack.add(start);
        while (stack.isNotEmpty) {
          final cell = stack.removeLast();
          // One more than the limit is enough to know that it stays.
          if (group.length <= limit) group.add(cell);
          eachNeighbor(cell, (next) {
            if (seen[next] == 0 && cells[next] == value) {
              seen[next] = 1;
              stack.add(next);
            }
          });
        }
        if (group.length > limit) continue;
        if (within != null && !group.every(within.contains)) continue;
        final replacement = replacementFor(group);
        if (replacement == 0) continue;
        for (final cell in group) {
          cells[cell] = replacement;
        }
        changed = true;
      }
    }
  }
  return {
    for (var cell = 0; cell < cells.length; cell++)
      if (cells[cell] != pattern.cells[cell]) cell: palette[cells[cell] - 1],
  };
}
