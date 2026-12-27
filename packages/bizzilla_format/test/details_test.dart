import 'dart:convert';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

const black = ChartColor(
  color: 0,
  threads: [ChartThread(brand: 'DMC', code: '310')],
  symbol: ChartSymbol(id: 'heart', path: 'M0 0Z'),
);
const red = ChartColor(
  color: 0xff0000,
  symbol: ChartSymbol(id: 'star', path: 'M1 0Z'),
);

Chart chart({
  Map<int, Quarters> parts = const {},
  Map<StitchLine, int> lines = const {},
  Map<StitchPoint, Ornament> ornaments = const {},
}) => Chart(
  id: 'c',
  width: 3,
  height: 2,
  palette: const [black, red],
  cells: Uint16List.fromList([1, 0, 0, 0, 0, 0]),
  partStitches: parts,
  backstitches: lines,
  ornaments: ornaments,
);

/// As a file, changed by [change], and back.
Chart reopened(Chart chart, [void Function(Map<String, dynamic>)? change]) {
  final json = jsonDecode(jsonEncode(chart.toJson())) as Map<String, dynamic>;
  change?.call(json);
  return Chart.fromJson(json);
}

void main() {
  test('quarters make up stitches', () {
    PartStitch s(int corners, int color) => PartStitch(corners, color);
    expect(Quarters.none.stitches, isEmpty);
    // The last colour uses the highest bits.
    final far = Quarters.of(1 << bottomRight, 0xfffe);
    expect(far[bottomRight], 0xfffe);
    expect(far.stitches, [s(1 << bottomRight, 0xfffe)]);
    expect(Quarters.of(PartStitch.slash, 2).stitches, [s(PartStitch.slash, 2)]);
    // Halves cross, with the slash on top.
    expect(
      Quarters.of(
        PartStitch.slash,
        2,
      ).painted(PartStitch.backslash, 1).stitches,
      [s(PartStitch.backslash, 1), s(PartStitch.slash, 2)],
    );
    // A corner of a whole stitch that changes leaves three quarters.
    final corner = Quarters.of(15, 1).painted(1 << topRight, 2);
    expect(corner.isWhole, isFalse);
    expect(corner.stitches, unorderedEquals([s(13, 1), s(2, 2)]));
    // Neighbouring quarters aren't one stitch.
    expect(Quarters.of(3, 1).stitches, [s(1, 1), s(2, 1)]);
    expect(corner.painted(15, 0), Quarters.none);
  });

  test('a line is the same in both directions', () {
    expect(StitchLine(2, 1, 0, 3), StitchLine(0, 3, 2.0, 1));
    expect(StitchLine(3, 1, 0, 1).toJson(), [0, 1, 3, 1]);
    expect(StitchLine(0, 0, 3, 4).length, 5);
    expect({StitchLine(0, 0, 1, 1), StitchLine(1.0, 1, 0, 0)}, hasLength(1));
  });

  test('the file names the colours of part stitches and backstitches', () {
    final original = chart(
      parts: {4: Quarters.of(PartStitch.slash, 2).painted(1, 1)},
      lines: {StitchLine(3, 2, 1.5, 0): 2, StitchLine(0, 0, 1, 0): 2},
    );
    final json = original.toJson();
    expect(json['partStitches'], [
      {
        ...black.toJson(),
        'stitches': [
          [1, 1, 'tl'],
        ],
      },
      {
        ...red.toJson(),
        'stitches': [
          [1, 1, 'tr bl'],
        ],
      },
    ]);
    expect(json['backstitches'], [
      {
        ...red.toJson(),
        'lines': [
          [0, 0, 1, 0],
          [1.5, 0, 3, 2],
        ],
      },
    ]);
    final again = reopened(original);
    expect(again.partStitches, original.partStitches);
    expect(again.backstitches, original.backstitches);
    expect(again.palette, hasLength(2));
    expect(again.revisedFrom(original).revision, 1);
  });

  test('colours come back that version 1.0 left out of the palette', () {
    final original = chart(
      parts: {4: Quarters.of(PartStitch.slash, 2)},
      lines: {StitchLine(0, 0, 1, 0): 1},
    );
    final again = reopened(original, (json) {
      (json['palette'] as List).removeLast();
    });
    expect(again.palette.map((c) => c.color), [0, 0xff0000]);
    expect(again.palette.last.symbol?.id, 'star');
    expect(again.partStitches[4], Quarters.of(PartStitch.slash, 2));

    // Unless another colour has its symbol by now.
    final taken = reopened(original, (json) {
      (json['palette'] as List)
        ..removeLast()
        ..first['symbol'] = {'id': 'star', 'path': 'M1 0Z'};
    });
    expect(taken.palette.last.symbol, isNull);

    // The steps to undo still fit.
    final history = ChartHistory.fromJson({
      'chartRevision': 1,
      'palette': [black.toJson()],
      'chartColors': [1],
      'done': <Object?>[],
      'undone': <Object?>[],
    }, again)!;
    expect(history.chartColors, [1, 2]);
    expect(history.palette, hasLength(2));
  });

  group('knots and beads', () {
    const knot = Ornament(OrnamentKind.knot, 2);
    const bead = Ornament(OrnamentKind.bead, 1);
    final all = {
      StitchPoint(3, 2): bead,
      StitchPoint(0.5, 0.5): knot,
      StitchPoint(0, 0): knot,
      StitchPoint(1, 1): const Ornament(OrnamentKind.bead, 1, size: 3),
    };

    test('are written with their colours', () {
      final json = chart(ornaments: all).toJson()['ornaments']! as List;
      expect(json, [
        {
          ...black.toJson(),
          'kind': 'bead',
          'points': [
            [3, 2],
          ],
        },
        {
          ...black.toJson(),
          'kind': 'bead',
          'size': 3,
          'points': [
            [1, 1],
          ],
        },
        {
          ...red.toJson(),
          'kind': 'knot',
          'points': [
            [0, 0],
            [0.5, 0.5],
          ],
        },
      ]);
      expect(reopened(chart(ornaments: all)).ornaments, all);
    });

    test('keep a colour that an older version left out', () {
      final again = reopened(
        chart(ornaments: all),
        (json) => (json['palette'] as List).removeLast(),
      );
      expect(again.palette.last.color, 0xff0000);
      expect(again.ornaments, all);
    });

    test('are counted apart from stitches', () {
      final uses = chart(ornaments: all).countUses();
      expect((uses[1].stitches, uses[1].beads, uses[1].knots), (1, 2, 0));
      expect((uses[2].stitches, uses[2].beads, uses[2].knots), (0, 0, 2));
      expect(uses[2].isUsed, isTrue);
    });

    test('of a later version stay as they are', () {
      final later = {
        'kind': 'sequin',
        'points': [
          [9, 9],
        ],
      };
      final again = reopened(
        chart(ornaments: all),
        (json) => (json['ornaments'] as List).add(later),
      );
      expect(again.otherOrnaments, [later]);
      expect((again.toJson()['ornaments']! as List).last, later);
      expect(again.copyWith(title: 'x').otherOrnaments, [later]);
    });

    test('that are wrong are refused', () {
      for (final (points, size) in <(Object?, Object?)>[
        (null, null),
        ([null], null),
        (
          [
            [4, 0],
          ],
          null,
        ),
        (
          [
            [0, -0.5],
          ],
          null,
        ),
        (
          [
            [0, 0, 0],
          ],
          null,
        ),
        (
          [
            [0, '0'],
          ],
          null,
        ),
        (<Object?>[], 'large'),
        (<Object?>[], 0),
      ]) {
        expect(
          () => reopened(chart(), (json) {
            json['ornaments'] = [
              {...red.toJson(), 'kind': 'bead', 'points': points, 'size': size},
            ];
          }),
          throwsFormatException,
          reason: '$points $size',
        );
      }
      for (final step in <Object?>[
        null,
        [
          [0, 0],
          null,
        ],
        [
          [9, 0],
          null,
          null,
        ],
        [
          [0, 0],
          ['knot', 0],
          null,
        ],
        [
          [0, 0],
          ['knot', 2],
          null,
        ],
        [
          [0, 0],
          ['cat', 1],
          null,
        ],
        [
          [0, 0],
          ['bead', 1, -1],
          null,
        ],
      ]) {
        expect(
          () => ChartHistory.fromJson(
            {
              'chartRevision': 1,
              'palette': [black.toJson()],
              'chartColors': [1],
              'done': [
                {
                  'type': 'ornaments',
                  'runs': <Object?>[],
                  'ornaments': [step],
                },
              ],
              'undone': <Object?>[],
            },
            Chart(
              id: 'c',
              width: 1,
              height: 1,
              palette: const [black],
              cells: Uint16List(1),
            ),
          ),
          throwsFormatException,
          reason: '$step',
        );
      }
    });
  });

  test('wrong details are refused', () {
    void expectBad(String field, Object? items) => expect(
      () => reopened(chart(), (json) {
        json[field] = [
          {
            ...red.toJson(),
            field == 'partStitches' ? 'stitches' : 'lines': items,
          },
        ];
      }),
      throwsFormatException,
      reason: '$items',
    );
    for (final bad in <Object?>[
      null,
      [null],
      [
        [3, 0, 'tl'],
      ],
      [
        [0, -1, 'tl'],
      ],
      [
        [0, 0, 'middle'],
      ],
      [
        [0, 0, ''],
      ],
    ]) {
      expectBad('partStitches', bad);
    }
    for (final bad in <Object?>[
      [
        [0, 0, 1],
      ],
      [
        [0, 0, 0, 0],
      ],
      [
        [0, 0, 4, 0],
      ],
      [
        [0, 0, 1, '1'],
      ],
    ]) {
      expectBad('backstitches', bad);
    }
  });

  test('counts what each colour is used for', () {
    final uses = chart(
      parts: {1: Quarters.of(13, 1).painted(2, 2)},
      lines: {StitchLine(0, 0, 3, 0): 2, StitchLine(0, 0, 0, 2): 2},
    ).countUses();
    expect((uses[1].full, uses[1].parts, uses[1].quarters), (1, 1, 3));
    expect((uses[2].stitches, uses[2].quarters), (1, 1));
    expect((uses[2].lines, uses[2].length), (2, 5));
  });

  test('OXS has part stitches as others write them', () {
    String directionOf(Quarters quarters) {
      final xml = XmlDocument.parse(
        utf8.decode(encodeOxs(chart(parts: {4: quarters}))),
      );
      return [
        for (final p in xml.findAllElements('partstitch'))
          [
            for (final name in [
              'x',
              'y',
              'direction',
              'palindex1',
              'palindex2',
            ])
              p.getAttribute(name),
          ].join(' '),
        for (final o in xml.findAllElements('object'))
          [
            for (final name in ['objecttype', 'x1', 'y1', 'palindex'])
              o.getAttribute(name),
          ].join(' '),
      ].join(', ');
    }

    int without(int corner) => 15 & ~(1 << corner);
    // Direction 1 splits the square like a backslash, 2 like a slash.
    expect(directionOf(Quarters.of(without(topRight), 1)), '1 1 1 1 0');
    expect(directionOf(Quarters.of(without(bottomLeft), 1)), '1 1 1 0 1');
    expect(directionOf(Quarters.of(without(bottomRight), 1)), '1 1 2 1 0');
    expect(directionOf(Quarters.of(without(topLeft), 1)), '1 1 2 0 1');
    expect(
      directionOf(Quarters.of(without(topRight), 1).painted(1 << topRight, 2)),
      '1 1 1 1 2',
    );
    expect(directionOf(Quarters.of(PartStitch.slash, 2)), '1 1 3 2 0');
    expect(directionOf(Quarters.of(PartStitch.backslash, 2)), '1 1 4 2 0');
    expect(directionOf(Quarters.of(1 << bottomLeft, 2)), 'quarter 1.25 1.75 2');
  });

  test('OXS has backstitches', () {
    final xml = XmlDocument.parse(
      utf8.decode(encodeOxs(chart(lines: {StitchLine(0.5, 0, 3, 2): 2}))),
    );
    final line = xml.findAllElements('backstitch').single;
    expect(
      [
        for (final name in ['x1', 'y1', 'x2', 'y2', 'palindex'])
          line.getAttribute(name),
      ],
      ['0.5', '0', '3', '2', '2'],
    );
  });
}
