import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/export/pattern_pdf.dart';
import 'package:bizzilla/export/pdf_options.dart';
import 'package:bizzilla/export/threads_in_use.dart';
import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stitch_engine/stitch_engine.dart';

ByteData _font(String name) =>
    ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync());

ChartColor _dmc(String code) {
  final thread = ThreadList.dmc.threads.firstWhere((t) => t.code == code);
  return ChartColor(
    color: thread.color.value,
    threads: [ChartThread(brand: 'DMC', code: code, name: thread.name)],
  );
}

void main() {
  test('every stitch is on exactly one page', () {
    for (final direction in PageDirection.values) {
      for (final (width, height, across) in [
        (480, 270, 60),
        (61, 1, 60),
        (1, 500, 30),
        (999, 999, 150),
      ]) {
        final layout = PdfLayout(
          PdfOptions(direction: direction, across: across),
          width,
          height,
          5,
        );
        final seen = Uint8List(width * height);
        for (final part in layout.chartPages) {
          expect(part.columns * layout.square, lessThan(layout.pageWidth - 90));
          expect(part.rows * layout.square, lessThan(layout.pageHeight - 90));
          for (var y = part.top; y < part.top + part.rows; y++) {
            for (var x = part.left; x < part.left + part.columns; x++) {
              seen[y * width + x]++;
            }
          }
        }
        expect(seen, everyElement(1));
      }
    }
  });

  test('pages end at thick lines if there is room', () {
    PdfLayout layout(PdfOptions options) => PdfLayout(options, 480, 270, 294);
    final usual = layout(const PdfOptions());
    expect((usual.columnsPerPage, usual.rowsPerPage), (60, 80));
    expect(usual.squareInMillimetres, closeTo(2.94, 0.01));
    expect(usual.chartPages, hasLength(8 * 4));
    expect(layout(const PdfOptions(boldEvery: 99)).rowsPerPage, 86);
    expect(
      layout(const PdfOptions(direction: PageDirection.automatic)).landscape,
      isFalse,
    );
  });

  test('threads are listed by number, with their stitches', () {
    final chart = Chart(
      id: 'c',
      width: 4,
      height: 2,
      palette: [
        _dmc('B5200'),
        const ChartColor(color: 0x010203),
        _dmc('3371'),
        _dmc('310'),
        _dmc('225'),
      ],
      cells: Uint16List.fromList([1, 2, 3, 4, 4, 4, 0, 1]),
    );
    expect(
      [for (final t in threadsInUse(chart)) '${t.number}: ${t.count}'],
      ['DMC 310: 3', 'DMC 3371: 1', 'DMC B5200: 2', '#010203: 1'],
    );
    expect(threadsInUse(chart).last.name, startsWith('Similar to DMC '));
  });

  test('makes a PDF in every style, whatever the text', () async {
    final chart = makePattern(
      Chart(
        id: 'c',
        width: 70,
        height: 3,
        palette: [
          _dmc('310'),
          _dmc('B5200'),
          const ChartColor(color: 0xff0000),
        ],
        cells: Uint16List.fromList([for (var i = 0; i < 210; i++) i % 4]),
      ),
    );
    for (final options in [
      const PdfOptions(),
      const PdfOptions(coloring: ChartColoring.border, includeMap: false),
      PdfOptions(
        title: 'Żebbuġ 日本 🧵 ' * 40,
        patternBy: 'A' * 500,
        photoBy: 'b',
        notes: 'One\r\ntwo\n\n' * 40,
        coloring: ChartColoring.behind,
        direction: PageDirection.landscape,
      ),
    ]) {
      final progress = <double>[];
      final pdf = await makePdf(
        chart,
        options,
        (text: _font('DejaVuSans.ttf'), symbols: _font('BizzillaSymbols.ttf')),
        photo: RgbImage.fromRgba(2, 1, Uint8List(8)),
        finishedSize: '1 × 1 cm',
        onProgress: progress.add,
      );
      final text = latin1.decode(pdf);
      expect(text, startsWith('%PDF-'));
      expect(text, contains('BizzillaSymbols'));
      final layout = PdfLayout(options, 70, 3, 3);
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(text),
        hasLength(layout.pageCount),
      );
      expect(progress.last, closeTo(0.7, 0.001));
    }
  });

  test('French knots and beads go in the PDF', () async {
    const colors = [ChartColor(color: 0), ChartColor(color: 0xffffff)];
    final chart = makePattern(
      Chart(
        id: 'c',
        width: 70,
        height: 3,
        palette: colors,
        cells: Uint16List(210)..[0] = 1,
        ornaments: {
          StitchPoint(0, 0): const Ornament(OrnamentKind.knot, 1),
          StitchPoint(0.5, 0): const Ornament(OrnamentKind.knot, 1),
          // On the edge between two pages, and at the end.
          StitchPoint(60, 3): const Ornament(OrnamentKind.bead, 2, size: 2.5),
          StitchPoint(70, 3): const Ornament(OrnamentKind.bead, 2),
        },
      ),
    );
    expect(
      [
        for (final t in threadsInUse(chart))
          (t.count, t.use.knots, t.use.beads),
      ],
      [(1, 2, 0), (0, 0, 2)],
    );
    for (final coloring in ChartColoring.values) {
      final options = PdfOptions(coloring: coloring);
      final pdf = await makePdf(chart, options, (
        text: _font('DejaVuSans.ttf'),
        symbols: _font('BizzillaSymbols.ttf'),
      ), finishedSize: '1 × 1 cm');
      final layout = PdfLayout(options, 70, 3, 1, ornamentCount: 3);
      expect(layout.ornamentPages, 1);
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)),
        hasLength(layout.pageCount),
      );
    }
  });

  test('part stitches and backstitches go in the PDF', () async {
    ChartColor thread(String code) => ChartColor(
      color: ThreadList.dmc.withCode(code)!.color.value,
      threads: [ChartThread(brand: 'DMC', code: code)],
    );
    final chart = makePattern(
      Chart(
        id: 'c',
        width: 70,
        height: 3,
        palette: [thread('310'), thread('321'), thread('3865')],
        cells: Uint16List(210)..[0] = 1,
        partStitches: {
          1: Quarters.of(PartStitch.slash, 2).painted(1, 1),
          69: Quarters.of(7, 2),
        },
        // One goes over the edge of the first page.
        backstitches: {StitchLine(50, 0, 70, 3): 3, StitchLine(0, 0, 1, 0): 2},
      ),
    );
    expect(
      [for (final t in threadsInUse(chart)) (t.count, t.use.lines)],
      [(2, 0), (2, 1), (0, 1)],
    );
    for (final coloring in ChartColoring.values) {
      final options = PdfOptions(coloring: coloring);
      final pdf = await makePdf(chart, options, (
        text: _font('DejaVuSans.ttf'),
        symbols: _font('BizzillaSymbols.ttf'),
      ), finishedSize: '1 × 1 cm');
      final layout = PdfLayout(options, 70, 3, 2, lineColorCount: 2);
      expect(layout.backstitchPages, 1);
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)),
        hasLength(layout.pageCount),
      );
    }
  });

  // Pattern Keeper was tried with these on 27 December 2026.
  test('Pattern Keeper shows whole symbols, and asks for blends', () async {
    ChartThread thread(String code, [String brand = 'DMC']) =>
        ChartThread(brand: brand, code: code, strands: 1);
    final chart = makePattern(
      Chart(
        id: 'c',
        width: 3,
        height: 1,
        palette: [
          ChartColor(color: 0, threads: [thread('310')]),
          ChartColor(color: 1, threads: [thread('310'), thread('3799')]),
          ChartColor(
            color: 2,
            threads: [thread('310'), thread('403', 'Anchor')],
          ),
        ],
        cells: Uint16List.fromList([1, 2, 3]),
      ),
    );
    expect(threadsInUse(chart).map(numberInPdf), [
      'DMC 310',
      'Blend DMC 310 + 3799',
      'Blend DMC 310 + Anchor 403',
    ]);
    final pdf = await makePdf(chart, const PdfOptions(), (
      text: _font('DejaVuSans.ttf'),
      symbols: _font('BizzillaSymbols.ttf'),
    ), finishedSize: '1 × 1 cm');
    expect(
      latin1.decode(pdf),
      matches(RegExp(r'/FontName/BizzillaSymbols[^>]*/CapHeight 1000\b')),
    );
  });
}
