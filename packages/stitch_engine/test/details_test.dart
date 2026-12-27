import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = StitchColor(Rgb(255, 0, 0));
const blue = StitchColor(Rgb(0, 0, 255));
const green = StitchColor(Rgb(0, 200, 0));

const tl = 1 << topLeft, tr = 1 << topRight;
const bl = 1 << bottomLeft, br = 1 << bottomRight;

/// The stitches of one square, such as `red tl tr bl`.
String square(StitchPattern pattern, int cell) => [
  if (pattern.colorOf(cell) case final color?) _name(color),
  for (final stitch
      in pattern.partStitches[cell]?.stitches ?? const <PartStitch>[])
    '${_name(pattern.palette[stitch.color - 1])} ${[
      for (final (i, name) in ['tl', 'tr', 'bl', 'br'].indexed)
        if (stitch.corners >> i & 1 == 1) name,
    ].join(' ')}',
].join(', ');

String _name(StitchColor color) => switch (color) {
  red => 'red',
  blue => 'blue',
  green => 'green',
  _ => '$color',
};

/// Everything in the pattern, to compare.
String look(StitchPattern pattern) => [
  for (var i = 0; i < pattern.cells.length; i++)
    if (square(pattern, i) case final text when text.isNotEmpty) '$i: $text',
  for (final line
      in pattern.backstitches.keys.toList()..sort(StitchLine.compare))
    '$line ${_name(pattern.palette[pattern.backstitches[line]! - 1])}',
  for (final point
      in pattern.ornaments.keys.toList()..sort(StitchPoint.compare))
    if (pattern.ornaments[point] case final ornament?)
      '$point ${ornament.kind.name} '
          '${_name(pattern.palette[ornament.color - 1])}',
].join('\n');

void main() {
  late PatternEditor e;
  setUp(() => e = PatternEditor(StitchPattern.empty(4, 3)));
  String at(int cell) => square(e.pattern, cell);

  group('part stitches', () {
    test('share a square, and replace what they cover', () {
      e.paintParts({5: tr | bl}, red);
      expect(at(5), 'red tr bl');
      e.paintParts({5: tl}, blue);
      expect(at(5), 'blue tl, red tr bl');
      e.paintParts({5: tr}, blue);
      expect(at(5), 'blue tl, blue tr, red bl');
      e.paintParts({5: tl | tr | bl}, null);
      expect(at(5), isEmpty);
      expect(e.pattern.hasStitches, isFalse);
      expect(e.paintParts({5: tl}, null), isFalse);
    });

    test('turn a full stitch into three quarters, and back', () {
      e.paint([5], red);
      expect(e.paintParts({5: br}, blue), isTrue);
      expect(at(5), 'red tl tr bl, blue br');
      expect(e.paintParts({5: br}, red), isTrue);
      expect(at(5), 'red');
      expect(e.pattern.partStitches, isEmpty);
      e.paintParts({5: 15}, null);
      expect(at(5), isEmpty);
      while (e.undo()) {}
      expect(e.pattern.hasStitches, isFalse);
    });

    test('go when the whole square is stitched, cleared or filled', () {
      e
        ..paintParts({0: tl, 1: tl, 5: tl | br}, red)
        ..paint([0], blue);
      expect(at(0), 'blue');
      e.paint([1], null);
      expect(at(1), isEmpty);
      // They hold back the colour around them.
      e.fill(1, green);
      expect(at(5), 'red tl br');
      expect(e.pattern.stitchCounts(), {red: 1, blue: 1, green: 10});
      e.fill(5, green);
      expect(at(5), 'green');
    });
  });

  test('lines are drawn, recoloured and removed', () {
    final (a, b) = (StitchLine(0, 0, 1, 0), StitchLine(4, 3, 3, 2));
    expect(e.drawLines([a, b, StitchLine(4, 3, 5, 3)], red), isTrue);
    expect(e.pattern.backstitches, hasLength(2));
    expect(e.drawLines([a], red), isFalse);
    e.replaceColors({red: blue});
    expect(look(e.pattern), '$a blue\n$b blue');
    expect(e.pattern.stitchCounts(), isEmpty);
    expect(e.pattern.uses()[blue]!.lines, 2);
    e.drawLines([a, b], null);
    expect(e.pattern.hasStitches, isFalse);
    expect(e.undo(), isTrue);
    expect(look(e.pattern), '$a blue\n$b blue');
  });

  test('colours in lines are never rare', () {
    e
      ..paint([0, 1, 2, 3, 4, 5], red)
      ..paint([7], blue)
      ..paintParts({8: tl}, green)
      ..drawLines([StitchLine(0, 0, 0, 1)], blue);
    expect(findRareColors(e.pattern, 2).map((r) => r.color), [green]);
  });

  test('knots and beads are put on, replaced, recoloured and removed', () {
    final (a, b) = (StitchPoint(0, 0.5), StitchPoint(4, 3));
    expect(e.putOrnament(a, OrnamentKind.knot, red), isTrue);
    expect(e.putOrnament(a, OrnamentKind.knot, red), isFalse);
    expect(e.putOrnament(StitchPoint(4.5, 0), OrnamentKind.knot, red), isFalse);
    e.putOrnament(b, OrnamentKind.bead, blue);
    expect(look(e.pattern), '$a knot red\n$b bead blue');
    expect(e.pattern.hasDetails, isTrue);
    expect(e.pattern.stitchCounts(), isEmpty);
    expect(
      (e.pattern.uses()[red]!.knots, e.pattern.uses()[blue]!.beads),
      (1, 1),
    );
    // Stitches go under them.
    e
      ..paint([0, 11], green)
      ..paint([0, 11], null)
      ..putOrnament(a, OrnamentKind.bead, red)
      ..replaceColors({red: green});
    expect(look(e.pattern), '$a bead green\n$b bead blue');
    e.replaceColors({blue: null});
    expect(look(e.pattern), '$a bead green');
    expect(e.removeOrnaments([a, b]), isTrue);
    expect(e.removeOrnaments([a, b]), isFalse);
    expect(e.pattern.hasStitches, isFalse);
    while (e.undo()) {}
    expect(e.pattern.hasStitches, isFalse);
    while (e.redo()) {}
    expect(e.pattern.hasStitches, isFalse);
    e.undo();
    expect(look(e.pattern), '$a bead green');
  });

  test('colours in knots and beads are never rare', () {
    e
      ..paint([0, 1, 2, 3, 4, 5], red)
      ..paint([7], blue)
      ..paint([8], green)
      ..putOrnament(StitchPoint(1, 1), OrnamentKind.knot, blue);
    expect(findRareColors(e.pattern, 2).map((r) => r.color), [green]);
  });

  test('a piece takes its knots and beads along', () {
    e
      ..paint([5], red)
      ..putOrnament(StitchPoint(1.5, 1), OrnamentKind.knot, blue)
      ..putOrnament(StitchPoint(3, 2), OrnamentKind.bead, green)
      ..putOrnament(StitchPoint(3.5, 2), OrnamentKind.bead, green);
    const area = Rectangle(1, 1, 2, 1);
    final piece = Piece.of(e.pattern, area);
    String only(Piece piece) =>
        look(piece.pattern).split('\n').skip(1).join('\n');
    expect(only(piece), '(0.5, 0) knot blue\n(2, 1) bead green');
    expect(only(piece.mirrored()), '(1.5, 0) knot blue\n(0, 1) bead green');
    expect(only(piece.flipped()), '(2, 0) bead green\n(0.5, 1) knot blue');
    expect(only(piece.turned()), '(1, 0.5) knot blue\n(0, 2) bead green');
    final before = look(e.pattern);
    e.place(piece, 3, 0, from: area);
    // The bead falls outside now.
    expect(look(e.pattern), '''
3: red
(3.5, 0) knot blue
(3.5, 2) bead green''');
    e.undo();
    expect(look(e.pattern), before);
    e.clear(area);
    expect(look(e.pattern), '(3.5, 2) bead green');
  });

  group('a piece', () {
    late Piece piece;
    setUp(() {
      e
        ..paint([5], red)
        ..paintParts({6: tl | tr | bl}, blue)
        ..drawLines([StitchLine(1, 1, 2, 2), StitchLine(3, 1, 4, 1)], green);
      piece = Piece.of(e.pattern, const Rectangle(1, 1, 2, 1));
    });

    test('takes its parts and lines along', () {
      expect(look(piece.pattern), '''
0: red
1: blue tl tr bl
(0, 0) - (1, 1) green''');
      expect(look(piece.mirrored().pattern), '''
0: blue tl tr br
1: red
(2, 0) - (1, 1) green''');
      expect(look(piece.flipped().pattern), '''
0: red
1: blue tl bl br
(1, 0) - (0, 1) green''');
      expect(look(piece.turned().pattern), '''
0: red
1: blue tl tr br
(1, 0) - (0, 1) green''');
      final around = piece.turned().turned().turned().turned();
      expect(look(around.pattern), look(piece.pattern));
      expect(
        look(piece.turned().turned().pattern),
        look(piece.mirrored().flipped().pattern),
      );
    });

    test('moves in one step', () {
      final before = look(e.pattern);
      e
        ..paint([9], green)
        ..place(piece, 0, 2, from: const Rectangle(1, 1, 2, 1));
      expect(look(e.pattern), '''
8: red
9: blue tl tr bl, green br
(3, 1) - (4, 1) green
(0, 2) - (1, 3) green''');
      e
        ..undo()
        ..undo();
      expect(look(e.pattern), before);
    });

    test('loses what falls outside', () {
      final other = PatternEditor(StitchPattern.empty(2, 1))
        ..place(piece, 1, 0);
      expect(look(other.pattern), '1: red\n(1, 0) - (2, 1) green');
      expect(other.pattern.uses().keys, [red, green]);
    });

    test('clears its area with the lines inside', () {
      e.clear(const Rectangle(1, 1, 2, 1));
      expect(look(e.pattern), '(3, 1) - (4, 1) green');
    });
  });

  test('random work survives saving, with every undo and redo step', () {
    final random = Random(5);
    const colors = [red, blue, green, StitchColor(Rgb(1, 2, 3)), null];
    StitchColor? any() => colors[random.nextInt(colors.length)];
    int cell() => random.nextInt(48);
    StitchLine line() => StitchLine(
      random.nextInt(9),
      random.nextInt(7),
      random.nextInt(17) / 2,
      random.nextInt(7),
    );
    for (var round = 0; round < 40; round++) {
      final e = PatternEditor(StitchPattern.empty(8, 6));
      for (var i = 0; i < 40; i++) {
        switch (random.nextInt(10)) {
          case 0:
            e.paint([for (var k = 0; k < 6; k++) cell()], any());
          case 1:
            e.fill(cell(), any());
          case 2:
            e.replaceColors({any() ?? red: any()});
          case 3 || 4:
            e.paintParts({
              for (var k = 0; k < 6; k++) cell(): 1 + random.nextInt(15),
            }, any());
          case 5:
            e.drawLines([for (var k = 0; k < 4; k++) line()], any());
          case 6:
            final from = Rectangle(random.nextInt(5), random.nextInt(3), 3, 2);
            e.place(
              Piece.of(e.pattern, from).turned(),
              random.nextInt(12) - 3,
              random.nextInt(10) - 3,
              from: from,
            );
          case 7:
            random.nextBool() ? e.undo() : e.redo();
          case final what:
            final point = StitchPoint(
              random.nextInt(17) / 2,
              random.nextInt(13) / 2,
            );
            if (any() case final color?) {
              e.putOrnament(point, OrnamentKind.values[what - 8], color);
            } else {
              e.removeOrnaments([point, ...e.pattern.ornaments.keys.take(2)]);
            }
        }
      }
      final (chart, history) = chartFromEditor(e);
      final file = BizzillaFile.decode(
        BizzillaFile(
          id: 'p',
          photo: Uint8List(1),
          charts: [chart],
          histories: {chart.id: history},
        ).encode(),
      );
      final saved = file.charts.single;
      final again = editorFromChart(saved, file.histories[chart.id]);
      expect(look(again.pattern), look(e.pattern));
      expect(look(editorFromChart(saved).pattern), look(e.pattern));
      expect(sameStitches(saved, chart), isTrue);
      while (e.canUndo) {
        e.undo();
        again.undo();
        expect(look(again.pattern), look(e.pattern));
      }
      expect(again.canUndo, isFalse);
      while (e.canRedo) {
        e.redo();
        again.redo();
        expect(look(again.pattern), look(e.pattern));
      }
    }
  });

  test('a finished pattern gives every colour a symbol, and notices '
      'changes', () {
    e
      ..paint([0], red)
      ..paintParts({1: tl}, blue)
      ..drawLines([StitchLine(0, 0, 0, 1)], green)
      ..putOrnament(StitchPoint(1, 1), OrnamentKind.bead, green);
    final (draft, _) = chartFromEditor(e);
    final pattern = makePattern(draft);
    expect(pattern.palette, hasLength(3));
    expect(symbolsOf(pattern).toSet(), hasLength(3));
    expect(sameStitches(draft, pattern), isTrue);
    for (final change in <void Function()>[
      () => e.paintParts({1: tr}, blue),
      () => e.paintParts({1: tl}, green),
      () => e.drawLines([StitchLine(0, 0, 0, 1)], red),
      () => e.drawLines([StitchLine(0, 0, 0, 1)], null),
      () => e.putOrnament(StitchPoint(1, 1), OrnamentKind.knot, green),
      () => e.putOrnament(StitchPoint(1, 1), OrnamentKind.bead, red),
      () => e.putOrnament(StitchPoint(1, 2), OrnamentKind.bead, green),
      () => e.removeOrnaments([StitchPoint(1, 1)]),
    ]) {
      change();
      final (changed, _) = chartFromEditor(e);
      expect(sameStitches(changed, pattern), isFalse);
      expect(sameStitches(pattern, changed), isFalse);
      e.undo();
    }
  });
}
