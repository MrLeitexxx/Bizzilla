import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'photo_view.dart';

/// A small view of the whole picture that shows which part is on screen. Tap
/// or drag to go somewhere else. It's hidden while everything is on screen.
class MiniMap extends StatelessWidget {
  const MiniMap({
    super.key,
    required this.picture,
    required this.photoSize,
    required this.position,
    this.largest = 150,
  });

  final ui.Image picture;
  final Size photoSize;
  final ViewPosition position;
  final double largest;

  @override
  Widget build(BuildContext context) {
    final scale = largest / max(photoSize.width, photoSize.height);
    // Very long pictures still need something to touch.
    final size = Size(
      max(24, photoSize.width * scale),
      max(24, photoSize.height * scale),
    );
    void goTo(Offset local) => position.moveTo(
      Offset(
        (local.dx / size.width).clamp(0, 1) * photoSize.width,
        (local.dy / size.height).clamp(0, 1) * photoSize.height,
      ),
    );
    return Semantics(
      label: texts.overview,
      child: GestureDetector(
        onTapUp: (details) => goTo(details.localPosition),
        onPanStart: (details) => goTo(details.localPosition),
        onPanUpdate: (details) => goTo(details.localPosition),
        child: CustomPaint(
          size: size,
          painter: _MiniMapPainter(this, Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}

class _MiniMapPainter extends CustomPainter {
  _MiniMapPainter(this.map, this.color) : super(repaint: map.position);

  final MiniMap map;
  final Color color;

  Rect? get _visible => map.position.visiblePart(map.photoSize);

  @override
  void paint(Canvas canvas, Size size) {
    final visible = _visible;
    if (visible == null) return;
    final whole = Offset.zero & size;
    canvas
      ..drawShadow(Path()..addRect(whole), Colors.black, 3, false)
      ..drawImageRect(
        map.picture,
        Offset.zero &
            Size(map.picture.width.toDouble(), map.picture.height.toDouble()),
        whole,
        Paint()..filterQuality = FilterQuality.medium,
      );
    final (sx, sy) = (
      size.width / map.photoSize.width,
      size.height / map.photoSize.height,
    );
    final part = Rect.fromLTRB(
      visible.left * sx,
      visible.top * sy,
      visible.right * sx,
      visible.bottom * sy,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.black;
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(whole)
          ..addRect(part),
        Paint()..color = Colors.white24,
      )
      ..drawRect(whole, line..strokeWidth = 1);
    // At least a few pixels, or it can't be seen in a large pattern.
    final frame = Rect.fromCenter(
      center: part.center,
      width: max(8, part.width),
      height: max(8, part.height),
    );
    canvas
      ..drawRect(
        frame,
        line
          ..color = Colors.white
          ..strokeWidth = 5,
      )
      ..drawRect(
        frame,
        line
          ..color = color
          ..strokeWidth = 2.5,
      );
  }

  @override
  bool? hitTest(Offset position) => _visible != null;

  @override
  bool shouldRepaint(_MiniMapPainter old) => true;
}
