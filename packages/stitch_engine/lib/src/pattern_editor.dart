import 'dart:collection';
import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show
        CanvasChange,
        Ornament,
        OrnamentKind,
        Quarters,
        StitchLine,
        StitchPoint;

import 'choose_colors.dart';
import 'match_colors.dart';
import 'pattern.dart';
import 'piece.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'square.dart';
import 'square_grid.dart';
import 'threads.dart';

/// One step that can be undone: the squares it touched, and their contents
/// before and after.
class StitchEdit {
  StitchEdit(
    this.cells,
    this.before,
    this.after, {
    this.partStitches = const {},
    this.backstitches = const {},
    this.ornaments = const {},
    this.resize,
  });

  final Int32List cells;
  final Uint16List before;
  final Uint16List after;

  /// The squares whose part stitches changed, before and after.
  final Map<int, (Quarters, Quarters)> partStitches;

  /// The colours of lines before and after. 0 if there was none.
  final Map<StitchLine, (int, int)> backstitches;

  /// French knots and beads before and after. Null if there was none.
  final Map<StitchPoint, (Ornament?, Ornament?)> ornaments;

  /// How the size changes after all that. Null if it stays.
  final CanvasChange? resize;
}

/// Changes a pattern, and can undo every change.
///
/// Every method that edits returns whether anything changed. If not, there is
/// nothing to undo either.
class PatternEditor {
  /// Works on a copy, so [pattern] itself stays as it is.
  ///
  /// To continue earlier work, give the steps that led to [pattern] as [done]
  /// and the ones that were undone as [undone], the next to redo last. If the
  /// size has changed, [origin] is where the first square was at the start.
  PatternEditor(
    StitchPattern pattern, {
    List<StitchEdit> done = const [],
    List<StitchEdit> undone = const [],
    this._origin = const Point(0, 0),
  }) : _pattern = pattern.copy(),
       _done = [...done],
       _undone = [...undone] {
    for (final cell in this.pattern.cells) {
      _use(cell, 1);
    }
    for (final quarters in this.pattern.partStitches.values) {
      quarters.colors.forEach(_useOnce);
    }
    this.pattern.backstitches.values.forEach(_useOnce);
    for (final ornament in this.pattern.ornaments.values) {
      _useOnce(ornament.color);
    }
  }

  /// Another one after every change of the size.
  StitchPattern get pattern => _pattern;
  StitchPattern _pattern;

  /// Where the square is now that was the first when the pattern was made. May
  /// be outside, if it was cut off.
  Point<int> get origin => _origin;
  Point<int> _origin;

  final List<StitchEdit> _done;
  final List<StitchEdit> _undone;

  /// Oldest first.
  late final List<StitchEdit> done = UnmodifiableListView(_done);

  /// The next step to redo is the last one.
  late final List<StitchEdit> undone = UnmodifiableListView(_undone);

  /// How many squares, quarters of them, lines, knots and beads have each
  /// colour.
  final _uses = <int, int>{};

  bool get canUndo => _done.isNotEmpty;
  bool get canRedo => _undone.isNotEmpty;

  bool undo() {
    if (_done.isEmpty) return false;
    final edit = _done.removeLast();
    _undone.add(edit);
    _write(edit, undo: true);
    return true;
  }

  bool redo() {
    if (_undone.isEmpty) return false;
    final edit = _undone.removeLast();
    _done.add(edit);
    _write(edit);
    return true;
  }

  /// Gives [cells] a new colour, for drawing. Here and below, null stands for
  /// bare fabric.
  bool paint(Iterable<int> cells, StitchColor? color) {
    final value = _valueOf(color);
    return _applyWhole({for (final cell in cells) cell: value});
  }

  /// Gives each square its own colour.
  bool paintEach(Map<int, StitchColor?> colors) {
    final values = {for (final c in colors.values.toSet()) c: _valueOf(c)};
    return _applyWhole(
      colors.map((cell, color) => MapEntry(cell, values[color]!)),
    );
  }

  /// Stitches only the given corners of each square, which have a bit in the
  /// value. The rest of the square stays as it is, so that a full stitch
  /// becomes a three-quarter stitch if it loses a corner.
  bool paintParts(Map<int, int> corners, StitchColor? color) {
    final value = _valueOf(color);
    return _apply(
      partStitches: corners.map(
        (cell, corners) => MapEntry(
          cell,
          pattern
              .quartersOf(RangeError.checkValidIndex(cell, pattern.cells))
              .painted(corners, value),
        ),
      ),
    );
  }

  /// Draws backstitches, or removes them if [color] is null.
  bool drawLines(Iterable<StitchLine> lines, StitchColor? color) {
    final value = _valueOf(color);
    return _apply(
      backstitches: {
        for (final line in lines)
          if (line.fits(pattern.width, pattern.height)) line: value,
      },
    );
  }

  /// Puts a French knot or a bead at [point], instead of any that is there.
  bool putOrnament(StitchPoint point, OrnamentKind kind, StitchColor color) =>
      putOrnaments([point], kind, color);

  bool putOrnaments(
    Iterable<StitchPoint> points,
    OrnamentKind kind,
    StitchColor color,
  ) {
    final inside = [
      for (final point in points)
        if (point.fits(pattern.width, pattern.height)) point,
    ];
    if (inside.isEmpty) return false;
    final ornament = Ornament(kind, _valueOf(color));
    return _apply(ornaments: {for (final point in inside) point: ornament});
  }

  bool removeOrnaments(Iterable<StitchPoint> points) =>
      _apply(ornaments: {for (final point in points) point: null});

  /// Adds rows and columns at the sides, or cuts them off.
  bool resize(CanvasChange change) {
    if (change.isNone) return false;
    final StitchPattern(:width, :height, :cells, :partStitches) = pattern;
    if (!change.fits(width, height)) {
      throw ArgumentError('A $width x $height pattern cannot change so');
    }
    // First take out what is cut off, so that undoing can put it back.
    final CanvasChange(:left, :top, :right, :bottom) = change;
    final changes = _Changes();
    for (var cell = 0; cell < cells.length; cell++) {
      if (cells[cell] == 0 && !partStitches.containsKey(cell)) continue;
      final (x, y) = (cell % width, cell ~/ width);
      if (x >= -left && y >= -top && x < width + right && y < height + bottom) {
        continue;
      }
      changes.cells[cell] = 0;
      if (partStitches.containsKey(cell)) {
        changes.partStitches[cell] = Quarters.none;
      }
    }
    final (newWidth, newHeight) = change.after((width, height));
    bool stays(num x, num y) =>
        StitchPoint(x + left, y + top).fits(newWidth, newHeight);
    for (final line in pattern.backstitches.keys) {
      if (!stays(line.x1, line.y1) || !stays(line.x2, line.y2)) {
        changes.backstitches[line] = 0;
      }
    }
    for (final point in pattern.ornaments.keys) {
      if (!stays(point.x, point.y)) changes.ornaments[point] = null;
    }
    return _applyChanges(changes, change);
  }

  /// Leaves bare fabric in [area], and takes out everything inside it.
  bool clear(Rectangle<int> area) => _applyChanges(_clearing(area));

  /// Puts [piece] with its corner at [left] and [top]. If it was taken from
  /// somewhere, [from] becomes bare in the same step.
  bool place(Piece piece, int left, int top, {Rectangle<int>? from}) {
    final changes = from == null ? _Changes() : _clearing(from);
    final StitchPattern(:width, :height) = pattern;
    final values = {
      for (final color in piece.pattern.uses().keys) color: _valueOf(color),
    };
    int valueOf(int color) => values[piece.pattern.palette[color - 1]]!;
    final placed = piece.placedOn(pattern, left, top);
    for (final MapEntry(key: cell, value: color) in placed.entries) {
      changes
        ..cells[cell] = values[color]!
        ..partStitches[cell] = Quarters.none;
    }
    piece.pattern.partStitches.forEach((at, quarters) {
      final x = left + at % piece.width, y = top + at ~/ piece.width;
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final cell = y * width + x;
      var result = changes.cells.containsKey(cell)
          ? Quarters.of(15, changes.cells[cell]!)
          : pattern.quartersOf(cell);
      for (var i = 0; i < 4; i++) {
        if (quarters[i] != 0) {
          result = result.painted(1 << i, valueOf(quarters[i]));
        }
      }
      changes.partStitches[cell] = result;
    });
    piece.pattern.backstitches.forEach((line, color) {
      final moved = StitchLine(
        line.x1 + left,
        line.y1 + top,
        line.x2 + left,
        line.y2 + top,
      );
      if (moved.fits(width, height)) {
        changes.backstitches[moved] = valueOf(color);
      }
    });
    piece.pattern.ornaments.forEach((point, ornament) {
      final moved = StitchPoint(point.x + left, point.y + top);
      if (moved.fits(width, height)) {
        changes.ornaments[moved] = ornament.withColor(valueOf(ornament.color));
      }
    });
    return _applyChanges(changes);
  }

  _Changes _clearing(Rectangle<int> area) {
    final changes = _Changes();
    for (var y = area.top; y < area.bottom; y++) {
      for (var x = area.left; x < area.right; x++) {
        final cell = pattern.cellAt(x, y);
        changes.cells[cell] = 0;
        if (pattern.partStitches.containsKey(cell)) {
          changes.partStitches[cell] = Quarters.none;
        }
      }
    }
    for (final line in pattern.backstitches.keys) {
      if (isInside(line, area)) changes.backstitches[line] = 0;
    }
    for (final point in pattern.ornaments.keys) {
      if (isPointInside(point, area)) changes.ornaments[point] = null;
    }
    return changes;
  }

  /// Fills the area around [cell] that has the same colour. Squares that only
  /// touch at a corner aren't connected.
  bool fill(int cell, StitchColor? color) => fillAll([cell], color);

  /// Fills the areas around several squares in one step.
  bool fillAll(Iterable<int> starts, StitchColor? color) {
    final StitchPattern(:width, :cells, :partStitches) = pattern;
    final value = _valueOf(color);
    final found = <int>{};
    for (final start in starts) {
      RangeError.checkValidIndex(start, cells);
      final old = cells[start];
      final oldParts = partStitches[start];
      if (value == old && oldParts == null || !found.add(start)) continue;
      final toVisit = [start];
      while (toVisit.isNotEmpty) {
        final at = toVisit.removeLast();
        final x = at % width;
        for (final next in [
          if (x > 0) at - 1,
          if (x < width - 1) at + 1,
          if (at >= width) at - width,
          if (at + width < cells.length) at + width,
        ]) {
          if (cells[next] == old &&
              partStitches[next] == oldParts &&
              found.add(next)) {
            toVisit.add(next);
          }
        }
      }
    }
    return found.isNotEmpty && _applyWhole({for (final at in found) at: value});
  }

  /// Replaces colours everywhere, all in one step.
  bool replaceColors(Map<StitchColor, StitchColor?> replacements) {
    final values = <int, int>{
      for (final MapEntry(key: from, value: to) in replacements.entries)
        ?_find(from): _valueOf(to),
    };
    final StitchPattern(:cells, :partStitches, :backstitches, :ornaments) =
        pattern;
    return _apply(
      cells: {
        for (var cell = 0; cell < cells.length; cell++)
          cell: ?values[cells[cell]],
      },
      partStitches: {
        for (final MapEntry(key: cell, value: quarters) in partStitches.entries)
          cell: quarters.mapped((color) => values[color] ?? color),
      },
      backstitches: {
        for (final MapEntry(key: line, value: color) in backstitches.entries)
          line: ?values[color],
      },
      ornaments: {
        for (final MapEntry(key: point, value: ornament) in ornaments.entries)
          if (values[ornament.color] case final color?)
            point: color == 0 ? null : ornament.withColor(color),
      },
    );
  }

  /// Gives [cells] new colours that follow the photo more closely, using up to
  /// [colorCount] colours. A square keeps its colour if that suits it better.
  bool addDetail(
    RgbImage photo,
    SquareGrid grid,
    Iterable<int> cells,
    int colorCount, {
    ThreadList? threads,
  }) {
    if (grid.width != pattern.width ||
        grid.height != pattern.height ||
        grid.coveredWidth > photo.width ||
        grid.coveredHeight > photo.height) {
      throw ArgumentError('The photo does not belong to this pattern');
    }
    // Squares that were added later have no part of the photo.
    final marked = {
      for (final cell in cells)
        if (grid.pixelsOf(cell).width > 0) cell,
    };
    if (marked.isEmpty) return false;
    Iterable<Rgb> pixels(int cell) sync* {
      final square = grid.pixelsOf(cell);
      for (var y = square.top; y < square.bottom; y++) {
        for (var x = square.left; x < square.right; x++) {
          yield photo[y * photo.width + x];
        }
      }
    }

    final counts = <Rgb, int>{};
    for (final cell in marked) {
      for (final color in pixels(cell)) {
        counts.update(color, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final colors = chooseFromCounts(counts, colorCount, threads: threads);
    if (colors.isEmpty) return false;
    final nearest = NearestColor(colors);

    final result = <int, StitchColor>{};
    for (final cell in marked) {
      final square = grid.pixelsOf(cell);
      int distance(Rgb color, int limit) =>
          squareDistance(photo, square, color, limit);
      late Rgb best;
      var smallest = 1 << 30;
      for (final i in {for (final p in pixels(cell)) nearest.indexOf(p)}) {
        final sum = distance(colors[i], smallest);
        if (sum <= smallest) {
          smallest = sum;
          best = colors[i];
        }
      }
      final old = pattern.colorOf(cell);
      if (old == null || distance(old.color, smallest) >= smallest) {
        result[cell] = StitchColor(best, threads?.brand);
      }
    }
    return paintEach(result);
  }

  /// Fills whole squares, so nothing remains of part stitches there.
  bool _applyWhole(Map<int, int> cells) => _apply(
    cells: cells,
    partStitches: {
      for (final cell in pattern.partStitches.keys)
        if (cells.containsKey(cell)) cell: Quarters.none,
    },
  );

  bool _applyChanges(_Changes changes, [CanvasChange? resize]) => _apply(
    resize: resize,
    cells: changes.cells,
    partStitches: changes.partStitches,
    backstitches: changes.backstitches,
    ornaments: changes.ornaments,
  );

  /// Makes one step of everything that is different.
  bool _apply({
    Map<int, int> cells = const {},
    Map<int, Quarters> partStitches = const {},
    Map<StitchLine, int> backstitches = const {},
    Map<StitchPoint, Ornament?> ornaments = const {},
    CanvasChange? resize,
  }) {
    final StitchPattern(cells: oldCells) = pattern;
    final newCells = partStitches.isEmpty ? cells : {...cells};
    final newParts = <int, (Quarters, Quarters)>{};
    partStitches.forEach((cell, quarters) {
      final before = pattern.partStitches[cell] ?? Quarters.none;
      if (quarters == before && !cells.containsKey(cell) && !before.isEmpty) {
        return;
      }
      var after = quarters;
      if (after.isWhole) {
        newCells[cell] = after[0];
        after = Quarters.none;
      } else if (!after.isEmpty) {
        newCells[cell] = 0;
      }
      if (after != before) newParts[cell] = (before, after);
      // The last quarter was taken out of a full stitch.
      if (after.isEmpty && !cells.containsKey(cell) && !quarters.isWhole) {
        newCells[cell] = 0;
      }
    });
    final newLines = <StitchLine, (int, int)>{};
    backstitches.forEach((line, color) {
      final before = pattern.backstitches[line] ?? 0;
      if (color != before) newLines[line] = (before, color);
    });
    final newOrnaments = <StitchPoint, (Ornament?, Ornament?)>{};
    ornaments.forEach((point, ornament) {
      final before = pattern.ornaments[point];
      if (ornament != before) newOrnaments[point] = (before, ornament);
    });
    final changed = [
      for (final MapEntry(key: cell, :value) in newCells.entries)
        if (oldCells[RangeError.checkValidIndex(cell, oldCells)] != value) cell,
    ];
    if (resize == null &&
        changed.isEmpty &&
        newParts.isEmpty &&
        newLines.isEmpty &&
        newOrnaments.isEmpty) {
      return false;
    }
    final edit = StitchEdit(
      Int32List.fromList(changed),
      Uint16List.fromList([for (final cell in changed) oldCells[cell]]),
      Uint16List.fromList([for (final cell in changed) newCells[cell]!]),
      partStitches: newParts,
      backstitches: newLines,
      ornaments: newOrnaments,
      resize: resize,
    );
    _done.add(edit);
    _undone.clear();
    _write(edit);
    return true;
  }

  void _write(StitchEdit edit, {bool undo = false}) {
    if (undo) _resize(edit.resize?.reversed);
    final values = undo ? edit.before : edit.after;
    for (final (i, cell) in edit.cells.indexed) {
      _use(pattern.cells[cell], -1);
      pattern.cells[cell] = values[i];
      _use(values[i], 1);
    }
    edit.partStitches.forEach((cell, change) {
      final (from, to) = undo ? (change.$2, change.$1) : change;
      for (final color in from.colors) {
        _use(color, -1);
      }
      to.colors.forEach(_useOnce);
      if (to.isEmpty) {
        pattern.partStitches.remove(cell);
      } else {
        pattern.partStitches[cell] = to;
      }
    });
    edit.backstitches.forEach((line, change) {
      final (from, to) = undo ? (change.$2, change.$1) : change;
      _use(from, -1);
      _use(to, 1);
      if (to == 0) {
        pattern.backstitches.remove(line);
      } else {
        pattern.backstitches[line] = to;
      }
    });
    edit.ornaments.forEach((point, change) {
      final (from, to) = undo ? (change.$2, change.$1) : change;
      if (from != null) _use(from.color, -1);
      if (to == null) {
        pattern.ornaments.remove(point);
      } else {
        _use(to.color, 1);
        pattern.ornaments[point] = to;
      }
    });
    if (!undo) _resize(edit.resize);
  }

  void _resize(CanvasChange? change) {
    if (change == null) return;
    _pattern = _pattern.resized(change);
    _origin += Point(change.left, change.top);
  }

  void _useOnce(int value) => _use(value, 1);

  void _use(int value, int change) =>
      _uses.update(value, (n) => n + change, ifAbsent: () => change);

  /// The cell value of a colour in use, or null. Two colours that look the
  /// same count as one, so that they never get separate symbols.
  int? _find(StitchColor color) {
    for (var i = 0; i < pattern.palette.length; i++) {
      if (pattern.palette[i].color == color.color && (_uses[i + 1] ?? 0) > 0) {
        return i + 1;
      }
    }
    return null;
  }

  int _valueOf(StitchColor? color) {
    if (color == null) return 0;
    if (_find(color) case final value?) return value;
    final palette = pattern.palette;
    final unused = palette.indexOf(color);
    if (unused >= 0) return unused + 1;
    if (palette.length >= 0xffff) throw StateError('Too many colours');
    palette.add(color);
    return palette.length;
  }
}

class _Changes {
  final cells = <int, int>{};
  final partStitches = <int, Quarters>{};
  final backstitches = <StitchLine, int>{};
  final ornaments = <StitchPoint, Ornament?>{};
}
