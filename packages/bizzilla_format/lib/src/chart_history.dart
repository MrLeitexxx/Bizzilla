import 'dart:typed_data';

import 'chart.dart';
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
      if (edit.before.followedBy(edit.after).any((v) => v > palette.length)) {
        throw const FormatException('The history has an unknown colour');
      }
    }
  }

  /// Returns null if the steps can't be used: because another app has changed
  /// the chart since, or because a newer app added steps of an unknown type.
  static ChartHistory? fromJson(Object? json, Chart chart) {
    final o = JsonObject.from(json);
    if (o.integer('chartRevision', min: 1) != chart.revision) return null;
    for (final item in [
      ...o.list('done', JsonObject.from),
      ...o.list('undone', JsonObject.from),
    ]) {
      if (item.get<String>('type') != 'stitches') return null;
    }
    HistoryEdit edit(Object? item) =>
        HistoryEdit._fromJson(item, chart.cells.length);
    final history = ChartHistory(
      chartRevision: o.integer('chartRevision', min: 1),
      palette: o.list('palette', ChartColor.fromJson),
      chartColors: o.list(
        'chartColors',
        (item) => item is int
            ? item
            : throw FormatException('Bad colour number', item),
      ),
      done: o.list('done', edit),
      undone: o.list('undone', edit),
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

/// One step: the squares it touched, and their contents before and after, as
/// positions in [ChartHistory.palette] plus 1, or 0 for bare fabric.
class HistoryEdit {
  HistoryEdit(this.cells, this.before, this.after) {
    if (cells.length != before.length || cells.length != after.length) {
      throw const FormatException('A step is incomplete');
    }
  }

  factory HistoryEdit._fromJson(Object? json, int cellCount) {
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
    );
  }

  final Int32List cells;
  final Uint16List before;
  final Uint16List after;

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
    return {'type': 'stitches', 'runs': runs};
  }
}
