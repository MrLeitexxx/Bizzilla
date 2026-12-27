import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:test/test.dart';

/// A small file as other programs write it, with [body] after the colours.
Uint8List file(
  String body, {
  String size = 'chartwidth="4" chartheight="3"',
  String colors = '',
}) => utf8.encode('''
<?xml version="1.0" encoding="UTF-8"?>
<chart>
<format comments01="Made for a test"/>
<properties oxsversion="1.0" software="Other" $size charttitle="Owl"
  author="A. Maker" copyright="2026" stitchesperinch="16"/>
<palette>
<palette_item index="0" number="cloth" name="cloth" color="F0E0D0"/>
<palette_item index="1" number="DMC 310" name="Black" color="000000"/>
<palette_item index="2" number="Madeira  2400" name="Black" color="101010"/>
<palette_item index="7" number="" name="My red" color="#ff0000"/>
$colors</palette>
$body
</chart>''');

Chart read(String body) => decodeOxs(file(body)).chart;

List<String> threadsOf(ChartColor color) => [
  for (final t in color.threads) '${t.brand}|${t.code}|${t.name}|${t.strands}',
];

/// Everything but what only Bizzilla has.
Map<String, Object?> content(Chart chart) => Chart(
  id: 'same',
  title: chart.title,
  width: chart.width,
  height: chart.height,
  fabric: chart.fabric,
  palette: [
    for (final c in chart.palette)
      ChartColor(color: c.color, threads: c.threads),
  ],
  cells: chart.cells,
  partStitches: chart.partStitches,
  backstitches: chart.backstitches,
  ornaments: chart.ornaments,
  extra: chart.extra,
).toJson();

void main() {
  test('reads the pattern, its fabric and its threads', () {
    final chart = read('''
<fullstitches>
<stitch x="0" y="0" palindex="1"/><stitch x="3" y="2" palindex="7"/>
<stitch x="1" y="0" palindex="0"/><stitch x="2" y="1" palindex="2"/>
</fullstitches>''');
    expect((chart.width, chart.height, chart.title), (4, 3, 'Owl'));
    expect(chart.cells, [1, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 3]);
    expect(chart.fabric.countPerInch, 16);
    expect(chart.fabric.color, 0xf0e0d0);
    expect(chart.extra, {'author': 'A. Maker', 'copyright': '2026'});
    expect(chart.palette.map((c) => c.color), [0, 0x101010, 0xff0000]);
    expect(chart.palette.expand(threadsOf), [
      'DMC|310|Black|2',
      'Madeira|2400|Black|2',
      '|My red||2',
    ]);
  });

  test('knows the ways to write a thread', () {
    List<String> thread(String attributes, [String inside = '']) => threadsOf(
      decodeOxs(
        file(
          '<fullstitches/>',
          colors:
              '<palette_item index="8" color="AABBCC" $attributes>'
              '$inside</palette_item>',
        ),
      ).chart.palette.last,
    );
    expect(thread('number="dmc B5200" name=""'), ['DMC|B5200||2']);
    expect(thread('number="  310" name="Black"'), ['|310|Black|2']);
    expect(thread('number="DMC310" name="Black"'), ['DMC|310|Black|2']);
    expect(thread('number="Weeks Dye Works 1234" name="A"'), [
      'Weeks Dye Works|1234|A|2',
    ]);
    expect(thread('number="" name="#AABBCC"'), isEmpty);
    expect(thread('number="" name=""'), isEmpty);
    expect(thread('number="DMC 1 + DMC 2" name="A + B" strands="3"'), [
      'DMC|1|A|2',
      'DMC|2|B|1',
    ]);
    expect(
      thread(
        'number="DMC 1/2" name=""',
        '<blend number="DMC 1" name="A" strands="1"/>'
            '<blend number="DMC 2" name="B" strands="1"/>',
      ),
      ['DMC|1|A|1', 'DMC|2|B|1'],
    );
  });

  test('reads part stitches, backstitch and quarters', () {
    final chart = read('''
<fullstitches><stitch x="3" y="0" palindex="1"/></fullstitches>
<partstitches>
<partstitch x="0" y="0" palindex1="1" palindex2="0" direction="1"/>
<partstitch x="1" y="0" palindex1="0" palindex2="2" direction="2"/>
<partstitch x="2" y="0" palindex1="1" palindex2="2" direction="2"/>
<partstitch x="3" y="0" palindex1="0" palindex2="2" direction="3"/>
<partstitch x="0" y="1" palindex1="1" palindex2="1" direction="1"/>
</partstitches>
<backstitches>
<backstitch x1="4" x2="1.5" y1="3" y2="0" palindex="2" objecttype="backstitch"/>
<backstitch x1="1" x2="1" y1="1" y2="1" palindex="2" objecttype="backstitch"/>
</backstitches>
<ornaments_inc_knots_and_beads>
<object x1="1,5" y1="1" palindex="1" objecttype="quarter"/>
<object x1="2" y1="1" palindex="1" objecttype="tent" direction="1"/>
</ornaments_inc_knots_and_beads>''');
    int without(int corner) => 15 & ~(1 << corner);
    expect(chart.partStitches, {
      0: Quarters.of(without(topRight), 1),
      1: Quarters.of(without(topLeft), 2),
      2: Quarters.of(without(bottomRight), 1).painted(1 << bottomRight, 2),
      // What was under a part stitch shows beside it.
      3: Quarters.of(15, 1).painted(PartStitch.slash, 2),
      5: Quarters.of(1 << topRight, 1),
      6: Quarters.of(PartStitch.backslash, 1),
    });
    // Two halves in one colour are a full stitch.
    expect(chart.cells, [0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0]);
    expect(chart.backstitches, {StitchLine(1.5, 0, 4, 3): 2});
  });

  test('reads French knots and beads', () {
    final result = decodeOxs(
      file('''
<fullstitches><stitch x="0" y="0" palindex="1"/></fullstitches>
<ornaments_inc_knots_and_beads>
<object objecttype="knot" palindex="2" x1="1" y1="0,5"/>
<object objecttype="knot" palindex="2" x1="1" y1="0,5"/>
<object x1="3.6875" y1="3" palindex="7" objecttype="bead3mm"/>
<object x1="0" y1="0" palindex="1" objecttype="Bead"/>
<object x1="2" y1="0" palindex="1" objecttype="bead0mm"/>
<object x1="2" y1="1" palindex="0" objecttype="bead"/>
</ornaments_inc_knots_and_beads>'''),
    );
    expect(result.leftOut, isEmpty);
    expect(result.chart.ornaments, {
      StitchPoint(1, 0.5): const Ornament(OrnamentKind.knot, 2),
      StitchPoint(3.6875, 3): const Ornament(OrnamentKind.bead, 3, size: 3),
      StitchPoint(0, 0): const Ornament(OrnamentKind.bead, 1),
      StitchPoint(2, 0): const Ornament(OrnamentKind.bead, 1),
    });
  });

  test('says what it leaves out', () {
    final result = decodeOxs(
      file('''
<fullstitches>
<stitch x="4" y="0" palindex="1"/><stitch x="0" y="0" palindex="1" marked="true"/>
</fullstitches>
<backstitches>
<backstitch x1="0" x2="1" y1="0" y2="0" palindex="1" objecttype="daisy"/>
</backstitches>
<ornaments_inc_knots_and_beads>
<object x1="1" y1="1" palindex="1" objecttype="knot"/>
<object x1="1" y1="1" palindex="1" objecttype="bead"/>
<object x1="9" y1="1" palindex="1" objecttype="bead"/>
<object x1="1" y1="1" palindex="1" objecttype="queen3x3"/>
</ornaments_inc_knots_and_beads>
<commentboxes><commentbox boxwords="Hello"/></commentboxes>'''),
    );
    expect(result.leftOut, {
      OxsLeftOut.outside: 2,
      OxsLeftOut.doneMarks: 1,
      OxsLeftOut.asBackstitch: 1,
      // One is a bead in the place of a knot.
      OxsLeftOut.otherStitches: 2,
      OxsLeftOut.notes: 1,
    });
    expect(result.chart.backstitches, hasLength(1));
  });

  test('allows for other ways of counting and writing', () {
    // From 1, which shows because the last square would be outside.
    final fromOne = read('''
<fullstitches>
<stitch x="1" y="1" palindex="1"/><stitch x="4" y="3" palindex="2"/>
</fullstitches>
<backstitches>
<backstitch x1="1" y1="1" x2="5" y2="4" palindex="1"/>
</backstitches>
<ornaments_inc_knots_and_beads>
<object x1="1.5" y1="4" palindex="1" objecttype="knot"/>
</ornaments_inc_knots_and_beads>''');
    expect(fromOne.ornaments.keys, [StitchPoint(0.5, 3)]);
    expect(fromOne.cells, [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2]);
    expect(fromOne.backstitches.keys, [StitchLine(0, 0, 4, 3)]);

    // Without a size.
    const stitch =
        '<fullstitches><stitch x="4" y="1" palindex="1"/></fullstitches>';
    final sized = decodeOxs(file(stitch, size: '')).chart;
    expect((sized.width, sized.height), (5, 2));

    // Other encodings.
    final text = utf8.decode(file(stitch, size: '')).replaceAll('Owl', 'Fée');
    final wide = Uint8List.fromList([
      0xff, 0xfe, //
      for (final unit in text.codeUnits) ...[unit & 0xff, unit >> 8],
    ]);
    for (final bytes in [
      utf8.encode('\ufeff$text'),
      latin1.encode(text),
      wide,
    ]) {
      expect(isOxs(bytes), isTrue);
      expect(decodeOxs(bytes).chart.title, 'Fée');
    }
  });

  test('refuses damaged files, and anything else', () {
    const stitch =
        '<fullstitches><stitch x="0" y="0" palindex="1"/></fullstitches>';
    final good = file(stitch);
    expect(decodeOxs(good).chart.cells.first, 1);
    for (final cut in [good.length ~/ 3, good.length ~/ 2, good.length - 9]) {
      expect(
        () => decodeOxs(Uint8List.sublistView(good, 0, cut)),
        throwsFormatException,
        reason: 'cut off at $cut',
      );
    }
    for (final bad in [
      '<fullstitches><stitch x="0" y="0" palindex="9"/></fullstitches>',
      '<fullstitches><stitch x="0" palindex="1"/></fullstitches>',
      '<fullstitches><stitch x="a" y="0" palindex="1"/></fullstitches>',
      '<backstitches><backstitch x1="NaN" y1="0" x2="1" y2="1" '
          'palindex="1"/></backstitches>',
    ]) {
      expect(() => decodeOxs(file(bad)), throwsFormatException, reason: bad);
    }
    for (final other in ['', 'PK', '<html></html>', '<?xml version="1.0"?>']) {
      expect(isOxs(utf8.encode(other)), isFalse);
      expect(() => decodeOxs(utf8.encode(other)), throwsFormatException);
    }
    // Before using any memory for it.
    for (final size in ['100000', '999999999']) {
      expect(
        () => decodeOxs(
          file(stitch, size: 'chartwidth="$size" chartheight="$size"'),
        ),
        throwsA(isA<TooLargeException>()),
      );
    }
  });

  test('damage never gives anything but a FormatException', () {
    final random = Random(1);
    final good = file('''
<fullstitches><stitch x="0" y="0" palindex="1"/></fullstitches>
<partstitches>
<partstitch x="1" y="0" palindex1="1" palindex2="2" direction="1"/>
</partstitches>
<backstitches>
<backstitch x1="4" x2="1.5" y1="3" y2="0" palindex="2"/>
</backstitches>''');
    for (var i = 0; i < 2000; i++) {
      final bytes = Uint8List.fromList(good);
      for (var j = 0; j <= i % 4; j++) {
        bytes[random.nextInt(bytes.length)] = 32 + random.nextInt(95);
      }
      try {
        decodeOxs(bytes);
      } on FormatException {
        // As it should be.
      }
    }
  });

  test('knows the brands however they are written', () {
    final chart = Chart(
      id: 'c',
      width: 2,
      height: 1,
      palette: const [
        ChartColor(
          color: 1,
          threads: [ChartThread(brand: 'MADEIRA', code: '0101', name: '')],
        ),
        ChartColor(
          color: 2,
          threads: [ChartThread(brand: 'cosmo', code: '480A', name: '')],
        ),
      ],
      cells: Uint16List.fromList([1, 2]),
    );
    final read = decodeOxs(encodeOxs(chart)).chart;
    expect(read.palette.map((c) => c.threads.single.number), [
      'Madeira 0101',
      'Cosmo 480A',
    ]);
  });

  test('what Bizzilla writes opens again unchanged', () {
    final random = Random(2);
    const width = 23, height = 17;
    final palette = [
      const ChartColor(
        color: 0,
        threads: [ChartThread(brand: 'DMC', code: '310', name: 'Black & <co>')],
      ),
      const ChartColor(color: 0xff8000),
      const ChartColor(
        color: 0x123456,
        threads: [
          ChartThread(brand: 'DMC', code: '1', name: 'A', strands: 1),
          ChartThread(brand: 'Anchor', code: '2', name: 'B', strands: 1),
        ],
      ),
    ];
    for (var i = 0; i < 200; i++) {
      final cells = Uint16List(width * height);
      final parts = <int, Quarters>{};
      for (var cell = 0; cell < cells.length; cell++) {
        if (random.nextBool()) {
          cells[cell] = random.nextInt(4);
          continue;
        }
        var quarters = Quarters.none;
        for (final part in [
          PartStitch.slash,
          PartStitch.backslash,
          for (var corner = 0; corner < 4; corner++) 1 << corner,
          for (var corner = 0; corner < 4; corner++) 15 & ~(1 << corner),
        ]..shuffle(random)) {
          if (random.nextInt(3) == 0) {
            quarters = quarters.painted(part, random.nextInt(4));
          }
        }
        if (!quarters.isEmpty && !quarters.isWhole) parts[cell] = quarters;
      }
      final chart = Chart(
        id: 'c',
        title: 'Test',
        width: width,
        height: height,
        fabric: const Fabric(
          name: 'Linen',
          countPerInch: 13.97,
          color: 0xeeddcc,
        ),
        palette: palette,
        cells: cells,
        partStitches: parts,
        backstitches: {
          for (var j = 0; j < 20; j++)
            StitchLine(
              random.nextInt(width * 2) / 2,
              random.nextInt(8) + 0.5,
              random.nextInt(width),
              9 + random.nextInt(8),
            ): 1 + random.nextInt(3),
        },
        ornaments: {
          for (var j = 0; j < 12; j++)
            StitchPoint(
              random.nextInt(width * 2 + 1) / 2,
              random.nextInt(8) / 2,
            ): Ornament(
              OrnamentKind.values[j % 2],
              1 + random.nextInt(3),
              size: j % 4 == 1 ? 2.5 : null,
            ),
        },
        extra: {'author': 'Me'},
      );
      final result = decodeOxs(encodeOxs(chart));
      expect(result.leftOut, isEmpty);
      expect(content(result.chart), content(chart));
    }
  });
}
