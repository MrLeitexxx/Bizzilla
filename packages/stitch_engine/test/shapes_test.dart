import 'dart:math';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

/// Draws the shape as text, to see what it looks like.
List<String> _draw(StitchRows rows, int width, int height) => [
  for (var y = 0; y < height; y++)
    [
      for (var x = 0; x < width; x++)
        (rows[y] ?? []).any((part) => x >= part.$1 && x < part.$2) ? '#' : '.',
    ].join(),
];

void main() {
  test('lines have no gaps and are the same from both ends', () {
    expect(_draw(lineBetween(const Point(0, 0), const Point(5, 2)), 6, 3), [
      '##....',
      '..##..',
      '....##',
    ]);
    for (var x = -9; x <= 9; x++) {
      for (var y = -9; y <= 9; y++) {
        final line = lineBetween(const Point(0, 0), Point(x, y));
        final other = lineBetween(Point(x, y), const Point(0, 0));
        expect(line.keys, unorderedEquals(other.keys));
        for (final row in line.keys) {
          expect(line[row], other[row]);
        }
        final count = line.values.fold(
          0,
          (sum, parts) => sum + parts.single.$2 - parts.single.$1,
        );
        expect(count, max(x.abs(), y.abs()) + 1);
      }
    }
  });

  test('rectangles', () {
    const a = Point(3, 3), b = Point(0, 0);
    expect(_draw(rectangleBetween(a, b, filled: false), 4, 4), [
      '####',
      '#..#',
      '#..#',
      '####',
    ]);
    expect(_draw(rectangleBetween(a, b, filled: true), 4, 4), [
      for (var i = 0; i < 4; i++) '####',
    ]);
    expect(_draw(rectangleBetween(b, b, filled: false), 1, 1), ['#']);
  });

  test('circles and ovals', () {
    List<String> oval(int width, int height, {bool filled = false}) => _draw(
      ovalBetween(
        const Point(0, 0),
        Point(width - 1, height - 1),
        filled: filled,
      ),
      width,
      height,
    );
    expect(oval(1, 1), ['#']);
    expect(oval(3, 3), ['.#.', '#.#', '.#.']);
    expect(oval(7, 7), [
      '..###..',
      '.#...#.',
      '#.....#',
      '#.....#',
      '#.....#',
      '.#...#.',
      '..###..',
    ]);
    expect(oval(5, 5, filled: true), [
      '.###.',
      '#####',
      '#####',
      '#####',
      '.###.',
    ]);
    for (var width = 1; width <= 30; width++) {
      for (var height = 1; height <= 30; height++) {
        final filled = oval(width, height, filled: true);
        final outline = oval(width, height);
        for (final rows in [filled, outline]) {
          expect(rows, rows.reversed.toList(), reason: '$width × $height');
          for (final row in rows) {
            expect(row, row.split('').reversed.join());
          }
          // It fills the whole rectangle that the user drew.
          expect(rows.first, contains('#'));
          expect(rows.any((row) => row.startsWith('#')), isTrue);
        }
        // The outline is the filled one without its inside.
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final isInside =
                x > 0 &&
                y > 0 &&
                x < width - 1 &&
                y < height - 1 &&
                [
                  filled[y][x],
                  filled[y][x - 1],
                  filled[y][x + 1],
                  filled[y - 1][x],
                  filled[y + 1][x],
                ].every((c) => c == '#');
            expect(
              outline[y][x],
              filled[y][x] == '#' && !isInside ? '#' : '.',
              reason: '$width × $height at $x, $y',
            );
          }
        }
      }
    }
  });
}
