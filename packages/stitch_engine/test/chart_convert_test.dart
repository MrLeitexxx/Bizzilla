import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

final black = StitchColor(
  ThreadList.dmc.withCode('310')!.color,
  ThreadBrand.dmc,
);
const red = StitchColor(Rgb(255, 0, 0));
const blue = StitchColor(Rgb(0, 0, 255));

PatternEditor editor() => PatternEditor(
  StitchPattern(3, 1, [red, black], Uint16List.fromList([1, 2, 0])),
);

String look(PatternEditor e) =>
    [for (var i = 0; i < e.pattern.cells.length; i++) e.pattern.colorOf(i)]
        .join(' ');

/// Every state from the first to the last possible redo.
List<String> allStates(PatternEditor e) {
  while (e.undo()) {}
  final states = [look(e)];
  while (e.redo()) {
    states.add(look(e));
  }
  return states;
}

/// Saves to real file bytes and opens those.
(Chart, ChartHistory?) reopen(Chart chart, ChartHistory history) {
  final file = BizzillaFile.decode(
    BizzillaFile(
      id: 'p',
      photo: Uint8List(1),
      charts: [chart],
      histories: {chart.id: history},
    ).encode(),
  );
  return (file.charts.single, file.histories[chart.id]);
}

void main() {
  test('the chart lists only colours in use, with their threads', () {
    final e = editor()..replaceColors({red: blue});
    final (chart, _) = chartFromEditor(e, title: 'T');
    expect(chart.palette.map((c) => c.color), [
      black.color.value,
      blue.color.value,
    ]);
    expect(chart.palette.first.threads.single.code, '310');
    expect(chart.palette.last.threads, isEmpty);
    expect(chart.cells, [2, 1, 0]);
  });

  test('random work survives saving, with every undo and redo step', () {
    final random = Random(3);
    final colors = [
      red,
      black,
      blue,
      for (var i = 0; i < 5; i++) StitchColor(Rgb(i, 2, 3)),
    ];
    StitchColor any() => colors[random.nextInt(colors.length)];
    for (var round = 0; round < 40; round++) {
      final e = PatternEditor(
        StitchPattern(8, 6, [red], Uint16List(48)..fillRange(5, 30, 1)),
      );
      for (var i = 0; i < 30; i++) {
        switch (random.nextInt(5)) {
          case 0 || 1:
            e.paint([for (var k = 0; k < 6; k++) random.nextInt(48)], any());
          case 2:
            e.fill(random.nextInt(48), any());
          case 3:
            e.replaceColors({any(): any()});
          case 4:
            e.undo();
        }
      }
      final (chart, history) = chartFromEditor(e);
      final (chart2, history2) = reopen(chart, history);
      final opened = editorFromChart(chart2, history2);
      expect(look(opened), look(e));
      expect(opened.done.length, e.done.length);
      expect(allStates(opened), allStates(e));
    }
  });

  test('saving again keeps symbols, title and unknown fields', () {
    final (first, _) = chartFromEditor(editor());
    final saved = Chart(
      id: first.id,
      revision: 4,
      title: 'Named',
      stage: ChartStage.pattern,
      width: 3,
      height: 1,
      palette: [
        for (final c in first.palette)
          ChartColor(
            color: c.color,
            threads: c.threads,
            symbol: ChartSymbol(id: 's${c.color}', path: 'M0 0'),
          ),
      ],
      cells: first.cells,
      extra: const {'x': 1},
    );
    final e = editorFromChart(saved);
    expect(chartFromEditor(e, saved: saved).$1.revision, 4);
    e.paint([2], blue);
    final (next, history) = chartFromEditor(e, saved: saved);
    expect((next.id, next.revision, next.title), (saved.id, 5, 'Named'));
    expect(history.chartRevision, 5);
    expect(next.extra, {'x': 1});
    expect(next.palette.map((c) => c.symbol != null), [true, true, false]);
    e.undo();
    expect(chartFromEditor(e, saved: saved).$1.revision, 4);
  });

  test('threads of other brands stay as they are', () {
    final chart = Chart(
      id: 'c',
      width: 1,
      height: 1,
      palette: const [
        ChartColor(
          color: 5,
          threads: [ChartThread(brand: 'Madeira', code: '1007')],
        ),
      ],
      cells: Uint16List.fromList([1]),
    );
    final (again, _) = chartFromEditor(editorFromChart(chart), saved: chart);
    expect(again.palette.single.threads.single.brand, 'Madeira');
    expect(again.revision, 1);
  });

  test('keeps the fabric colour, and raises the revision with it', () {
    final (saved, _) = chartFromEditor(editor());
    expect(saved.fabric.color, 0xffffff);
    const navy = Rgb(30, 42, 74);
    final (chart, history) = chartFromEditor(
      editor(),
      saved: saved,
      fabricColor: navy,
    );
    expect(chart.fabric.color, navy.value);
    expect(chart.fabric.countPerInch, saved.fabric.countPerInch);
    expect(chart.revision, saved.revision + 1);
    expect(history.chartRevision, chart.revision);
    expect(sameStitches(saved, chart), isTrue);
  });
}
