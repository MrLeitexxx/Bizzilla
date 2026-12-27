import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

Chart chart({String id = 'c1', String title = 'Boat', List<int>? cells}) =>
    Chart(
      id: id,
      revision: 7,
      title: title,
      stage: ChartStage.pattern,
      width: 3,
      height: 2,
      fabric: const Fabric(name: 'Linen', countPerInch: 27.5, color: 0xf0e0d0),
      palette: const [
        ChartColor(
          color: 0x000000,
          threads: [ChartThread(brand: 'DMC', code: '310', name: 'Black')],
          symbol: ChartSymbol(id: 'triangle', path: 'M0 10 L5 0 L10 10 Z'),
          extra: {'later': true},
        ),
        ChartColor(
          color: 0xfded54,
          threads: [
            ChartThread(brand: 'DMC', code: '307', name: 'Lemon', strands: 1),
            ChartThread(brand: 'Anchor', code: '289', strands: 1),
          ],
        ),
        ChartColor(color: 0x00ff0a),
      ],
      cells: Uint16List.fromList(cells ?? [1, 1, 2, 0, 0, 3]),
      partStitches: {3: Quarters.of(PartStitch.slash, 2).painted(1, 3)},
      backstitches: {StitchLine(1, 2, 0, 0.5): 1},
      ornaments: {
        StitchPoint(1.5, 0): const Ornament(OrnamentKind.knot, 2),
        StitchPoint(0, 2): const Ornament(OrnamentKind.bead, 1, size: 3),
      },
      otherOrnaments: const [
        {
          'kind': 'sequin',
          'points': [
            [0, 0.5],
          ],
        },
      ],
      extra: const {
        'designer': {'name': 'Ġużeppi'},
      },
    );

BizzillaFile project() => BizzillaFile(
  id: 'p1',
  title: 'My <boat> & "sea"',
  photo: Uint8List.fromList([0xff, 0xd8, 1, 2, 3]),
  photoName: 'luzzu.jpg',
  photoSize: (width: 40, height: 30),
  photoUncorrected: true,
  preview: Uint8List.fromList([9, 9]),
  charts: [
    chart(),
    chart(id: 'c2'),
  ],
  colorVersions: [
    ColorVersion(
      id: 'v1',
      number: 3,
      matching: ColorMatching.natural,
      brand: 'DMC',
      count: 50,
      picked: [0x010203],
      colors: [0xffffff, 0x00000a],
      squareVersions: [
        SquareVersion(
          id: 's1',
          number: 2,
          hidden: true,
          squareSize: 4,
          rule: SquareRule.mostCommon,
          chartId: 'c1',
          patterns: [PatternVersion(number: 1, chartId: 'c2')],
          extra: const {'note': 'x'},
        ),
      ],
      extra: const {'mode': 'natural'},
    ),
  ],
  histories: {
    'c1': ChartHistory(
      chartRevision: 7,
      palette: const [
        ChartColor(color: 1),
        ChartColor(color: 2),
        ChartColor(color: 3),
      ],
      chartColors: [1, 3, 2],
      done: [
        HistoryEdit(
          Int32List.fromList([5, 0, 1]),
          Uint16List.fromList([0, 2, 2]),
          Uint16List.fromList([1, 3, 3]),
          partStitches: {3: (Quarters.none, Quarters.of(PartStitch.slash, 3))},
          backstitches: {StitchLine(0, 0, 1, 1): (2, 0)},
          ornaments: {
            StitchPoint(1, 1): (
              const Ornament(OrnamentKind.bead, 3, size: 2.5),
              null,
            ),
          },
        ),
      ],
      undone: [
        HistoryEdit(
          Int32List.fromList([2]),
          Uint16List.fromList([1]),
          Uint16List.fromList([0]),
        ),
      ],
    ),
  },
  manifestExtra: const {'savedBy': 'later version'},
  projectExtra: const {
    'view': {'zoom': 2},
  },
  otherFiles: {
    'notes/a.txt': Uint8List.fromList([7]),
  },
);

/// Everything in the file, unzipped, for comparing.
Map<String, String> contents(Uint8List bytes) => {
  for (final file in ZipDecoder().decodeBytes(bytes, verify: true))
    file.name: base64.encode(file.content),
};

/// Rewrites one file inside the project.
Uint8List edit(String name, Object? Function(Map<String, dynamic>) change) {
  final archive = Archive();
  for (final file in ZipDecoder().decodeBytes(project().encode())) {
    final bytes = file.name == name
        ? utf8.encode(
            jsonEncode(
              change(
                jsonDecode(utf8.decode(file.content)) as Map<String, dynamic>,
              ),
            ),
          )
        : file.content;
    archive.add(ArchiveFile.bytes(file.name, bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}

void main() {
  test('saving and opening changes nothing, unknown parts included', () {
    final bytes = project().encode();
    final reopened = BizzillaFile.decode(bytes);
    expect(contents(reopened.encode()), contents(bytes));

    expect(reopened.title, 'My <boat> & "sea"');
    expect(reopened.photo, [0xff, 0xd8, 1, 2, 3]);
    expect(reopened.photoName, 'luzzu.jpg');
    expect(reopened.photoSize, (width: 40, height: 30));
    expect(reopened.photoUncorrected, isTrue);
    expect(reopened.otherFiles.keys, ['notes/a.txt']);
    final c = reopened.charts.first;
    expect(c.cells, [1, 1, 2, 0, 0, 3]);
    expect(c.palette[1].threads[1].code, '289');
    expect(c.palette[0].extra, {'later': true});
    expect(c.extra['designer'], {'name': 'Ġużeppi'});
    expect(c.fabric.countPerInch, 27.5);
    final v = reopened.colorVersions.single;
    expect((v.number, v.brand, v.count), (3, 'DMC', 50));
    expect(v.matching, ColorMatching.natural);
    expect(v.colors, [0xffffff, 0x00000a]);
    expect(v.squareVersions.single.rule, SquareRule.mostCommon);
    final h = reopened.histories['c1']!;
    expect(h.done.single.cells, [0, 1, 5]);
    expect(h.done.single.after, [3, 3, 1]);
    expect(h.done.single.partStitches.keys, [3]);
    expect(h.done.single.backstitches, {StitchLine(1, 1, 0, 0): (2, 0)});
    expect(h.done.single.ornaments, {
      StitchPoint(1.0, 1): (
        const Ornament(OrnamentKind.bead, 3, size: 2.5),
        null,
      ),
    });
    expect(c.ornaments, chart().ornaments);
    expect(c.otherOrnaments, chart().otherOrnaments);
  });

  test('matches the format in the guide', () {
    final json = jsonDecode(
      utf8.decode(
        ZipDecoder()
            .decodeBytes(project().encode())
            .find('charts/c1.json')!
            .content,
      ),
    );
    expect(json['fullStitches'], [
      [
        [2, 1],
        [1, 2],
      ],
      [
        [2, 0],
        [1, 3],
      ],
    ]);
    expect(json['palette'][0], {
      'index': 1,
      'threads': [
        {'brand': 'DMC', 'code': '310', 'name': 'Black', 'strands': 2},
      ],
      'color': '#000000',
      'symbol': {'id': 'triangle', 'path': 'M0 10 L5 0 L10 10 Z'},
      'later': true,
    });
  });

  group('versions', () {
    Uint8List version(int major, int minor) => edit(
      'manifest.json',
      (m) => m..['version'] = {'major': major, 'minor': minor},
    );

    test('reads later minor versions, but not major ones', () {
      expect(BizzillaFile.decode(version(1, 9)).id, 'p1');
      expect(
        () => BizzillaFile.decode(version(2, 0)),
        throwsA(isA<NewerFormatException>()),
      );
      expect(
        () => BizzillaFile.decodeCharts(version(2, 0)),
        throwsA(isA<NewerFormatException>()),
      );
    });

    test('drops a history that no longer fits, and nothing else', () {
      final changed = BizzillaFile.decode(
        edit('charts/c1.json', (c) => c..['revision'] = 8),
      );
      expect(changed.histories, isEmpty);
      expect(changed.charts, hasLength(2));
      final unknown = BizzillaFile.decode(
        edit(
          'history/c1.json',
          (h) => h
            ..['undone'] = [
              {'type': 'symbol'},
            ],
        ),
      );
      expect(unknown.histories, isEmpty);
    });

    test('a revision goes up only if something changed', () {
      final saved = chart();
      expect(chart().withRevision(1).revisedFrom(saved).revision, 7);
      expect(chart(title: 'Ship').revisedFrom(saved).revision, 8);
      expect(chart(cells: [1, 1, 2, 0, 0, 0]).revisedFrom(saved).revision, 8);
    });
  });

  group('damage', () {
    test('any cut is noticed', () {
      final bytes = project().encode();
      for (var length = 0; length < bytes.length; length++) {
        expect(
          () => BizzillaFile.decode(Uint8List.sublistView(bytes, 0, length)),
          throwsFormatException,
          reason: 'cut to $length',
        );
      }
    });

    test('changed bytes never crash it or change a chart unnoticed', () {
      final original = project();
      final bytes = original.encode();
      final random = Random(1);
      for (var i = 0; i < 4000; i++) {
        final damaged = Uint8List.fromList(bytes);
        for (var n = 0; n <= random.nextInt(3); n++) {
          damaged[random.nextInt(bytes.length)] = random.nextInt(256);
        }
        try {
          final read = BizzillaFile.decode(damaged);
          for (final (at, c) in read.charts.indexed) {
            expect(c.cells, original.charts[at].cells);
          }
        } on FormatException {
          // Noticed, as it should be.
        }
      }
    });

    test('wrong contents are refused', () {
      final bad = <String, Uint8List>{
        'nothing': Uint8List(0),
        'another ZIP': ZipEncoder().encodeBytes(
          Archive()..add(ArchiveFile.string('a.txt', 'hello')),
        ),
        'manifest without charts': edit(
          'manifest.json',
          (m) => m
            ..['charts'] = [
              {'id': 'zz', 'file': 'charts/zz.json'},
            ],
        ),
        'manifest that is a list': edit('manifest.json', (m) => [m]),
        'unsafe ID': edit('manifest.json', (m) => m..['id'] = '../../x'),
        'missing photo': edit(
          'project.json',
          (p) => p..['photo'] = {'file': 'source/none.jpg'},
        ),
        'null hidden': edit(
          'project.json',
          (p) => p..['colorVersions'][0]['hidden'] = null,
        ),
        for (final MapEntry(:key, :value) in <String, dynamic>{
          'width': 4,
          'height': -1,
          'revision': 0,
          'stage': 'x',
          'fabric': null,
          'palette': <Object>[],
          'fullStitches': [
            [
              [3, 1],
            ],
          ],
        }.entries)
          'chart $key': edit('charts/c1.json', (c) => c..[key] = value),
        for (final run in [
          [4, 1],
          [3, 9],
          [3, -1],
          [0, 1],
          [3],
          'x',
          [3.0, 1],
          [3, 70000],
        ])
          'stitches $run': edit(
            'charts/c1.json',
            (c) => c..['fullStitches'][0] = [run],
          ),
        'enormous chart': edit(
          'charts/c1.json',
          (c) => c
            ..['width'] = 1 << 30
            ..['height'] = 1 << 30,
        ),
        for (final run in [
          [0, 7, 0, 1],
          [6, 1, 0, 1],
          [-1, 1, 0, 1],
          [0, 1, 0, 9],
          [0, 1],
        ])
          'history $run': edit(
            'history/c1.json',
            (h) => h
              ..['done'] = [
                {
                  'type': 'stitches',
                  'runs': [run],
                },
              ],
          ),
      };
      bad.forEach((name, bytes) {
        expect(
          () => BizzillaFile.decode(bytes),
          throwsFormatException,
          reason: name,
        );
      });
    });

    test('charts can still be read if the rest is damaged', () {
      final bytes = edit('project.json', (p) => null);
      expect(() => BizzillaFile.decode(bytes), throwsFormatException);
      expect(BizzillaFile.decodeCharts(bytes), hasLength(2));
    });
  });

  test('refuses to save versions without their charts', () {
    expect(
      () => BizzillaFile(
        id: 'p',
        photo: Uint8List(1),
        charts: [chart()],
        histories: {
          'zz': ChartHistory(
            chartRevision: 1,
            palette: const [],
            chartColors: const [],
            done: const [],
            undone: const [],
          ),
        },
      ),
      throwsFormatException,
    );
  });

  group('OXS', () {
    test('holds every stitch, thread and size', () {
      final xml = XmlDocument.parse(
        utf8.decode(encodeOxs(chart(title: 'A "b" <c> & \u0001 ż'))),
      );
      final properties = xml.rootElement.getElement('properties')!;
      expect(properties.getAttribute('chartwidth'), '3');
      expect(properties.getAttribute('chartheight'), '2');
      expect(properties.getAttribute('palettecount'), '3');
      expect(properties.getAttribute('stitchesperinch'), '27.5');
      expect(properties.getAttribute('charttitle'), 'A "b" <c> &   ż');
      expect(
        [
          for (final item in xml.findAllElements('palette_item'))
            '${item.getAttribute('index')}|${item.getAttribute('number')}|'
                '${item.getAttribute('name')}|${item.getAttribute('color')}',
        ],
        [
          '0|cloth|cloth|F0E0D0',
          '1|DMC 310|Black|000000',
          '2|DMC 307 + Anchor 289|Lemon|FDED54',
          '3||#00FF0A|00FF0A',
        ],
      );
      expect(
        [
          for (final s in xml.findAllElements('stitch'))
            '${s.getAttribute('x')},${s.getAttribute('y')}:'
                '${s.getAttribute('palindex')}',
        ],
        ['0,0:1', '1,0:1', '2,0:2', '2,1:3'],
      );
    });
  });
}
