import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show
        CanvasChange,
        ChartThread,
        ColorUse,
        Ornament,
        Quarters,
        StitchLine,
        StitchPoint;

import 'rgb.dart';
import 'threads.dart';

/// A colour used in a pattern, and whose thread it is, if any.
class StitchColor {
  const StitchColor(this.color, [this.brand, this.otherThreads = const []]);

  final Rgb color;
  final ThreadBrand? brand;

  /// The threads of a blend, or one that this app has no list of, from a file
  /// by another program. Empty for any other colour.
  final List<ChartThread> otherThreads;

  /// Such as `Madeira 2400 Black`. Empty if there are none.
  String get otherName => otherThreads
      .map((thread) => '${thread.number} ${thread.name}'.trim())
      .join(' + ');

  /// The thread with this colour. Null for a free colour.
  Thread? get thread => switch (brand) {
    null => null,
    final brand => ThreadList.find(brand, color),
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

  /// The area with stitches, backstitches, French knots and beads, or null if
  /// there are none.
  Rectangle<int>? get stitchedArea {
    var (left, top, right, bottom) = (width, height, 0, 0);
    void add(num x1, num y1, num x2, num y2) {
      left = min(left, x1.floor());
      top = min(top, y1.floor());
      right = max(right, x2.ceil());
      bottom = max(bottom, y2.ceil());
    }

    for (var cell = 0; cell < cells.length; cell++) {
      if (cells[cell] == 0) continue;
      final (x, y) = (cell % width, cell ~/ width);
      add(x, y, x + 1, y + 1);
    }
    for (final cell in partStitches.keys) {
      final (x, y) = (cell % width, cell ~/ width);
      add(x, y, x + 1, y + 1);
    }
    for (final StitchLine(:x1, :y1, :x2, :y2) in backstitches.keys) {
      add(min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2));
    }
    for (final StitchPoint(:x, :y) in ornaments.keys) {
      add(x, y, x, y);
    }
    if (!hasStitches) return null;
    // A line or a knot on an edge has no width.
    if (left == right) right < width ? right++ : left--;
    if (top == bottom) bottom < height ? bottom++ : top--;
    return Rectangle(left, top, right - left, bottom - top);
  }

  /// The same with [change] at its sides, and without everything that no longer
  /// fits. Shares the palette with this one.
  StitchPattern resized(CanvasChange change) {
    if (!change.fits(width, height)) {
      throw ArgumentError('A $width x $height pattern cannot change so');
    }
    final CanvasChange(:left, :top) = change;
    final (newWidth, newHeight) = change.after((width, height));
    int? moved(int cell) {
      final (x, y) = (cell % width + left, cell ~/ width + top);
      return x < 0 || y < 0 || x >= newWidth || y >= newHeight
          ? null
          : y * newWidth + x;
    }

    final newCells = Uint16List(newWidth * newHeight);
    final from = max(0, -left), to = min(width, newWidth - left);
    for (var y = max(0, -top); y < min(height, newHeight - top); y++) {
      final row = (y + top) * newWidth;
      newCells.setRange(
        row + from + left,
        row + to + left,
        cells,
        y * width + from,
      );
    }
    return StitchPattern(
      newWidth,
      newHeight,
      palette,
      newCells,
      partStitches: {
        for (final MapEntry(key: cell, value: quarters) in partStitches.entries)
          ?moved(cell): quarters,
      },
      backstitches: {
        for (final MapEntry(key: line, value: color) in backstitches.entries)
          if (StitchLine(
                line.x1 + left,
                line.y1 + top,
                line.x2 + left,
                line.y2 + top,
              )
              case final to when to.fits(newWidth, newHeight))
            to: color,
      },
      ornaments: {
        for (final MapEntry(key: point, value: ornament) in ornaments.entries)
          if (StitchPoint(point.x + left, point.y + top) case final to
              when to.fits(newWidth, newHeight))
            to: ornament,
      },
    );
  }

  /// What would be lost with [change].
  ColorUse cutOffBy(CanvasChange change) {
    ColorUse all(StitchPattern pattern) =>
        pattern.uses().values.fold(ColorUse(), (sum, use) => sum..add(use));
    final (before, after) = (all(this), all(resized(change)));
    return ColorUse()
      ..full = before.full - after.full
      ..parts = before.parts - after.parts
      ..quarters = before.quarters - after.quarters
      ..lines = before.lines - after.lines
      ..length = before.length - after.length
      ..knots = before.knots - after.knots
      ..beads = before.beads - after.beads;
  }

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
