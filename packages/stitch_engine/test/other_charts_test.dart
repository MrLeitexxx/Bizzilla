import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

ChartColor color(int value, [String brand = '', String code = '']) =>
    ChartColor(
      color: value,
      threads: [
        if (code.isNotEmpty) ChartThread(brand: brand, code: code, name: 'N'),
      ],
    );

/// A stitch in each of [colors], opened as a file from another program.
Chart opened(List<ChartColor> colors) => chartFromElsewhere(
  Chart(
    id: 'c',
    width: colors.length,
    height: 1,
    palette: colors,
    cells: Uint16List.fromList([for (var i = 0; i < colors.length; i++) i + 1]),
    backstitches: {StitchLine(0, 0, 1, 0): colors.length},
  ),
);

String describe(ChartColor color) =>
    '${color.threads.map((t) => '${t.number} ${t.name}').join(' + ')} '
    '${color.color.toRadixString(16)}';

void main() {
  test('threads that the app knows look as they do in its lists', () {
    expect(
      opened([
        // As different programs write them.
        color(0x212121, 'DMC', '310'),
        color(0xf0f0d0, 'DMC', 'ECRU'),
        color(0xfefefe, 'DMC', 'Blanc'),
      ]).palette.map(describe),
      ['DMC 310 Black 0', 'DMC Ecru Ecru f0eada', 'DMC White White fcfbf8'],
    );
  });

  test('a square divided between the same colour twice becomes whole', () {
    final chart = chartFromElsewhere(
      Chart(
        id: 'c',
        width: 2,
        height: 1,
        palette: [color(0x212121, 'DMC', '310'), color(0, 'DMC', '310')],
        cells: Uint16List(2),
        partStitches: {
          0: Quarters.of(14, 1).painted(1, 2),
          1: Quarters.of(1, 2),
        },
      ),
    );
    expect(chart.cells, [1, 0]);
    expect(chart.partStitches, {1: Quarters.of(1, 1)});
  });

  test('numbers without a brand show it by their colours', () {
    final red = ThreadList.anchor.withCode('19')!;
    final list = [color(0x501a0a, '', '310'), color(red.color.value, '', '19')];
    // Anchor has a brown 310, and DMC a black one.
    expect(opened(list).palette.map((c) => c.threads.single.number), [
      'Anchor 310',
      'Anchor 19',
    ]);
    final dmc = opened([
      color(0x222222, '', '310'),
      color(0xf0e0d0, '', 'ECRU'),
      // The number of a thread, but another colour.
      color(0x0000ff, '', '666'),
    ]);
    expect(dmc.palette.map((c) => c.threads.single.number), [
      'DMC 310',
      'DMC Ecru',
      '666',
    ]);
  });

  test('every brand is recognised by its numbers and colours', () {
    for (final brand in ThreadBrand.values) {
      final threads = ThreadList.of(brand).threads;
      final some = [for (var i = 5; i < 300; i += 20) threads[i]];
      final palette = opened([
        for (final t in some)
          // As in files that leave out the first zero.
          color(t.color.value, '', t.code.replaceFirst(RegExp('^0'), '')),
      ]).palette;
      expect(
        palette.map((c) => c.threads.single.number),
        some.map((t) => '$t'),
      );
    }
  });

  test('colours that no stitch uses are left out', () {
    final chart = chartFromElsewhere(
      Chart(
        id: 'c',
        width: 2,
        height: 1,
        palette: [color(1), color(2), color(3), color(4)],
        cells: Uint16List.fromList([3, 0]),
        partStitches: {1: Quarters.of(1, 4)},
        ornaments: {
          StitchPoint(2, 1): const Ornament(OrnamentKind.bead, 2, size: 3),
        },
      ),
    );
    expect(chart.palette.map((c) => c.color), [2, 3, 4]);
    expect(chart.ornaments, {
      StitchPoint(2, 1): const Ornament(OrnamentKind.bead, 1, size: 3),
    });
    expect(chart.cells, [2, 0]);
    expect(chart.partStitches, {1: Quarters.of(1, 3)});
  });

  test('a colour that the file has twice becomes one', () {
    final chart = opened([
      color(0x212121, 'DMC', '310'),
      color(0xff0000),
      color(0x000000, 'DMC', '310'),
    ]);
    expect(chart.palette, hasLength(2));
    expect(chart.cells, [1, 2, 1]);
    expect(chart.backstitches.values, [1]);
  });

  test('other threads keep their name and colour, also after editing', () {
    final chart = opened([
      color(0x101010, 'Venus', '2400'),
      color(0x101010, 'Sulky', '1005'),
      color(0xff00ff, 'DMC', '99999'),
      color(0x00ffff, '', 'Sea'),
      const ChartColor(
        color: 0x123456,
        threads: [
          ChartThread(brand: 'DMC', code: '310', strands: 1),
          ChartThread(brand: 'DMC', code: '550', strands: 1),
        ],
      ),
    ]);
    expect(chart.palette, hasLength(5));
    var editor = editorFromChart(chart);
    expect(editor.pattern.palette.map((c) => '$c'), [
      'Venus 2400 N',
      'Sulky 1005 N',
      'DMC 99999 N',
      'Sea N',
      'DMC 310 + DMC 550',
    ]);

    // Take out the first, save twice, and undo it.
    final venus = editor.pattern.palette.first;
    editor.replaceColors({venus: const StitchColor(Rgb(1, 2, 3))});
    Chart? saved = chart;
    for (var i = 0; i < 2; i++) {
      final (next, history) = chartFromEditor(editor, saved: saved);
      saved = next;
      editor = editorFromChart(next, history);
    }
    editor.undo();
    final (last, _) = chartFromEditor(editor, saved: saved);
    expect(last.palette.map(describe), chart.palette.map(describe));
  });

  test('every thread of the app opens as itself', () {
    for (final brand in ThreadBrand.values) {
      for (final thread in ThreadList.of(brand).threads) {
        final written = Chart(
          id: 'c',
          width: 1,
          height: 1,
          palette: [
            ChartColor(
              color: thread.color.value,
              threads: [
                ChartThread(
                  brand: brand.label,
                  code: thread.code,
                  name: thread.name,
                ),
              ],
            ),
          ],
          cells: Uint16List.fromList([1]),
        );
        final read = chartFromElsewhere(decodeOxs(encodeOxs(written)).chart);
        expect(
          read.palette.map(describe),
          written.palette.map(describe),
          reason: '$thread',
        );
      }
    }
  });
}
