import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show ChartThread, ColorUse, Ornament, Quarters, StitchLine, StitchPoint;

import 'rgb.dart';
import 'threads.dart';

/// A colour used in a pattern, and whose thread it is, if any.
class StitchColor {
  const StitchColor(this.color, [this.brand, this.otherThreads = const []]);

  final Rgb color;
  final ThreadBrand? brand;

  /// Threads that this app has no list of, from a file by another program.
  /// Empty for any other colour.
  final List<ChartThread> otherThreads;

  /// Such as `Madeira 2400 Black`. Empty if there are none.
  String get otherName => otherThreads
      .map((thread) => '${thread.number} ${thread.name}'.trim())
      .join(' + ');

  /// The thread with this colour. Null for a free colour.
  Thread? get thread => switch (brand) {
    null => null,
    // Old projects can contain threads that the current list lacks.
    ThreadBrand.dmc =>
      ThreadList.dmc.withColor(color) ?? ThreadList.oldDmc.withColor(color),
    ThreadBrand.anchor => ThreadList.anchor.withColor(color),
  };

  @override
  bool operator ==(Object other) =>
      other is StitchColor &&
      other.color == color &&
      other.brand == brand &&
      (identical(other.otherThreads, otherThreads) ||
          other.otherName == otherName);

  @override
  int get hashCode => Object.hash(color, brand);

  @override
  String toString() =>
      thread?.toString() ??
      (otherThreads.isEmpty
          ? '#${color.value.toRadixString(16).padLeft(6, '0')}'
          : otherName);
}

/// A grid of stitches. To change one, use a `PatternEditor`.
class StitchPattern {
  StitchPattern(
    this.width,
    this.height,
    this.palette,
    this.cells, {
    Map<int, Quarters>? partStitches,
    Map<StitchLine, int>? backstitches,
    Map<StitchPoint, Ornament>? ornaments,
  }) : partStitches = partStitches ?? {},
       backstitches = backstitches ?? {},
       ornaments = ornaments ?? {} {
    if (width < 1 || height < 1 || cells.length != width * height) {
      throw ArgumentError(
        'A $width x $height pattern does not fit ${cells.length} stitches',
      );
    }
    if (cells.any((cell) => cell > palette.length)) {
      throw ArgumentError('A stitch has a colour that is not in the palette');
    }
  }

  /// Bare fabric.
  StitchPattern.empty(int width, int height)
    : this(width, height, [], Uint16List(width * height));

  final int width;
  final int height;

  /// May include colours that are no longer used. See [stitchCounts].
  final List<StitchColor> palette;

  /// For each square, row by row: 0 for bare fabric, otherwise the colour's
  /// position in [palette] plus 1.
  final Uint16List cells;

  /// What is in the squares that aren't stitched as a whole, by their position
  /// in [cells]. Those are normally bare there.
  final Map<int, Quarters> partStitches;

  /// The colour of each line, as its position in [palette] plus 1.
  final Map<StitchLine, int> backstitches;

  /// French knots and beads.
  final Map<StitchPoint, Ornament> ornaments;

  int cellAt(int x, int y) {
    RangeError.checkValidIndex(x, null, 'x', width);
    RangeError.checkValidIndex(y, null, 'y', height);
    return y * width + x;
  }

  /// The colour of square number [cell], or null for bare fabric.
  StitchColor? colorOf(int cell) =>
      cells[cell] == 0 ? null : palette[cells[cell] - 1];

  /// The four quarters of square number [cell].
  Quarters quartersOf(int cell) =>
      partStitches[cell] ?? Quarters.of(15, cells[cell]);

  /// The colours in use, and what for.
  Map<StitchColor, ColorUse> uses() {
    final uses = ColorUse.count(
      palette.length,
      cells,
      partStitches,
      backstitches,
      ornaments,
    );
    return {
      for (final (i, color) in palette.indexed)
        if (uses[i + 1].isUsed) color: uses[i + 1],
    };
  }

  /// The colours of full and part stitches, with their number of stitches.
  Map<StitchColor, int> stitchCounts() => {
    for (final MapEntry(key: color, value: use) in uses().entries)
      if (use.stitches > 0) color: use.stitches,
  };

  /// Whether there is anything besides full stitches.
  bool get hasDetails =>
      partStitches.isNotEmpty ||
      backstitches.isNotEmpty ||
      ornaments.isNotEmpty;

  bool get hasStitches => hasDetails || cells.any((cell) => cell != 0);

  StitchPattern copy() => StitchPattern(
    width,
    height,
    [...palette],
    Uint16List.fromList(cells),
    partStitches: {...partStitches},
    backstitches: {...backstitches},
    ornaments: {...ornaments},
  );
}
