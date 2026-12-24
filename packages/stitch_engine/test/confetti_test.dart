import 'dart:math';
import 'dart:typed_data';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const _colors = {
  'a': Rgb(100, 100, 100),
  'b': Rgb(110, 110, 110),
  'c': Rgb(160, 160, 160),
  'w': Rgb(255, 255, 255),
};

StitchPattern _pattern(List<String> rows) => StitchPattern(
  rows.first.length,
  rows.length,
  [for (final color in _colors.values) StitchColor(color)],
  Uint16List.fromList([
    for (final row in rows)
      for (final letter in row.split(''))
        letter == '.' ? 0 : _colors.keys.toList().indexOf(letter) + 1,
  ]),
);

List<String> _clean(
  List<String> rows,
  int largest, {
  bool keepDetails = true,
  Set<int>? within,
}) {
  final editor = PatternEditor(_pattern(rows));
  editor.paintEach(
    removeConfetti(
      editor.pattern,
      largest,
      keepDetails: keepDetails,
      within: within,
    ),
  );
  final StitchPattern(:width, :height) = editor.pattern;
  String letter(int cell) => switch (editor.pattern.colorOf(cell)) {
    null => '.',
    final color => _colors.keys.firstWhere((k) => _colors[k] == color.color),
  };
  return [
    for (var y = 0; y < height; y++)
      [for (var x = 0; x < width; x++) letter(y * width + x)].join(),
  ];
}

void main() {
  test('single stitches get the most similar colour around them', () {
    expect(_clean(['aaacc', 'abacc', 'aaacc'], 1), ['aaacc', 'aaacc', 'aaacc']);
    // Nearer to a than to c, although there is more c around it.
    expect(_clean(['ccc', 'cbc', 'caa'], 1), ['ccc', 'cac', 'caa']);
  });

  test('a slanted line stays', () {
    const rows = ['baaa', 'abaa', 'aaba', 'aaab'];
    expect(_clean(rows, 3), rows);
    expect(_clean(rows, 4), ['aaaa', 'aaaa', 'aaaa', 'aaaa']);
  });

  test('details stay, unless the user wants them gone', () {
    const rows = ['aaa', 'awa', 'aaa'];
    expect(_clean(rows, 1), rows);
    expect(_clean(rows, 1, keepDetails: false), ['aaa', 'aaa', 'aaa']);
  });

  test('bare fabric is neither confetti nor a replacement', () {
    const rows = ['...', '.b.', '...'];
    expect(_clean(rows, 5, keepDetails: false), rows);
    const hole = ['aaa', 'a.a', 'aaa'];
    expect(_clean(hole, 5), hole);
  });

  test('changes only the given squares', () {
    expect(_clean(['aaaaaaa', 'abaaaba', 'aaaaaaa'], 1, within: {8}), [
      'aaaaaaa',
      'aaaaaba',
      'aaaaaaa',
    ]);
  });

  test('noise leaves no small groups behind', () {
    final random = Random(1);
    final rows = [
      for (var y = 0; y < 60; y++)
        [for (var x = 0; x < 80; x++) 'abc'[random.nextInt(3)]].join(),
    ];
    final clean = _clean(rows, 6, keepDetails: false);
    expect(clean, isNot(rows));
    expect(_clean(clean, 6, keepDetails: false), clean);
  });

  test('a large pattern takes little time', () {
    final random = Random(2);
    final cells = Uint16List.fromList([
      for (var i = 0; i < 500 * 500; i++) 1 + random.nextInt(3),
    ]);
    final watch = Stopwatch()..start();
    removeConfetti(
      StitchPattern(500, 500, _pattern(['a']).palette, cells),
      10,
      keepDetails: false,
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
  });
}
