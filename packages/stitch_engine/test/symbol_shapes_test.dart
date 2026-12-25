import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

/// How many points each symbol is compared at, in each direction.
const _size = 24;

/// Symbols are as alike as this if someone could mistake one for the other.
const _tooAlike = 0.9;

typedef _Point = (double, double);

/// The outline of [path] as polygons. The symbols only use these commands.
List<List<_Point>> _outline(String path) {
  final contours = <List<_Point>>[];
  final tokens = RegExp(r'[A-Z]|-?[\d.]+')
      .allMatches(path)
      .map((match) => match[0]!)
      .toList();
  var (x, y) = (0.0, 0.0);
  var command = '';
  for (var i = 0; i < tokens.length;) {
    if (double.tryParse(tokens[i]) == null) command = tokens[i++];
    double next() => double.parse(tokens[i++]);
    switch (command) {
      case 'Z':
        continue;
      case 'M':
        (x, y) = (next(), next());
        contours.add([(x, y)]);
        command = 'L';
        continue;
      case 'L':
        (x, y) = (next(), next());
      case 'H':
        x = next();
      case 'V':
        y = next();
      case 'Q':
        final (cx, cy, toX, toY) = (next(), next(), next(), next());
        for (final t in const [0.25, 0.5, 0.75]) {
          final (a, b, c) = ((1 - t) * (1 - t), 2 * t * (1 - t), t * t);
          contours.last.add((
            a * x + b * cx + c * toX,
            a * y + b * cy + c * toY,
          ));
        }
        (x, y) = (toX, toY);
      default:
        throw FormatException('Unknown command', command);
    }
    contours.last.add((x, y));
  }
  return contours;
}

/// The symbol as a small, slightly blurred picture, turned by [angle]. The
/// middle and the size don't depend on the angle.
Float64List _picture(
  List<List<_Point>> outline, {
  double angle = 0,
  bool mirrored = false,
}) {
  final (c, s) = (cos(angle), sin(angle));
  final contours = [
    for (final contour in outline)
      [
        for (final (x, y) in contour)
          if (mirrored)
            (-x * c - y * s, -x * s + y * c)
          else
            (x * c - y * s, x * s + y * c),
      ],
  ];
  final all = contours.expand((contour) => contour);
  final (xs, ys) = (all.map((p) => p.$1), all.map((p) => p.$2));
  final middleX = (xs.reduce(min) + xs.reduce(max)) / 2;
  final middleY = (ys.reduce(min) + ys.reduce(max)) / 2;
  final reach = sqrt(
    all.map((p) => pow(p.$1 - middleX, 2) + pow(p.$2 - middleY, 2)).reduce(max),
  );
  final filled = Float64List(_size * _size);
  for (var row = 0; row < _size; row++) {
    final y = middleY + ((row + 0.5) / _size * 2 - 1) * reach;
    // Where outlines cross this row, and whether they go up or down.
    final crossings = <(double, int)>[];
    for (final contour in contours) {
      var (x1, y1) = contour.last;
      for (final (x2, y2) in contour) {
        if ((y1 <= y) != (y2 <= y)) {
          crossings.add((
            x1 + (y - y1) / (y2 - y1) * (x2 - x1),
            y2 > y1 ? 1 : -1,
          ));
        }
        (x1, y1) = (x2, y2);
      }
    }
    crossings.sort((a, b) => a.$1.compareTo(b.$1));
    var winding = 0;
    var next = 0;
    for (var column = 0; column < _size; column++) {
      final x = middleX + ((column + 0.5) / _size * 2 - 1) * reach;
      while (next < crossings.length && crossings[next].$1 <= x) {
        winding += crossings[next++].$2;
      }
      if (winding != 0) filled[row * _size + column] = 1;
    }
  }
  final blurred = Float64List(filled.length);
  for (var row = 0; row < _size; row++) {
    for (var column = 0; column < _size; column++) {
      for (var y = max(0, row - 1); y <= min(_size - 1, row + 1); y++) {
        for (var x = max(0, column - 1); x <= min(_size - 1, column + 1); x++) {
          blurred[row * _size + column] += filled[y * _size + x];
        }
      }
    }
  }
  final mean = blurred.reduce((a, b) => a + b) / blurred.length;
  var length = 0.0;
  for (var i = 0; i < blurred.length; i++) {
    blurred[i] -= mean;
    length += blurred[i] * blurred[i];
  }
  length = sqrt(length);
  for (var i = 0; i < blurred.length; i++) {
    blurred[i] /= length;
  }
  return blurred;
}

/// The pairs of [symbols] that look alike in some turn, or mirrored.
List<String> _lookAlikes(List<StitchSymbol> symbols) {
  final outlines = [for (final symbol in symbols) _outline(symbol.path)];
  final pictures = [for (final outline in outlines) _picture(outline)];
  final found = <String>[];
  for (final (i, outline) in outlines.indexed) {
    final most = Float64List(i);
    for (final mirrored in const [false, true]) {
      for (var turn = 0; turn < 24; turn++) {
        final picture = _picture(
          outline,
          angle: turn * pi / 12,
          mirrored: mirrored,
        );
        for (var j = 0; j < i; j++) {
          final other = pictures[j];
          var alike = 0.0;
          for (var k = 0; k < picture.length; k++) {
            alike += picture[k] * other[k];
          }
          most[j] = max(most[j], alike);
        }
      }
    }
    for (final (j, alike) in most.indexed) {
      if (alike > _tooAlike) {
        found.add(
          '${symbols[j].character} ${symbols[i].character} '
          '${alike.toStringAsFixed(2)}',
        );
      }
    }
  }
  return found;
}

StitchSymbol _symbol(String character) => StitchSymbol.of(
  ChartColor(
    color: 0,
    symbol: ChartSymbol(
      id: character.codeUnitAt(0).toRadixString(16).padLeft(4, '0'),
      path: '',
    ),
  ),
)!;

void main() {
  test('no symbol is another one turned or mirrored', () {
    final plain = StitchSymbol.all.where((symbol) => symbol.isPlain).toList();
    expect(plain.length, greaterThan(100));
    expect(_lookAlikes(plain), isEmpty);
  });

  test('that would find the look-alikes of version 1.1', () {
    for (final pair in const [
      '▲▼', '△▷', '◀▲', '◐◑', '◩◪', '▤▥', '▧▤', '■◆', '□◇', '+×', //
      '69', 'bq', 'dp', '∩∪', '⊂∩', '∃E', '∀A', '⇒⇑', '↑←',
    ]) {
      final [a, b] = pair.split('');
      expect(_lookAlikes([_symbol(a), _symbol(b)]), isNotEmpty, reason: pair);
    }
  });

  test('patterns from version 1.1 keep their symbols', () {
    for (final id in ['25c0', '2660', '0036', '0039-disc', '25cb-ring']) {
      final color = ChartColor(
        color: 0,
        symbol: ChartSymbol(id: id, path: ''),
      );
      expect(StitchSymbol.of(color)?.id, id);
    }
  });
}
