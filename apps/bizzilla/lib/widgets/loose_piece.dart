import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../photo.dart';
import '../project/area_tool.dart';
import 'detail_painter.dart';

/// The full stitches of [piece], with one pixel for each.
Future<ui.Image> pictureOfPiece(Piece piece) {
  final rgba = Uint8List(piece.width * piece.height * 4);
  for (final (i, stitch) in piece.stitches.indexed) {
    if (stitch == null) continue;
    rgba
      ..[i * 4] = stitch.color.r
      ..[i * 4 + 1] = stitch.color.g
      ..[i * 4 + 2] = stitch.color.b
      ..[i * 4 + 3] = 255;
  }
  return pictureFromRgba(piece.width, piece.height, rgba);
}

/// Makes the picture of a piece, and tells when it's ready.
class PiecePictures extends ChangeNotifier {
  Piece? _piece;
  ui.Image? _picture;
  bool _isDisposed = false;

  /// Null for a moment, each time that [piece] is another.
  ui.Image? of(Piece piece) {
    if (!identical(piece, _piece)) {
      _piece = piece;
      _picture = null;
      unawaited(_make(piece));
    }
    return _picture;
  }

  Future<void> _make(Piece piece) async {
    final picture = await pictureOfPiece(piece);
    if (_isDisposed || !identical(piece, _piece)) return;
    _picture = picture;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

Rect _rectOf(Rectangle<int> area) => Rect.fromLTWH(
  area.left.toDouble(),
  area.top.toDouble(),
  area.width.toDouble(),
  area.height.toDouble(),
);

/// Draws the stitches that are moving, and [fabric] where they come from. One
/// unit is one square.
void paintLoosePiece(
  Canvas canvas,
  AreaTool tool,
  PiecePictures pictures,
  Color fabric,
) {
  final piece = tool.piece;
  if (piece == null) return;
  if (tool.source case final source?) {
    canvas.drawRect(
      _rectOf(source),
      Paint()
        ..color = fabric
        ..isAntiAlias = false,
    );
  }
  final picture = pictures.of(piece);
  if (picture == null) return;
  canvas.drawImage(
    picture,
    Offset(tool.corner.x.toDouble(), tool.corner.y.toDouble()),
    Paint()..filterQuality = FilterQuality.none,
  );
  _onPiece(canvas, tool, (details, whole) => details.paintParts(canvas, whole));
}

/// Draws the backstitches, knots and beads that are moving, which go over
/// everything.
void paintLooseLines(Canvas canvas, AreaTool tool, double scale) => _onPiece(
  canvas,
  tool,
  (details, whole) => details
    ..paintLines(canvas, whole, scale)
    ..paintOrnaments(canvas, whole, scale),
);

void _onPiece(
  Canvas canvas,
  AreaTool tool,
  void Function(DetailPainter details, Rect whole) paint,
) {
  final piece = tool.piece;
  if (piece == null || !piece.pattern.hasDetails) return;
  canvas
    ..save()
    ..translate(tool.corner.x.toDouble(), tool.corner.y.toDouble());
  paint(
    DetailPainter.of(piece.pattern),
    Offset.zero & Size(piece.width.toDouble(), piece.height.toDouble()),
  );
  canvas.restore();
}

/// Draws a line of dashes around what is selected.
void paintSelection(Canvas canvas, AreaTool tool, double scale) {
  final area = switch (tool.piece) {
    final piece? => Rectangle(
      tool.corner.x,
      tool.corner.y,
      piece.width,
      piece.height,
    ),
    null => tool.area,
  };
  if (area == null) return;
  final rect = _rectOf(area);
  _paintDashes(canvas, scale, Colors.black, [
    (rect.topLeft, rect.topRight),
    (rect.topRight, rect.bottomRight),
    (rect.bottomRight, rect.bottomLeft),
    (rect.bottomLeft, rect.topLeft),
  ]);
}

/// The lines at which what the user draws is mirrored.
void paintMiddle(Canvas canvas, Symmetry symmetry, double scale) {
  final Symmetry(:x, :y, :width, :height) = symmetry;
  _paintDashes(canvas, scale, const Color(0xffc2006b), [
    if (x != null) (Offset(x / 2, 0), Offset(x / 2, height.toDouble())),
    if (y != null) (Offset(0, y / 2), Offset(width.toDouble(), y / 2)),
  ]);
}

/// Dashes on white, which show on every colour.
void _paintDashes(
  Canvas canvas,
  double scale,
  Color color,
  List<(Offset, Offset)> sides,
) {
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5 / scale;
  final under = Path(), path = Path();
  // Short dashes on small areas, and never too many on large ones.
  final whole = sides.fold(0.0, (sum, s) => sum + (s.$2 - s.$1).distance);
  final dash = max(6 / scale, whole / 800);
  for (final (from, to) in sides) {
    under
      ..moveTo(from.dx, from.dy)
      ..lineTo(to.dx, to.dy);
    final length = (to - from).distance;
    for (var at = 0.0; at < length; at += 2 * dash) {
      path
        ..moveTo(
          ui.lerpDouble(from.dx, to.dx, at / length)!,
          ui.lerpDouble(from.dy, to.dy, at / length)!,
        )
        ..lineTo(
          ui.lerpDouble(from.dx, to.dx, min(1, (at + dash) / length))!,
          ui.lerpDouble(from.dy, to.dy, min(1, (at + dash) / length))!,
        );
    }
  }
  canvas
    ..drawPath(under, line..color = Colors.white)
    ..drawPath(path, line..color = color);
}
