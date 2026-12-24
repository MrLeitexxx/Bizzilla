import 'dart:math';

import 'letter_data.dart';
import 'pattern.dart';
import 'piece.dart';

/// Which stitches a letter has, as column and row from its top left. Row 0 is
/// the top of a capital, and accents go above that.
class _Letter {
  _Letter(this.stitches)
    : width = stitches.fold(0, (width, s) => max(width, s.x + 1));

  factory _Letter.read(String rows, {int top = 0}) => _Letter([
    for (final (y, row) in rows.split('/').indexed)
      for (var x = 0; x < row.length; x++)
        if (row[x] == '#') Point(x, y + top),
  ])._trimmed();

  final List<Point<int>> stitches;
  final int width;

  int get top => stitches.map((s) => s.y).reduce(min);
  int get bottom => stitches.map((s) => s.y).reduce(max);

  _Letter _trimmed() => _shifted(-stitches.map((s) => s.x).reduce(min));
  _Letter _shifted(int by, [int down = 0]) =>
      _Letter([for (final s in stitches) Point(s.x + by, s.y + down)]);

  /// Puts [mark] above or below this, in the middle.
  _Letter _marked(_Letter mark, {required bool above}) {
    // One free row above. Below, it's attached.
    final down = above ? top - 2 - mark.bottom : bottom + 1 - mark.top;
    final (letter, sign) = mark.width > width
        ? (_shifted((mark.width - width) ~/ 2), mark)
        : (this, mark._shifted((width - mark.width) ~/ 2));
    return _Letter([...letter.stitches, ...sign._shifted(0, down).stitches]);
  }
}

final Map<String, _Letter> _letters = () {
  final letters = {
    for (final MapEntry(:key, :value) in letterData.entries)
      key: _Letter.read(value),
  };
  for (final MapEntry(key: mark, value: (marked, plain))
      in markedLetters.entries) {
    final above = marksAbove[mark];
    final sign = _Letter.read(above ?? marksBelow[mark]!);
    for (var i = 0; i < marked.length; i++) {
      letters[marked[i]] = letters[plain[i]]!._marked(
        sign,
        above: above != null,
      );
    }
  }
  // Other ways to write the same thing.
  const same = {'’': "'", '‘': "'", '“': '"', '”': '"', '—': '–', '❤': '♥'};
  same.forEach((other, known) => letters[other] = letters[known]!);
  return letters;
}();

/// The characters of [text] that can't be stitched.
Set<String> missingLetters(String text) => {
  for (final rune in text.runes)
    if (!_isIgnored(rune) && !_letters.containsKey(String.fromCharCode(rune)))
      String.fromCharCode(rune),
};

bool _isIgnored(int rune) =>
    rune <= 0x20 ||
    rune == 0xa0 ||
    // Asks for a coloured heart instead of a plain one.
    rune == 0xfe0f;

/// Writes [text] in stitches, with every line in the middle. Each stitch of a
/// letter becomes a square of [scale] by [scale]. Returns null if there is
/// nothing to write.
Piece? writeText(String text, StitchColor color, {int scale = 1}) {
  RangeError.checkValueInInterval(scale, 1, 20, 'scale');
  const lineHeight = 12, space = 3, gap = 1;
  final lines = <List<Point<int>>>[];
  for (final line in text.split('\n')) {
    final stitches = <Point<int>>[];
    var x = 0;
    for (final rune in line.runes) {
      final letter = _letters[String.fromCharCode(rune)];
      if (letter == null) {
        if (rune == 0x20 || rune == 0xa0) x += space;
        continue;
      }
      stitches.addAll([for (final s in letter.stitches) Point(s.x + x, s.y)]);
      x += letter.width + gap;
    }
    lines.add(stitches);
  }
  if (lines.every((line) => line.isEmpty)) return null;

  int right(List<Point<int>> line) =>
      line.fold(0, (width, s) => max(width, s.x + 1));
  final width = lines.map(right).reduce(max);
  final all = [
    for (final (i, line) in lines.indexed)
      for (final s in line)
        Point(s.x + (width - right(line)) ~/ 2, s.y + i * lineHeight),
  ];
  final left = all.map((s) => s.x).reduce(min);
  final top = all.map((s) => s.y).reduce(min);
  final columns = (all.map((s) => s.x).reduce(max) - left + 1) * scale;
  final rows = (all.map((s) => s.y).reduce(max) - top + 1) * scale;
  final stitches = List<StitchColor?>.filled(columns * rows, null);
  for (final s in all) {
    for (var j = 0; j < scale; j++) {
      for (var i = 0; i < scale; i++) {
        stitches[((s.y - top) * scale + j) * columns +
                (s.x - left) * scale +
                i] =
            color;
      }
    }
  }
  return Piece(columns, rows, stitches);
}
