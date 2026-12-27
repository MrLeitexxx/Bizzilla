import 'dart:math';

import 'package:bizzilla_format/bizzilla_format.dart'
    show OrnamentKind, StitchLine, StitchPoint;

import 'letter_data.dart';
import 'pattern.dart';
import 'pattern_editor.dart';
import 'piece.dart';

/// Lines through points. Only one point is a French knot.
typedef _Strokes = List<List<Point<int>>>;

_Strokes _read(String groups) => [
  for (final group in groups.split(' '))
    [
      for (var i = 0; i < group.length; i += 2)
        Point(int.parse(group[i]), int.parse(group[i + 1])),
    ],
];

int _farthest(_Strokes strokes, int Function(Point<int> point) of) =>
    strokes.expand((stroke) => stroke).map(of).reduce(max);

int _width(_Strokes strokes) => _farthest(strokes, (point) => point.x);

final Map<String, _Strokes> _letters = () {
  final letters = {
    for (final MapEntry(:key, :value) in backstitchLetters.entries)
      key: _read(value),
  };
  for (final MapEntry(key: mark, value: (marked, plain))
      in markedLetters.entries) {
    final sign = _read(backstitchMarks[mark]!);
    for (var i = 0; i < marked.length; i++) {
      // The mark of a j comes in place of its dot.
      final letter = [
        for (final stroke in letters[plain[i]]!)
          if (plain[i] != 'j' || stroke.length > 1) stroke,
      ];
      final down = marksAbove.containsKey(mark)
          // It ends one square above the letter.
          ? -_farthest(letter, (point) => -point.y) - 2
          : _farthest(letter, (point) => point.y);
      final more = _width(sign) - _width(letter);
      _Strokes moved(_Strokes strokes, int right, int down) => [
        for (final stroke in strokes)
          [for (final point in stroke) point + Point(right, down)],
      ];
      letters[marked[i]] = [
        ...moved(letter, max(0, more ~/ 2), 0),
        ...moved(sign, max(0, -more ~/ 2), down),
      ];
    }
  }
  sameLetters.forEach((other, known) => letters[other] = letters[known]!);
  return letters;
}();

/// Writes [text] in backstitch, with every line in the middle and French knots
/// for the dots. One unit of a letter becomes [scale] squares. It has the same
/// letters as `writeText`. Returns null if there is nothing to write.
Piece? writeInBackstitch(String text, StitchColor color, {int scale = 1}) {
  RangeError.checkValueInInterval(scale, 1, 20, 'scale');
  const lineHeight = 10, space = 2, gap = 1;
  final lines = <(_Strokes, int width)>[];
  for (final line in text.split('\n')) {
    final strokes = <List<Point<int>>>[];
    var x = 0, width = 0;
    for (final rune in line.runes) {
      final letter = _letters[String.fromCharCode(rune)];
      if (letter == null) {
        if (rune == 0x20 || rune == 0xa0) x += space;
        continue;
      }
      strokes.addAll([
        for (final stroke in letter)
          [for (final point in stroke) point + Point(x, 0)],
      ]);
      width = x + _width(letter);
      x = width + gap;
    }
    lines.add((strokes, width));
  }
  final widest = lines.map((line) => line.$2).reduce(max);
  final all = [
    for (final (i, (strokes, width)) in lines.indexed)
      for (final stroke in strokes)
        [
          for (final point in stroke)
            point + Point((widest - width) ~/ 2, i * lineHeight),
        ],
  ];
  if (all.isEmpty) return null;

  final corner = Point(
    -_farthest(all, (point) => -point.x),
    -_farthest(all, (point) => -point.y),
  );
  Point<int> place(Point<int> point) => (point - corner) * scale;
  final size = place(Point(_width(all), _farthest(all, (point) => point.y)));
  final editor = PatternEditor(
    // Something as narrow as an l is on the edge of a square.
    StitchPattern.empty(max(1, size.x), max(1, size.y)),
  );
  editor.drawLines({
    for (final stroke in all)
      for (var i = 1; i < stroke.length; i++)
        ..._fromHoleToHole(place(stroke[i - 1]), place(stroke[i])),
  }, color);
  final dots = [
    for (final stroke in all)
      if (stroke case [final point]) place(point),
  ];
  if (dots.isNotEmpty) {
    editor.putOrnaments(
      [for (final Point(:x, :y) in dots) StitchPoint(x, y)],
      OrnamentKind.knot,
      color,
    );
  }
  return Piece.whole(editor.pattern);
}

/// As the needle goes: in every hole of the fabric on the way.
Iterable<StitchLine> _fromHoleToHole(Point<int> from, Point<int> to) sync* {
  final Point(:x, :y) = to - from;
  final steps = x.gcd(y);
  for (var i = 0; i < steps; i++) {
    final a = from + Point(x ~/ steps * i, y ~/ steps * i);
    yield StitchLine(a.x, a.y, a.x + x ~/ steps, a.y + y ~/ steps);
  }
}
