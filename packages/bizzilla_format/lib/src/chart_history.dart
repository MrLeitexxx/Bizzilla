import 'dart:math';
import 'dart:typed_data';

import 'chart.dart';
import 'details.dart';
import 'json.dart';

/// The steps that can be undone and redone in a chart.
class ChartHistory {
  ChartHistory({
    required this.chartRevision,
    required this.palette,
    required this.chartColors,
    required this.done,
    required this.undone,
  }) {
    if (palette.length >= 0xffff ||
        chartColors.any((i) => i < 1 || i > palette.length)) {
      throw const FormatException('The history has an unknown colour');
    }
    for (final edit in done.followedBy(undone)) {
      if (edit._colors.any((v) => v < 0 || v > palette.length)) {
        throw const FormatException('The history has an unknown colour');
      }
    }
  }

  static const _types = {'stitches', 'details', 'ornaments', 'resize'};

  /// Returns null if the steps can't be used: because another app has changed
  /// the chart since, or because a newer app added steps of an unknown type.
  static ChartHistory? fromJson(Object? json, Chart chart) {
    final o = JsonObject.from(json);
    if (o.integer('chartRevision', min: 1) != chart.revision) return null;
    for (final item in [
      ...o.list('done', JsonObject.from),
      ...o.list('undone', JsonObject.from),
    ]) {
      if (!_types.contains(item.get<String>('type'))) {
        return null;
      }
    }
    // Squares count along the rows, so every step has to be read with the size
    // that the chart had then. Both lists start next to the chart as it is.
    var size = (chart.width, chart.height);
    final done = [
      for (final item in o.list('done', (item) => item).reversed)
        () {
          final resize = HistoryEdit._resizeOf(item);
          size = resize?.before(size) ?? size;
          return HistoryEdit._fromJson(item, size, resize);
        }(),
    ].reversed.toList();
    size = (chart.width, chart.height);
    final undone = [
      for (final item in o.list('undone', (item) => item).reversed)
        () {
          final resize = HistoryEdit._resizeOf(item);
          final edit = HistoryEdit._fromJson(item, size, resize);
          size = resize?.after(size) ?? size;
          return edit;
        }(),
    ].reversed.toList();
    final palette = o.list('palette', ChartColor.fromJson);
    final chartColors = o.list(
      'chartColors',
      (item) =>
          item is int ? item : throw FormatException('Bad colour number', item),
    );
    // Older versions don't list the colours of stitches they don't know.
    for (final color in chart.palette.skip(chartColors.length)) {
      final known = palette.indexWhere((other) => other.key == color.key);
      if (known < 0) palette.add(color);
      chartColors.add(known < 0 ? palette.length : known + 1);
    }
    final history = ChartHistory(
      chartRevision: o.integer('chartRevision', min: 1),
      palette: palette,
      chartColors: chartColors,
      done: done,
      undone: undone,
    );
    if (history.chartColors.length != chart.palette.length) {
      throw const FormatException('The history does not fit the chart');
    }
    return history;
  }

  /// The history belongs to this revision of the chart, and to no other.
  final int chartRevision;

  /// Every colour that was ever used. The chart itself lists only the ones
  /// still in use.
  final List<ChartColor> palette;

  /// For each colour of the chart, its position in [palette] plus 1.
  final List<int> chartColors;

  /// Oldest first.
  final List<HistoryEdit> done;

  /// The next step to redo is the last one.
  final List<HistoryEdit> undone;

  Map<String, Object?> toJson() => {
    'chartRevision': chartRevision,
    'palette': [for (final color in palette) color.toJson()],
    'chartColors': chartColors,
    'done': [for (final edit in done) edit._toJson()],
    'undone': [for (final edit in undone) edit._toJson()],
  };
}

/// Rows and columns that are added to the sides of a chart, or taken away where
/// the number is negative.
class CanvasChange {
  const CanvasChange({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });

  final int left, top, right, bottom;

  bool get isNone => left == 0 && top == 0 && right == 0 && bottom == 0;

  CanvasChange get reversed =>
      CanvasChange(left: -left, top: -top, right: -right, bottom: -bottom);

  /// Whether a chart of this size can change so. A row and a column must stay.
  bool fits(int width, int height) {
    int kept(int side, int a, int b) => side + min<int>(a, 0) + min<int>(b, 0);
    if (kept(width, left, right) < 1 || kept(height, top, bottom) < 1) {
      return false;
    }
    final (newWidth, newHeight) = _apply(width, height, 1);
    return newWidth <= maxChartSquares &&
        newHeight <= maxChartSquares &&
        newWidth * newHeight <= maxChartSquares;
  }

  (int, int) _apply(int width, int height, int sign) =>
      (width + sign * (left + right), height + sign * (top + bottom));

  /// The size that a chart of [size] gets.
  (int, int) after((int, int) size) {
    final (width, height) = size;
    if (!fits(width, height)) throw const FormatException('Bad size in a step');
    return _apply(width, height, 1);
  }

  /// The size that a chart of [size] had.
  (int, int) before((int, int) size) => reversed.after(size);

  List<int> toJson() => [left, top, right, bottom];
}

/// One step: the squares it touched, and their contents before and after, as
/// positions in [ChartHistory.palette] plus 1, or 0 for bare fabric.
class HistoryEdit {
  HistoryEdit(
    this.cells,
    this.before,
    this.after, {
    this.partStitches = const {},
    this.backstitches = const {},
    this.ornaments = const {},
    this.resize,
  }) {
    if (cells.length != before.length || cells.length != after.length) {
      throw const FormatException('A step is incomplete');
    }
  }

  static CanvasChange? _resizeOf(Object? json) {
    final o = JsonObject.from(json);
    if (o.get<String>('type') != 'resize') return null;
    return switch (o.get<List<Object?>>('resize')) {
      [final int left, final int top, final int right, final int bottom]
          when [
            left,
            top,
            right,
            bottom,
          ].every((n) => n >= -maxChartSquares && n <= maxChartSquares) =>
        CanvasChange(left: left, top: top, right: right, bottom: bottom),
      final other => throw FormatException('Bad size in a step', other),
    };
  }

  /// [size] is that of the chart before the step changed it.
  factory HistoryEdit._fromJson(
    Object? json,
    (int, int) size,
    CanvasChange? resize,
  ) {
    final cellCount = size.$1 * size.$2;
    final o = JsonObject.from(json);
    final cells = <int>[], before = <int>[], after = <int>[];
    var next = 0;
    for (final run in o.get<List<Object?>>('runs')) {
      // Squares are in ascending order, so a step can't be larger than the
      // chart.
      if (run
          case [final int start, final int count, final int from, final int to]
          when start >= next &&
              count > 0 &&
              count <= cellCount - start &&
              from >= 0 &&
              from <= 0xffff &&
              to >= 0 &&
              to <= 0xffff) {
        for (var i = 0; i < count; i++) {
          cells.add(start + i);
          before.add(from);
          after.add(to);
        }
        next = start + count;
      } else {
        throw FormatException('Bad step in the history', run);
      }
    }
    return HistoryEdit(
      Int32List.fromList(cells),
      Uint16List.fromList(before),
      Uint16List.fromList(after),
      partStitches: Map.fromEntries(
        o.list(
          'partStitches',
          (item) => switch (item) {
            [
              final int cell,
              final List<Object?> before,
              final List<Object?> after,
            ]
                when cell >= 0 && cell < cellCount =>
              MapEntry(cell, (_quarters(before), _quarters(after))),
            _ => throw FormatException('Bad step in the history', item),
          },
        ),
      ),
      backstitches: Map.fromEntries(
        o.list(
          'backstitches',
          (item) => switch (item) {
            [final List<Object?> line, final int before, final int after] =>
              MapEntry(_line(line, size), (before, after)),
            _ => throw FormatException('Bad step in the history', item),
          },
        ),
      ),
      ornaments: Map.fromEntries(
        o.list(
          'ornaments',
          (item) => switch (item) {
            [final point, final before, final after] => MapEntry(
              _point(point, size),
              (_ornament(before), _ornament(after)),
            ),
            _ => throw FormatException('Bad step in the history', item),
          },
        ),
      ),
      resize: resize,
    );
  }

  static Quarters _quarters(List<Object?> json) {
    if (json.length != 4) throw FormatException('Bad part stitch', json);
    var result = Quarters.none;
    for (final (corner, color) in json.indexed) {
      if (color is! int || color < 0 || color > 0xffff) {
        throw FormatException('Bad part stitch', json);
      }
      result = result.painted(1 << corner, color);
    }
    return result;
  }

  static StitchLine _line(List<Object?> json, (int, int) size) {
    final line = StitchLine.fromJson(json);
    if (line.fits(size.$1, size.$2)) return line;
    throw FormatException('Bad backstitch', json);
  }

  static StitchPoint _point(Object? json, (int, int) size) {
    final point = StitchPoint.fromJson(json);
    if (point.fits(size.$1, size.$2)) return point;
    throw FormatException('Bad point', json);
  }

  static Ornament? _ornament(Object? json) {
    if (json == null) return null;
    if (json case [final String kind, final int color, ...final rest]
        when color > 0 && rest.length <= 1) {
      if (OrnamentKind.values.asNameMap()[kind] case final kind?) {
        return Ornament(
          kind,
          color,
          size: Ornament.checkSize(rest.firstOrNull),
        );
      }
    }
    throw FormatException('Bad knot or bead', json);
  }

  final Int32List cells;
  final Uint16List before;
  final Uint16List after;

  /// What changed in squares with part stitches, before and after.
  final Map<int, (Quarters, Quarters)> partStitches;

  /// The colours of backstitches before and after. 0 if there was none.
  final Map<StitchLine, (int, int)> backstitches;

  /// French knots and beads before and after. Null if there was none.
  final Map<StitchPoint, (Ornament?, Ornament?)> ornaments;

  /// How the size changes after everything else in this step. Null if it stays.
  /// Positions in a step are those from before.
  final CanvasChange? resize;

  Iterable<int> get _colors => [
    ...before,
    ...after,
    for (final (before, after) in partStitches.values) ...[
      ...before.colors,
      ...after.colors,
    ],
    for (final (before, after) in backstitches.values) ...[before, after],
    for (final (before, after) in ornaments.values) ...[
      ?before?.color,
      ?after?.color,
    ],
  ];

  static List<Object>? _ornamentToJson(Ornament? ornament) => ornament == null
      ? null
      : [ornament.kind.name, ornament.color, ?ornament.size];

  Map<String, Object?> _toJson() {
    final order = List.generate(cells.length, (i) => i)
      ..sort((a, b) => cells[a] - cells[b]);
    final runs = <List<int>>[];
    for (final i in order) {
      if (runs.lastOrNull case final run?
          when run[0] + run[1] == cells[i] &&
              run[2] == before[i] &&
              run[3] == after[i]) {
        run[1]++;
      } else {
        runs.add([cells[i], 1, before[i], after[i]]);
      }
    }
    if (resize == null &&
        partStitches.isEmpty &&
        backstitches.isEmpty &&
        ornaments.isEmpty) {
      return {'type': 'stitches', 'runs': runs};
    }
    return {
      // Older versions skip a history with a type they don't know.
      'type': resize != null
          ? 'resize'
          : ornaments.isEmpty
          ? 'details'
          : 'ornaments',
      'resize': ?resize?.toJson(),
      'runs': runs,
      'partStitches': [
        for (final MapEntry(key: cell, value: (before, after))
            in partStitches.entries)
          [cell, before.colors, after.colors],
      ],
      'backstitches': [
        for (final MapEntry(key: line, value: (before, after))
            in backstitches.entries)
          [line.toJson(), before, after],
      ],
      if (ornaments.isNotEmpty)
        'ornaments': [
          for (final MapEntry(key: point, value: (before, after))
              in ornaments.entries)
            [point.toJson(), _ornamentToJson(before), _ornamentToJson(after)],
        ],
    };
  }
}
