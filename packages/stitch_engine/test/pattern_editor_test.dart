import 'dart:math';
import 'dart:typed_data';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const red = StitchColor(Rgb(255, 0, 0));
const green = StitchColor(Rgb(0, 255, 0));
const blue = StitchColor(Rgb(0, 0, 255));

PatternEditor editor() => PatternEditor(
  StitchPattern(
    4,
    3,
    const [red, green],
    Uint16List.fromList([
      1, 1, 2, 1, //
      1, 2, 1, 1,
      2, 1, 1, 0,
    ]),
  ),
);

void main() {
  test('leaves the pattern it was given alone', () {
    final original = editor().pattern;
    PatternEditor(original).paint([0], blue);
    expect(original.colorOf(0), red);
    expect(original.palette, hasLength(2));
  });

  test('paints, undoes and redoes', () {
    final e = editor();
    expect(e.paint([0, 5], blue), isTrue);
    expect(e.pattern.stitchCounts(), {red: 7, green: 2, blue: 2});
    expect(e.undo(), isTrue);
    expect(e.pattern.colorOf(5), green);
    expect(e.pattern.stitchCounts().containsKey(blue), isFalse);
    expect(e.redo(), isTrue);
    expect(e.pattern.colorOf(5), blue);
    expect(e.redo(), isFalse);
  });

  test('a new edit clears redo, but one without effect does not', () {
    final e = editor()..paint([0], blue);
    e.undo();
    expect(e.paint([0], red), isFalse);
    expect(e.canRedo, isTrue);
    e.paint([1], green);
    expect(e.canRedo, isFalse);
  });

  test('fills up to other colours, and not across corners', () {
    final e = editor()..fill(0, blue);
    final c = e.pattern.cells;
    expect(
      [for (final cell in c) cell == 3],
      [
        true, true, false, false, //
        true, false, false, false,
        false, false, false, false,
      ],
    );
    expect(e.fill(0, blue), isFalse);
  });

  test('fill does not wrap around the sides', () {
    final e = PatternEditor(
      StitchPattern(3, 2, const [
        red,
        green,
      ], Uint16List.fromList([2, 2, 1, 1, 2, 2])),
    )..fill(2, blue);
    expect(e.pattern.stitchCounts()[blue], 1);
  });

  test('replaces colours in one step', () {
    final e = editor();
    expect(e.replaceColors({red: green, green: red}), isTrue);
    expect(e.pattern.stitchCounts(), {red: 3, green: 8});
    e.undo();
    expect(e.pattern.stitchCounts(), {red: 8, green: 3});
    expect(e.canUndo, isFalse);
    expect(e.replaceColors({blue: red}), isFalse);
  });

  test('treats colours that look the same as one', () {
    final black = ThreadList.dmc.withCode('310')!.color;
    final e = editor()..paint([0], StitchColor(black, ThreadBrand.dmc));
    e.paint([1], StitchColor(black));
    expect(e.pattern.stitchCounts()[StitchColor(black, ThreadBrand.dmc)], 2);
    expect('${e.pattern.colorOf(1)}', 'DMC 310');
  });

  test('refuses squares outside the pattern', () {
    expect(() => editor().paint([12], red), throwsRangeError);
    expect(() => editor().fill(-1, red), throwsRangeError);
  });

  test('undoing everything restores the start, redoing the end', () {
    final random = Random(6);
    const colors = [red, green, blue, StitchColor(Rgb(9, 9, 9))];
    final e = editor();
    final start = [...e.pattern.cells];
    StitchColor any() => colors[random.nextInt(4)];
    for (var i = 0; i < 500; i++) {
      switch (random.nextInt(4)) {
        case 0:
          e.paint([random.nextInt(12), random.nextInt(12)], any());
        case 1:
          e.fill(random.nextInt(12), any());
        case 2:
          e.replaceColors({any(): any()});
        case 3:
          e.undo();
      }
    }
    final end = [...e.pattern.cells];
    var steps = 0;
    while (e.undo()) {
      steps++;
    }
    expect(steps, greaterThan(20));
    expect(e.pattern.cells, start);
    for (var i = 0; i < steps; i++) {
      e.redo();
    }
    expect(e.pattern.cells, end);
  });

  test('stitches can be taken out again', () {
    final e = PatternEditor(StitchPattern.empty(3, 2));
    expect(e.pattern.stitchCounts(), isEmpty);
    expect(e.paint([0, 1], null), isFalse);
    expect(e.fill(4, red), isTrue);
    expect(e.pattern.stitchCounts(), {red: 6});
    expect(e.paint([4], null), isTrue);
    expect(e.pattern.colorOf(4), isNull);
    expect(e.replaceColors({red: null}), isTrue);
    expect(e.pattern.stitchCounts(), isEmpty);
    e
      ..undo()
      ..undo();
    expect(e.pattern.stitchCounts(), {red: 6});
  });

  group('detail', () {
    // Two stitches of 2 x 2 pixels: all dark red, then all dark blue.
    final photo = RgbImage(
      4,
      2,
      Uint8List.fromList([
        for (var y = 0; y < 2; y++) ...[
          for (var x = 0; x < 2; x++) ...[120, 0, 0],
          for (var x = 0; x < 2; x++) ...[0, 0, 120],
        ],
      ]),
    );
    final squares = SquareGrid.whole(4, 2, 2);
    StitchPattern plain(StitchColor color) =>
        StitchPattern(2, 1, [color], Uint16List.fromList([1, 1]));

    test('recolours only the marked squares', () {
      final e = PatternEditor(plain(red));
      expect(e.addDetail(photo, squares, [1], 1), isTrue);
      expect(e.pattern.colorOf(0), red);
      expect(e.pattern.colorOf(1)!.color, const Rgb(0, 0, 120));
    });

    test('uses threads if asked', () {
      final e = PatternEditor(plain(red))
        ..addDetail(photo, squares, [0, 1], 2, threads: ThreadList.dmc);
      expect(e.pattern.colorOf(0)!.thread!.brand, ThreadBrand.dmc);
      expect(e.pattern.colorOf(1)!.thread, isNotNull);
    });

    test('keeps a colour that was better already', () {
      const exact = StitchColor(Rgb(120, 0, 0));
      final e = PatternEditor(plain(exact));
      e.addDetail(photo, squares, [0], 1, threads: ThreadList.dmc);
      expect(e.pattern.colorOf(0), exact);
      expect(e.canUndo, isFalse);
    });

    test('refuses a photo of another size', () {
      expect(
        () =>
            PatternEditor(plain(red))
                .addDetail(photo, SquareGrid.whole(4, 2, 1), [0], 1),
        throwsArgumentError,
      );
    });
  });
}
