import 'dart:math';
import 'dart:ui' show Offset;

import 'package:stitch_engine/stitch_engine.dart';

import 'edit_tools.dart';

/// What was copied last. All projects share it.
Piece? copiedPiece;

/// Selects an area, and moves stitches around above the pattern until the user
/// puts them down.
class AreaTool {
  AreaTool(this._tools);

  final EditTools _tools;

  /// The selected squares, or null.
  Rectangle<int>? get area => _area;
  Rectangle<int>? _area;

  /// Stitches that aren't part of the pattern yet, and where they are.
  Piece? get piece => _piece;
  Piece? _piece;
  Point<int> get corner => _corner;
  Point<int> _corner = const Point(0, 0);

  /// Where [piece] was taken from, if it's being moved. That area becomes bare.
  Rectangle<int>? get source => _source;
  Rectangle<int>? _source;

  StitchPattern get _pattern => _tools.pattern;

  /// The squares in [area].
  Set<int>? get cells => switch (_area) {
    null => null,
    final area => {
      for (var y = area.top; y < area.bottom; y++)
        for (var x = area.left; x < area.right; x++) y * _pattern.width + x,
    },
  };

  void _update(void Function() change) => _tools.update(change);

  void selectAll() => _update(() {
    _drop();
    _area = Rectangle(0, 0, _pattern.width, _pattern.height);
  });

  /// Forgets the selection and what isn't placed yet.
  void clear() => _update(() {
    _drop();
    _area = null;
  });

  /// Puts back what was being moved.
  void _drop() {
    if (_source case final source?) _area = source;
    _piece = null;
    _source = null;
  }

  void cancel() => _update(_piece == null ? () => _area = null : _drop);

  bool copy() {
    final area = _area;
    if (_piece case final piece?) {
      copiedPiece = piece;
    } else if (area != null) {
      copiedPiece = Piece.of(_pattern, area);
    } else {
      return false;
    }
    _tools.update(() {});
    return true;
  }

  void cut() {
    if (copy()) erase();
  }

  /// Leaves bare fabric in the selected area.
  void erase() {
    if (_piece != null && _source == null) return _update(_drop);
    final cells = (_piece == null ? this.cells : null) ?? _cellsOf(_source);
    if (cells == null) return;
    _drop();
    _tools.edit((editor) => editor.paint(cells, null));
    _tools.update(() {});
  }

  Set<int>? _cellsOf(Rectangle<int>? area) {
    if (area == null) return null;
    final before = _area;
    _area = area;
    final found = cells;
    _area = before;
    return found;
  }

  /// Shows [piece] with its middle at [center], ready to be placed.
  void hold(Piece piece, Offset center) => _update(() {
    _drop();
    _area = null;
    _piece = piece;
    _corner = _limited(
      Point(
        (center.dx - piece.width / 2).round(),
        (center.dy - piece.height / 2).round(),
      ),
    );
  });

  /// At least one square stays over the pattern, so that it can't get lost.
  Point<int> _limited(Point<int> corner) => Point(
    corner.x.clamp(1 - _piece!.width, _pattern.width - 1),
    corner.y.clamp(1 - _piece!.height, _pattern.height - 1),
  );

  /// Takes the selected stitches off the pattern.
  bool _lift() {
    if (_piece != null) return true;
    final area = _area;
    if (area == null) return false;
    _piece = Piece.of(_pattern, area);
    _corner = area.topLeft;
    _source = area;
    return true;
  }

  /// Mirrors or turns what is selected, around its middle.
  void change(Piece Function(Piece piece) change) {
    if (!_lift()) return;
    _update(() {
      final old = _piece!;
      final changed = _piece = change(old);
      _corner = _limited(
        Point(
          _corner.x + (old.width - changed.width) ~/ 2,
          _corner.y + (old.height - changed.height) ~/ 2,
        ),
      );
    });
  }

  void nudge(int x, int y) {
    if (!_lift()) return;
    _update(() => _corner = _limited(Point(_corner.x + x, _corner.y + y)));
  }

  /// Makes [piece] part of the pattern. It stays selected.
  void place() {
    final piece = _piece;
    if (piece == null) return;
    final from = _cellsOf(_source) ?? const <int>{};
    final placed = piece.placedOn(_pattern, _corner.x, _corner.y);
    final (left, top) = (max(0, _corner.x), max(0, _corner.y));
    _area = Rectangle(
      left,
      top,
      min(_pattern.width, _corner.x + piece.width) - left,
      min(_pattern.height, _corner.y + piece.height) - top,
    );
    _piece = null;
    _source = null;
    _tools.paintEach({for (final cell in from) cell: null, ...placed});
  }

  // While dragging: where it started, and how things were.
  Offset? _start;
  late Point<int> _startCorner;
  late (Rectangle<int>?, Piece?, Rectangle<int>?, Point<int>) _before;

  void drag(Offset from, Offset to) {
    if (_start == null) {
      _start = from;
      _before = (_area, _piece, _source, _corner);
      final inside = _area?.containsPoint(
        Point(from.dx.floor(), from.dy.floor()),
      );
      // The far edge of a rectangle counts as inside, but isn't.
      final onArea =
          (inside ?? false) &&
          from.dx < _area!.right &&
          from.dy < _area!.bottom;
      if (_piece == null && onArea) _lift();
      _startCorner = _corner;
    }
    final start = _start!;
    if (_piece != null) {
      _corner = _limited(
        Point(
          _startCorner.x + (to.dx - start.dx).round(),
          _startCorner.y + (to.dy - start.dy).round(),
        ),
      );
      return;
    }
    int column(Offset point) => point.dx.floor().clamp(0, _pattern.width - 1);
    int row(Offset point) => point.dy.floor().clamp(0, _pattern.height - 1);
    final (left, right) = (
      min(column(start), column(to)),
      max(column(start), column(to)),
    );
    final (top, bottom) = (min(row(start), row(to)), max(row(start), row(to)));
    _area = Rectangle(left, top, right - left + 1, bottom - top + 1);
  }

  void endDrag() => _start = null;

  void cancelDrag() {
    if (_start == null) return;
    _start = null;
    final (area, piece, source, corner) = _before;
    _area = area;
    _piece = piece;
    _source = source;
    _corner = corner;
  }
}
