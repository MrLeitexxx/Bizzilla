import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = StitchColor(Rgb(255, 0, 0));
const blue = StitchColor(Rgb(0, 0, 255));

StitchPattern bare(int width, int height) =>
    StitchPattern(width, height, [], Uint16List(width * height));

/// Everything that is on a pattern, and its size.
String look(StitchPattern p) {
  final parts = p.partStitches.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return [
    '${p.width} x ${p.height}',
    [for (final cell in p.cells) cell == 0 ? '-' : p.palette[cell - 1]],
    for (final part in parts)
      '${part.key}: ${[for (final c in part.value.colors) c == 0 ? '-' : p.palette[c - 1]]}',
    ...[
      for (final MapEntry(key: l, value: c) in p.backstitches.entries)
        '${l.x1} ${l.y1} ${l.x2} ${l.y2} ${p.palette[c - 1]}',
      for (final MapEntry(key: at, value: o) in p.ornaments.entries)
        '${at.x} ${at.y} ${o.kind} ${p.palette[o.color - 1]}',
    ]..sort(),
  ].join('\n');
}

void main() {
  test('adds and takes away on each side', () {
    final e = PatternEditor(bare(3, 2))..paint([0, 5], red);
    expect(
      e.resize(const CanvasChange(left: 1, top: 2, right: 3, bottom: 1)),
      isTrue,
    );
    expect((e.pattern.width, e.pattern.height), (7, 5));
    expect(e.pattern.colorOf(2 * 7 + 1), red);
    expect(e.pattern.colorOf(3 * 7 + 3), red);
    expect(e.pattern.stitchCounts(), {red: 2});
    expect(e.origin, const Point(1, 2));

    // Cuts off the first stitch.
    e.resize(const CanvasChange(left: -2, top: -2, right: -3, bottom: -1));
    expect((e.pattern.width, e.pattern.height), (2, 2));
    expect(e.pattern.cells, [0, 0, 0, 1]);
    expect(e.origin, const Point(-1, 0));

    expect(e.undo(), isTrue);
    expect(e.pattern.stitchCounts(), {red: 2});
    expect(e.undo(), isTrue);
    expect((e.pattern.width, e.pattern.height), (3, 2));
    expect(e.pattern.cells, [1, 0, 0, 0, 0, 1]);
    expect(e.origin, const Point(0, 0));
    e
      ..redo()
      ..redo();
    expect(e.pattern.cells, [0, 0, 0, 1]);
  });

  test('refuses what is impossible, and does nothing without a change', () {
    final e = PatternEditor(bare(3, 2));
    expect(e.resize(const CanvasChange()), isFalse);
    expect(e.canUndo, isFalse);
    for (final change in const [
      CanvasChange(left: -3),
      CanvasChange(left: -2, right: -1),
      // Nothing of the old pattern would stay.
      CanvasChange(left: -3, right: 5),
      CanvasChange(bottom: 1 << 40),
    ]) {
      expect(() => e.resize(change), throwsArgumentError);
    }
  });

  test('tells what would be cut off, and where the stitches are', () {
    final e = PatternEditor(bare(6, 6));
    expect(e.pattern.stitchedArea, isNull);
    e
      ..paint([7, 14], red)
      ..drawLines([StitchLine(2, 2, 5, 2)], blue)
      ..putOrnaments([StitchPoint(5, 4)], OrnamentKind.bead, red);
    expect(e.pattern.stitchedArea, const Rectangle(1, 1, 4, 3));
    final lost = e.pattern.cutOffBy(const CanvasChange(left: -2, bottom: -3));
    expect((lost.full, lost.lines, lost.knots, lost.beads), (1, 0, 0, 1));
    expect(e.pattern.cutOffBy(const CanvasChange(top: -1)).isUsed, isFalse);
  });

  test('one knot on the last corner has an area too', () {
    final e = PatternEditor(bare(3, 3))
      ..putOrnaments([StitchPoint(3, 3)], OrnamentKind.knot, red);
    expect(e.pattern.stitchedArea, const Rectangle(2, 2, 1, 1));
  });

  test('random work with changes of size survives undoing and saving', () {
    final random = Random(22);
    int n(int max) => random.nextInt(max);
    for (var round = 0; round < 60; round++) {
      final e = PatternEditor(bare(6, 5));
      final seen = [look(e.pattern)];
      for (var i = 0; i < 25; i++) {
        final StitchPattern(:width, :height) = e.pattern;
        final color = n(2) == 0 ? red : blue;
        final x = n(width), y = n(height);
        final changed = switch (n(6)) {
          0 => e.paint([for (var k = 0; k < 6; k++) n(width * height)], color),
          1 => e.paintParts({n(width * height): 1 + n(14)}, color),
          2 => e.drawLines([StitchLine(x, y, x + 1, y + 1)], color),
          3 => e.putOrnaments(
            [StitchPoint(x, y)],
            OrnamentKind.values[n(OrnamentKind.values.length)],
            color,
          ),
          _ => () {
            final change = CanvasChange(
              left: n(5) - 2,
              top: n(5) - 2,
              right: n(5) - 2,
              bottom: n(5) - 2,
            );
            return change.fits(width, height) && e.resize(change);
          }(),
        };
        if (changed) seen.add(look(e.pattern));
      }
      final last = e.origin;
      final undone = n(seen.length);
      for (var i = 0; i < undone; i++) {
        e.undo();
      }

      // Through the bytes of a file.
      final (chart, history) = chartFromEditor(e);
      final file = BizzillaFile.decode(
        BizzillaFile(
          id: 'p',
          photo: Uint8List(1),
          charts: [chart],
          histories: {chart.id: history},
        ).encode(),
      );
      final opened = editorFromChart(
        file.charts.single,
        file.histories[chart.id],
        e.origin,
      );
      for (final editor in [e, opened]) {
        while (editor.redo()) {}
        expect(editor.origin, last);
        for (final state in seen.reversed) {
          expect(look(editor.pattern), state);
          expect(editor.undo(), state != seen.first || editor.canUndo);
        }
        expect(editor.canUndo, isFalse);
        expect(editor.origin, const Point(0, 0));
      }
    }
  });

  test('a history whose sizes make no sense is left out', () {
    final e = PatternEditor(bare(6, 5))
      ..paint([29], red)
      ..resize(const CanvasChange(left: 2));
    final (chart, history) = chartFromEditor(e);
    final json =
        jsonDecode(jsonEncode(history.toJson())) as Map<String, Object?>;
    ChartHistory? read(Object? resize) => ChartHistory.fromJson({
      ...json,
      'done': [
        (json['done']! as List).first,
        {
          ...(json['done']! as List).last as Map<String, Object?>,
          'resize': resize,
        },
      ],
    }, chart);
    expect(read([2, 0, 0, 0])!.done, hasLength(2));
    for (final bad in [
      null,
      [2, 0, 0],
      [2, 0, 0, 'a'],
      [8, 0, 0, 0],
      [3, 0, 0, 0],
      [1 << 60, 0, 0, 0],
      [-(1 << 63), 0, 0, 0],
    ]) {
      expect(() => read(bad), throwsFormatException, reason: '$bad');
    }
  });

  test('squares that were added have no part of the photo', () {
    final photo = SquareGrid.whole(40, 30, 10);
    final grid = photo.movedTo(-1, 2, 5, 6);
    expect(grid.pixelsOf(0).width, 0);
    // The second square of the first row is now the first of the third.
    expect(grid.pixelsOf(10), photo.pixelsOf(1));
    expect(grid.pixelsOf(12), photo.pixelsOf(3));
    expect(grid.pixelsOf(13).width, 0);
    expect(grid.pixelsOf(20), photo.pixelsOf(9));
    expect(grid.pixelsOf(25).width, 0);
  });
}
