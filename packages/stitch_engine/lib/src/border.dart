import 'dart:math';

import 'pattern.dart';
import 'pattern_editor.dart';
import 'piece.dart';

/// [count] times [motif] side by side.
Piece repeatAcross(Piece motif, int count) {
  final row = PatternEditor(
    StitchPattern.empty(motif.width * count, motif.height),
  );
  for (var i = 0; i < count; i++) {
    row.place(motif, i * motif.width, 0);
  }
  return Piece.whole(row.pattern);
}

/// Repeats [motif] along the inside of a rectangle of [width] by [height].
/// Returns null if there is no room.
///
/// There are at least [gap] squares between two motifs, and more where that
/// spreads them evenly. Without a gap they stay together, for motifs that join,
/// and the room that is left goes to the corners.
///
/// With [turns], the top of the motif is on the outside all the way round.
/// Otherwise it's always at the top. [corners] puts one in each corner too.
Piece? repeatAround(
  Piece motif,
  int width,
  int height, {
  int gap = 0,
  bool turns = true,
  bool corners = false,
}) {
  final sides = [motif];
  for (var i = 1; i < 4; i++) {
    sides.add(turns ? sides.last.turned() : motif);
  }
  // The size of a corner. Turned motifs need as much room both ways.
  final longest = max(motif.width, motif.height);
  final (cornerWidth, cornerHeight) = !turns
      ? (motif.width, motif.height)
      : corners
      ? (longest, longest)
      : (motif.height, motif.height);
  if (width < 2 * cornerWidth || height < 2 * cornerHeight) return null;

  // Where the motifs start along a side of [length] between the corners.
  List<int> starts(int length, int size) {
    final count = max(0, (length - gap) ~/ (size + gap));
    final free = length - count * size;
    return [
      for (var i = 0; i < count; i++)
        i * size +
            (gap == 0 ? free ~/ 2 : ((i + 1) * free / (count + 1)).round()),
    ];
  }

  final along = starts(width - 2 * cornerWidth, motif.width);
  final down = starts(
    height - 2 * cornerHeight,
    turns ? motif.width : motif.height,
  );
  if (along.isEmpty && down.isEmpty && !corners) return null;

  final border = PatternEditor(StitchPattern.empty(width, height));
  void put(Piece piece, int x, int y) => border.place(piece, x, y);
  final [top, right, bottom, left] = sides;
  for (final x in along) {
    put(top, cornerWidth + x, 0);
    // Turned round, so that it looks the same from the other side.
    put(
      bottom,
      turns ? width - cornerWidth - x - bottom.width : cornerWidth + x,
      height - bottom.height,
    );
  }
  for (final y in down) {
    put(right, width - right.width, cornerHeight + y);
    put(
      left,
      0,
      turns ? height - cornerHeight - y - left.height : cornerHeight + y,
    );
  }
  if (corners) {
    for (final (i, piece) in sides.indexed) {
      put(
        piece,
        i == 0 || i == 3 ? 0 : width - piece.width,
        i < 2 ? 0 : height - piece.height,
      );
    }
  }
  return Piece.whole(border.pattern);
}
