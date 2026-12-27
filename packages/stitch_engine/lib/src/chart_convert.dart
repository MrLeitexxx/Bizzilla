import 'dart:math';

import 'package:bizzilla_format/bizzilla_format.dart';

import 'pattern.dart';
import 'pattern_editor.dart';
import 'rgb.dart';
import 'threads.dart';

/// Turns the pattern being edited into a chart and its history, for saving.
///
/// If the chart was saved before, give that as [saved]. The new one keeps
/// everything the editor doesn't change, such as symbols and the title, and
/// gets a higher revision if the stitches or the [fabricColor] differ.
(Chart, ChartHistory) chartFromEditor(
  PatternEditor editor, {
  Chart? saved,
  Rgb? fabricColor,
  String? id,
  String title = '',
}) {
  final pattern = editor.pattern;
  final savedColors = {
    for (final color in saved?.palette.reversed ?? const <ChartColor>[])
      color.color: color,
  };
  final colors = [
    for (final color in pattern.palette)
      if (savedColors[color.color.value] case final saved?
          when toStitchColor(saved) == color)
        saved
      else
        _toChartColor(color),
  ];

  // The chart lists only colours in use, so number those again.
  final numbers = [
    for (final use in ColorUse.count(
      pattern.palette.length,
      pattern.cells,
      pattern.partStitches,
      pattern.backstitches,
      pattern.ornaments,
    ))
      use.isUsed ? 1 : 0,
  ];
  final used = [
    for (var i = 1; i < numbers.length; i++)
      if (numbers[i] > 0) i,
  ];
  numbers[0] = 0;
  for (final (at, i) in used.indexed) {
    numbers[i] = at + 1;
  }
  final cells = pattern.cells.sublist(0);
  for (var i = 0; i < cells.length; i++) {
    cells[i] = numbers[cells[i]];
  }

  var chart = Chart(
    id: saved?.id ?? id ?? newId(),
    title: saved?.title ?? title,
    stage: saved?.stage ?? ChartStage.draft,
    width: pattern.width,
    height: pattern.height,
    fabric: switch (saved?.fabric ?? const Fabric()) {
      final fabric when fabricColor != null => fabric.withColor(
        fabricColor.value,
      ),
      final fabric => fabric,
    },
    palette: [for (final i in used) colors[i - 1]],
    cells: cells,
    partStitches: pattern.partStitches.map(
      (cell, quarters) =>
          MapEntry(cell, quarters.mapped((color) => numbers[color])),
    ),
    backstitches: pattern.backstitches.map(
      (line, color) => MapEntry(line, numbers[color]),
    ),
    ornaments: pattern.ornaments.map(
      (point, o) => MapEntry(point, o.withColor(numbers[o.color])),
    ),
    otherOrnaments: saved?.otherOrnaments ?? const [],
    extra: saved?.extra ?? const {},
  );
  if (saved != null) chart = chart.revisedFrom(saved);

  List<HistoryEdit> convert(List<StitchEdit> edits) => [
    for (final e in edits)
      HistoryEdit(
        e.cells,
        e.before,
        e.after,
        partStitches: e.partStitches,
        backstitches: e.backstitches,
        ornaments: e.ornaments,
        resize: e.resize,
      ),
  ];
  return (
    chart,
    ChartHistory(
      chartRevision: chart.revision,
      palette: colors,
      chartColors: used,
      done: convert(editor.done),
      undone: convert(editor.undone),
    ),
  );
}

/// Opens a saved chart for editing, with its undo steps if there are any. For
/// [origin], see [PatternEditor.origin].
PatternEditor editorFromChart(
  Chart chart, [
  ChartHistory? history,
  Point<int> origin = const Point(0, 0),
]) {
  if (history == null) {
    return PatternEditor(
      StitchPattern(
        chart.width,
        chart.height,
        [...chart.palette.map(toStitchColor)],
        chart.cells,
        partStitches: chart.partStitches,
        backstitches: chart.backstitches,
        ornaments: chart.ornaments,
      ),
      origin: origin,
    );
  }
  int numberOf(int color) => color == 0 ? 0 : history.chartColors[color - 1];
  final cells = chart.cells.sublist(0);
  for (var i = 0; i < cells.length; i++) {
    cells[i] = numberOf(cells[i]);
  }
  List<StitchEdit> convert(List<HistoryEdit> edits) => [
    for (final e in edits)
      StitchEdit(
        e.cells,
        e.before,
        e.after,
        partStitches: e.partStitches,
        backstitches: e.backstitches,
        ornaments: e.ornaments,
        resize: e.resize,
      ),
  ];
  return PatternEditor(
    StitchPattern(
      chart.width,
      chart.height,
      [...history.palette.map(toStitchColor)],
      cells,
      partStitches: chart.partStitches.map(
        (cell, quarters) => MapEntry(cell, quarters.mapped(numberOf)),
      ),
      backstitches: chart.backstitches.map(
        (line, color) => MapEntry(line, numberOf(color)),
      ),
      ornaments: chart.ornaments.map(
        (point, o) => MapEntry(point, o.withColor(numberOf(o.color))),
      ),
    ),
    done: convert(history.done),
    undone: convert(history.undone),
    origin: origin,
  );
}

ChartColor _toChartColor(StitchColor color) => ChartColor(
  color: color.color.value,
  threads: [
    ...color.otherThreads,
    if (color.thread case final thread? when color.otherThreads.isEmpty)
      ChartThread(
        brand: thread.brand.label,
        code: thread.code,
        name: thread.name,
      ),
  ],
);

/// The brand is null for a blend, and for brands that aren't in the app yet.
/// The colour then keeps those threads.
StitchColor toStitchColor(ChartColor color) {
  final rgb = Rgb.fromValue(color.color);
  final threads = color.threads;
  if (threads.isEmpty) return StitchColor(rgb);
  final brand = threads.length > 1
      ? null
      : ThreadBrand.values
            .where((brand) => brand.label == threads.single.brand)
            .firstOrNull;
  final known = StitchColor(rgb, brand);
  return known.thread?.code == threads.first.code
      ? known
      : StitchColor(rgb, brand, threads);
}
