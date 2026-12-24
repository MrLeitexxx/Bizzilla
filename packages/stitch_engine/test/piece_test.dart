import 'dart:math';

import 'package:stitch_engine/src/letter_data.dart';
import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

const _a = StitchColor(Rgb(255, 0, 0));
const _b = StitchColor(Rgb(0, 0, 255));

/// Draws it with letters, to see what is wrong when a test fails.
List<String> _rows(Piece piece) => [
  for (var y = 0; y < piece.height; y++)
    [
      for (var x = 0; x < piece.width; x++)
        switch (piece.stitches[y * piece.width + x]) {
          null => '.',
          _a => 'a',
          _ => 'b',
        },
    ].join(),
];

void main() {
  final piece = Piece(3, 2, [_a, _a, null, _b, null, null]);

  test('mirrors and turns', () {
    expect(_rows(piece), ['aa.', 'b..']);
    expect(_rows(piece.mirrored()), ['.aa', '..b']);
    expect(_rows(piece.flipped()), ['b..', 'aa.']);
    expect(_rows(piece.turned()), ['ba', '.a', '..']);
    expect(_rows(piece.turned().turned().turned().turned()), _rows(piece));
  });

  test('copies and places, without what is outside or bare', () {
    final editor = PatternEditor(StitchPattern.empty(5, 4))
      ..paintEach(piece.placedOn(StitchPattern.empty(5, 4), 1, 1));
    expect(_rows(Piece.of(editor.pattern, const Rectangle(0, 0, 5, 4))), [
      '.....',
      '.aa..',
      '.b...',
      '.....',
    ]);
    expect(
      _rows(Piece.of(editor.pattern, const Rectangle(1, 1, 3, 2))),
      _rows(piece),
    );
    expect(piece.placedOn(editor.pattern, -1, 3), {15: _a});
    expect(piece.placedOn(editor.pattern, 4, -1), {4: _b});
    expect(piece.placedOn(editor.pattern, 9, 9), isEmpty);
  });

  group('text', () {
    test('has the letters of the languages of the app, and Maltese', () {
      expect(
        missingLetters(
          'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 '
          'ĊĠĦŻċġħżàèìòùÀÈÌÒÙéÉ\nGħawdex, l-Għid it-Tajjeb! “2026” ♥️',
        ),
        isEmpty,
      );
      expect(missingLetters('a☃b漢'), {'☃', '漢'});
    });

    test('is written as designed', () {
      expect(_rows(writeText('Hi', _a)!), [
        'a...a..a.',
        'a...a....',
        'a...a.aa.',
        'aaaaa..a.',
        'a...a..a.',
        'a...a..a.',
        'a...a.aaa',
      ]);
      // The dot has a free row below it.
      expect(_rows(writeText('ż', _a)!), [
        '..a..',
        '.....',
        'aaaaa',
        '...a.',
        '..a..',
        '.a...',
        'aaaaa',
      ]);
      expect(_rows(writeText('.', _a, scale: 2)!), ['aa', 'aa']);
    });

    test('puts lines in the middle, below each other', () {
      final text = writeText('HHH\nI', _a)!;
      expect((text.width, text.height), (17, 19));
      expect(_rows(text)[12], '.......aaa.......');
    });

    test('nothing to write', () {
      expect(writeText(' \n ', _a), isNull);
      expect(writeText('☃', _a), isNull);
    });

    test('every letter has a shape of its own', () {
      final shapes = <String, String>{};
      for (final letter in [
        ...letterData.keys,
        for (final (marked, _) in markedLetters.values) ...marked.split(''),
      ]) {
        final piece = writeText(letter, _a)!;
        expect(piece.height, lessThanOrEqualTo(12), reason: letter);
        final rows = _rows(piece);
        expect(rows.map((r) => r.length).toSet(), hasLength(1));
        // A dash is higher than an underscore, which the shape doesn't show.
        if ('–_'.contains(letter)) continue;
        final other = shapes['$rows'];
        expect(other, isNull, reason: '$letter looks like $other');
        shapes['$rows'] = letter;
      }
      for (final (marked, plain) in markedLetters.values) {
        expect(marked.length, plain.length, reason: marked);
      }
    });
  });
}
