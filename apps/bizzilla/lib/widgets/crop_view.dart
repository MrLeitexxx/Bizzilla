import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

/// Moves the sides of [area] that [left], [top] and so on point out by
/// [delta], or the whole area if there are none. It stays inside [frame]. A
/// [ratio] of width to height is kept, if there is one.
Rect dragCrop(
  Rect area,
  Offset delta,
  Size frame, {
  bool left = false,
  bool top = false,
  bool right = false,
  bool bottom = false,
  double? ratio,
  double smallest = 16,
}) {
  final minWidth = min(smallest, frame.width);
  final minHeight = min(smallest, frame.height);
  if (!left && !top && !right && !bottom) {
    return area.shift(
      Offset(
        delta.dx.clamp(-area.left, max(-area.left, frame.width - area.right)),
        delta.dy.clamp(-area.top, max(-area.top, frame.height - area.bottom)),
      ),
    );
  }
  double limit(double value, double low, double high) =>
      value.clamp(low, max(low, high));
  final moved = Rect.fromLTRB(
    left ? limit(area.left + delta.dx, 0, area.right - minWidth) : area.left,
    top ? limit(area.top + delta.dy, 0, area.bottom - minHeight) : area.top,
    right
        ? limit(area.right + delta.dx, area.left + minWidth, frame.width)
        : area.right,
    bottom
        ? limit(area.bottom + delta.dy, area.top + minHeight, frame.height)
        : area.bottom,
  );
  if (ratio == null) return moved;

  // The opposite side stays where it is. If neither side moves, the middle.
  final x = left ? area.right : (right ? area.left : area.center.dx);
  final y = top ? area.bottom : (bottom ? area.top : area.center.dy);
  final double roomX = left
      ? x
      : (right ? frame.width - x : 2.0 * min(x, frame.width - x));
  final double roomY = top
      ? y
      : (bottom ? frame.height - y : 2.0 * min(y, frame.height - y));
  final double wanted = switch ((left || right, top || bottom)) {
    (true, true) => max(moved.width, moved.height * ratio),
    (true, false) => moved.width,
    _ => moved.height * ratio,
  };
  final double width = min(
    max<double>(wanted, max<double>(minWidth, minHeight * ratio)),
    min(roomX, roomY * ratio),
  );
  final height = width / ratio;
  return Rect.fromLTWH(
    left ? x - width : (right ? x : x - width / 2),
    top ? y - height : (bottom ? y : y - height / 2),
    width,
    height,
  );
}

/// The largest area of the given [ratio] in [frame], as near to the middle of
/// [area] as possible.
Rect cropWithRatio(Rect area, Size frame, double ratio) {
  final width = min(frame.width, frame.height * ratio);
  final height = width / ratio;
  return Rect.fromLTWH(
    (area.center.dx - width / 2).clamp(0.0, frame.width - width),
    (area.center.dy - height / 2).clamp(0.0, frame.height - height),
    width,
    height,
  );
}

/// Shows a photo as it will be after [adjustment], and lets the user drag the
/// sides of the part to keep.
class CropView extends StatefulWidget {
  const CropView({
    super.key,
    required this.picture,
    required this.adjustment,
    this.ratio,
    required this.onCrop,
    required this.label,
  });

  final ui.Image picture;
  final PhotoAdjustment adjustment;

  /// The width divided by the height to keep, or null for any.
  final double? ratio;
  final ValueChanged<CropArea> onCrop;

  /// Describes the picture to people who can't see it.
  final String label;

  @override
  State<CropView> createState() => _CropViewState();
}

class _CropViewState extends State<CropView> {
  /// Room for fingers around the photo.
  static const _margin = 24.0;

  /// How near to a side counts as touching it.
  static const _reach = 28.0;

  // What is being dragged, and where it was at first.
  Rect? _start;
  Offset _from = Offset.zero;
  bool _left = false, _top = false, _right = false, _bottom = false;

  Size get _frame {
    final size = widget.adjustment.turnedSize(
      widget.picture.width,
      widget.picture.height,
    );
    return Size(size.width.toDouble(), size.height.toDouble());
  }

  void _onStart(Offset point, Rect shown, double scale) {
    final area = _areaOf(widget.adjustment.crop, _frame);
    final crop = Rect.fromLTRB(
      shown.left + area.left * scale,
      shown.top + area.top * scale,
      shown.left + area.right * scale,
      shown.top + area.bottom * scale,
    );
    if (!crop.inflate(_reach).contains(point)) return;
    // In a small area, leave room in the middle for moving it.
    final reachX = min(_reach, crop.width / 3);
    final reachY = min(_reach, crop.height / 3);
    _left = point.dx < crop.left + reachX;
    _right = !_left && point.dx > crop.right - reachX;
    _top = point.dy < crop.top + reachY;
    _bottom = !_top && point.dy > crop.bottom - reachY;
    _start = area;
    _from = point;
  }

  void _onMove(Offset point, double scale) {
    final start = _start;
    if (start == null) return;
    final frame = _frame;
    final area = dragCrop(
      start,
      (point - _from) / scale,
      frame,
      left: _left,
      top: _top,
      right: _right,
      bottom: _bottom,
      ratio: widget.ratio,
    );
    widget.onCrop(cropFrom(area, frame));
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final frame = _frame;
      final space = Size(
        max(1, constraints.maxWidth - 2 * _margin),
        max(1, constraints.maxHeight - 2 * _margin),
      );
      final scale = min(space.width / frame.width, space.height / frame.height);
      final shown = Rect.fromCenter(
        center: constraints.biggest.center(Offset.zero),
        width: frame.width * scale,
        height: frame.height * scale,
      );
      return Semantics(
        image: true,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (details) =>
              _onStart(details.localPosition, shown, scale),
          onPanUpdate: (details) => _onMove(details.localPosition, scale),
          onPanEnd: (_) => _start = null,
          onPanCancel: () => _start = null,
          child: CustomPaint(
            size: Size.infinite,
            painter: _CropPainter(widget.picture, widget.adjustment, shown),
          ),
        ),
      );
    },
  );
}

Rect _areaOf(CropArea crop, Size frame) => Rect.fromLTRB(
  crop.left * frame.width,
  crop.top * frame.height,
  crop.right * frame.width,
  crop.bottom * frame.height,
);

CropArea cropFrom(Rect area, Size frame) => (
  left: area.left / frame.width,
  top: area.top / frame.height,
  right: area.right / frame.width,
  bottom: area.bottom / frame.height,
);

class _CropPainter extends CustomPainter {
  _CropPainter(this.picture, this.adjustment, this.shown);

  final ui.Image picture;
  final PhotoAdjustment adjustment;

  /// Where the whole photo goes.
  final Rect shown;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = adjustment.turnedSize(picture.width, picture.height);
    final scale =
        shown.width /
        frame.width *
        adjustment.enlargement(picture.width, picture.height);
    canvas
      ..save()
      ..clipRect(shown)
      ..translate(shown.center.dx, shown.center.dy)
      ..rotate((adjustment.quarterTurns * 90 + adjustment.degrees) * pi / 180);
    final full = Size(picture.width.toDouble(), picture.height.toDouble());
    canvas
      ..drawImageRect(
        picture,
        Offset.zero & full,
        Rect.fromCenter(
          center: Offset.zero,
          width: full.width * scale,
          height: full.height * scale,
        ),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.matrix(adjustment.colorMatrix),
      )
      ..restore();

    final crop = _areaOf(adjustment.crop, shown.size).shift(shown.topLeft);
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(shown)
        ..addRect(crop),
      Paint()..color = const Color(0xa0000000),
    );
    // Dark below light, so that the lines show on any photo.
    for (final (color, extra) in const [
      (Color(0x99000000), 2.0),
      (Color(0xffffffff), 0.0),
    ]) {
      Paint pen(double width) => Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + extra;
      canvas.drawRect(crop, pen(1.5));
      final corner = min(20.0, crop.shortestSide / 3);
      for (final (point, x, y) in [
        (crop.topLeft, 1, 1),
        (crop.topRight, -1, 1),
        (crop.bottomLeft, 1, -1),
        (crop.bottomRight, -1, -1),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(point.dx + corner * x, point.dy)
            ..lineTo(point.dx, point.dy)
            ..lineTo(point.dx, point.dy + corner * y),
          pen(4),
        );
      }
    }
    // Thirds help to place what matters, and to see whether it's straight.
    final thin = Paint()..color = const Color(0x80ffffff);
    for (final part in const [1 / 3, 2 / 3]) {
      final x = crop.left + crop.width * part;
      final y = crop.top + crop.height * part;
      canvas
        ..drawLine(Offset(x, crop.top), Offset(x, crop.bottom), thin)
        ..drawLine(Offset(crop.left, y), Offset(crop.right, y), thin);
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.picture != picture ||
      old.adjustment != adjustment ||
      old.shown != shown;
}
