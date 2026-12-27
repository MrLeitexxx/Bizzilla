import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/stitch_kind.dart';
import 'color_names.dart';

/// Draws a French knot as a dot, and a bead with a hole. Never too small to
/// see. One unit is one square, and [scale] its size on screen.
void paintOrnament(
  Canvas canvas,
  Offset place,
  OrnamentKind kind,
  Rgb color,
  double scale,
) {
  final radius = max(ornamentRadius, 2.5 / scale);
  // Shows on stitches in the same colour too.
  final edge = color.intensity > 300
      ? const Color(0xb0000000)
      : const Color(0xc0ffffff);
  canvas
    ..drawCircle(place, radius, Paint()..color = colorOnScreen(color))
    ..drawCircle(
      place,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = edge
        ..strokeWidth = min(0.06, radius / 4),
    );
  if (kind == OrnamentKind.bead) {
    canvas.drawCircle(place, radius * 0.35, Paint()..color = edge);
  }
}
