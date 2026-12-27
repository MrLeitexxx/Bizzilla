import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

Chart _draft(List<int> colors, List<int> cells) => Chart(
  id: 'draft',
  width: cells.length,
  height: 1,
  palette: [for (final color in colors) ChartColor(color: color)],
  cells: Uint16List.fromList(cells),
);

List<String?> _ids(Chart chart) => [
  for (final color in chart.palette) color.symbol?.id,
];

void main() {
  test('there are enough symbols, and all are different', () {
    final all = StitchSymbol.all;
    // The most colours that the app chooses for a photo.
    expect(all.length, greaterThan(450));
    for (final values in [
      all.map((s) => s.id),
      all.map((s) => s.character),
      all.map((s) => s.path),
    ]) {
      expect(values.toSet(), hasLength(all.length));
    }
  });

  test('the darkest colours get the first symbols', () {
    final pattern = makePattern(_draft([0xffffff, 0x000000], [1, 2, 0]));
    expect(_ids(pattern), [StitchSymbol.all[1].id, StitchSymbol.all[0].id]);
    expect(pattern.stage, ChartStage.pattern);
    expect(pattern.id, isNot('draft'));
  });

  test('the most used colours get plain symbols', () {
    final cells = [
      for (var color = 1; color <= 200; color++)
        for (var i = 0; i < color; i++) color,
    ];
    final pattern = makePattern(_draft(List.generate(200, (i) => i), cells));
    final plain = StitchSymbol.all.where((s) => s.isPlain).length;
    expect(plain, inExclusiveRange(100, 200));
    for (final (i, symbol) in symbolsOf(pattern).indexed) {
      expect(symbol.isPlain, i >= 200 - plain, reason: 'colour $i');
    }
  });

  test('colours keep their symbols when a pattern is updated', () {
    var old = makePattern(_draft([0xffffff, 0x000000], [1, 2]));
    old = changeSymbol(old, 0, StitchSymbol.all[30]);
    final updated = makePattern(
      _draft([0x111111, 0xffffff], [1, 2]),
      previous: old,
    );
    expect(updated.id, old.id);
    expect(_ids(updated), [StitchSymbol.all[0].id, StitchSymbol.all[30].id]);
  });

  test('choosing a symbol that is in use swaps the two', () {
    final pattern = makePattern(_draft([0, 0xffffff], [1, 2]));
    final [first, second] = _ids(pattern);
    final changed = changeSymbol(pattern, 1, StitchSymbol.all[0]);
    expect(_ids(changed), [second, first]);
    expect(_ids(changeSymbol(changed, 1, StitchSymbol.all[0])), [
      second,
      first,
    ]);
  });

  test('compares stitches, whatever the order of the colours', () {
    final a = _draft([0x0000ff, 0xff0000], [1, 2, 0]);
    expect(sameStitches(a, _draft([0xff0000, 0x0000ff], [2, 1, 0])), isTrue);
    expect(sameStitches(a, _draft([0xff0000, 0x0000ff], [1, 2, 0])), isFalse);
    expect(sameStitches(a, _draft([0xff0000], [0, 1, 0])), isFalse);
    expect(sameStitches(a, _draft([0x0000ff, 0xff0000], [1, 2])), isFalse);
  });

  test('unknown symbols are replaced on screen, not in the chart', () {
    final chart = _draft([0, 0xffffff], [1, 2]);
    final newer = chart.copyWith(
      palette: [
        chart.palette[0].withSymbol(const ChartSymbol(id: 'new', path: 'M0 0')),
        chart.palette[1],
      ],
    );
    expect(symbolsOf(newer), [StitchSymbol.all[0], StitchSymbol.all[1]]);
    expect(newer.palette[0].symbol!.id, 'new');
  });

  test('refuses more colours than there are symbols', () {
    final count = StitchSymbol.all.length;
    Chart draft(int n) => _draft(
      [for (var i = 0; i < n; i++) i],
      [for (var i = 1; i <= n; i++) i],
    );
    expect(_ids(makePattern(draft(count))).toSet(), hasLength(count));
    expect(() => makePattern(draft(count + 1)), throwsArgumentError);
  });
}
