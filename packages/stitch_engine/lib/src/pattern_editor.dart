import 'dart:collection';
import 'dart:typed_data';

import 'choose_colors.dart';
import 'match_colors.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'square.dart';
import 'square_grid.dart';
import 'threads.dart';

/// One step that can be undone: the squares it touched, and their contents
/// before and after.
class StitchEdit {
  StitchEdit(this.cells, this.before, this.after);

  final Int32List cells;
  final Uint16List before;
  final Uint16List after;
}

/// Changes a pattern, and can undo every change.
///
/// Every method that edits returns whether anything changed. If not, there is
/// nothing to undo either.
class PatternEditor {
  /// Works on a copy, so [pattern] itself stays as it is.
  ///
  /// To continue earlier work, give the steps that led to [pattern] as [done]
  /// and the ones that were undone as [undone], the next to redo last.
  PatternEditor(
    StitchPattern pattern, {
    List<StitchEdit> done = const [],
    List<StitchEdit> undone = const [],
  }) : pattern = pattern.copy(),
       _done = [...done],
       _undone = [...undone] {
    for (final cell in this.pattern.cells) {
      _use(cell, 1);
    }
  }

  final StitchPattern pattern;

  final List<StitchEdit> _done;
  final List<StitchEdit> _undone;

  /// Oldest first.
  late final List<StitchEdit> done = UnmodifiableListView(_done);

  /// The next step to redo is the last one.
  late final List<StitchEdit> undone = UnmodifiableListView(_undone);

  /// How many squares have each cell value.
  final _uses = <int, int>{};

  bool get canUndo => _done.isNotEmpty;
  bool get canRedo => _undone.isNotEmpty;

  bool undo() {
    if (_done.isEmpty) return false;
    final edit = _done.removeLast();
    _undone.add(edit);
    _write(edit.cells, edit.before);
    return true;
  }

  bool redo() {
    if (_undone.isEmpty) return false;
    final edit = _undone.removeLast();
    _done.add(edit);
    _write(edit.cells, edit.after);
    return true;
  }

  /// Gives [cells] a new colour, for drawing. Here and below, null stands for
  /// bare fabric.
  bool paint(Iterable<int> cells, StitchColor? color) {
    final value = _valueOf(color);
    return _apply({for (final cell in cells) cell: value});
  }

  /// Gives each square its own colour.
  bool paintEach(Map<int, StitchColor?> colors) {
    final values = {for (final c in colors.values.toSet()) c: _valueOf(c)};
    return _apply(colors.map((cell, color) => MapEntry(cell, values[color]!)));
  }

  /// Fills the area around [cell] that has the same colour. Squares that only
  /// touch at a corner aren't connected.
  bool fill(int cell, StitchColor? color) {
    final StitchPattern(:width, :cells) = pattern;
    RangeError.checkValidIndex(cell, cells);
    final old = cells[cell];
    final value = _valueOf(color);
    if (value == old) return false;
    final found = {cell};
    final toVisit = [cell];
    while (toVisit.isNotEmpty) {
      final at = toVisit.removeLast();
      final x = at % width;
      for (final next in [
        if (x > 0) at - 1,
        if (x < width - 1) at + 1,
        if (at >= width) at - width,
        if (at + width < cells.length) at + width,
      ]) {
        if (cells[next] == old && found.add(next)) toVisit.add(next);
      }
    }
    return _apply({for (final at in found) at: value});
  }

  /// Replaces colours everywhere, all in one step.
  bool replaceColors(Map<StitchColor, StitchColor?> replacements) {
    final values = <int, int>{
      for (final MapEntry(key: from, value: to) in replacements.entries)
        ?_find(from): _valueOf(to),
    };
    final cells = pattern.cells;
    return _apply({
      for (var cell = 0; cell < cells.length; cell++)
        cell: ?values[cells[cell]],
    });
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
    if (grid.columns != pattern.width ||
        grid.rows != pattern.height ||
        grid.coveredWidth > photo.width ||
        grid.coveredHeight > photo.height) {
      throw ArgumentError('The photo does not belong to this pattern');
    }
    final marked = cells.toSet();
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

  bool _apply(Map<int, int> values) {
    final cells = pattern.cells;
    final changed = [
      for (final MapEntry(key: cell, :value) in values.entries)
        if (cells[RangeError.checkValidIndex(cell, cells)] != value) cell,
    ];
    if (changed.isEmpty) return false;
    final edit = StitchEdit(
      Int32List.fromList(changed),
      Uint16List.fromList([for (final cell in changed) cells[cell]]),
      Uint16List.fromList([for (final cell in changed) values[cell]!]),
    );
    _done.add(edit);
    _undone.clear();
    _write(edit.cells, edit.after);
    return true;
  }

  void _write(Int32List cells, Uint16List values) {
    for (var i = 0; i < cells.length; i++) {
      _use(pattern.cells[cells[i]], -1);
      pattern.cells[cells[i]] = values[i];
      _use(values[i], 1);
    }
  }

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
