import 'package:material_ui/material_ui.dart';

/// Draws lines between the squares of a pattern, with a thicker one after
/// every ten. One unit of [canvas] is one square, which is [scale] pixels.
void paintGrid(Canvas canvas, Rect visible, double scale, Color color) {
  if (visible.isEmpty) return;
  final paint = Paint()
    ..color = color
    ..isAntiAlias = false;
  for (final (step, thickness) in [
    // Lines that are closer together would hide the pattern.
    if (scale >= 8) (1, 1.0),
    if (scale >= 1.5) (10, 2.0),
  ]) {
    paint.strokeWidth = thickness / scale;
    final left = (visible.left / step).ceil() * step;
    for (var x = left; x <= visible.right; x += step) {
      canvas.drawLine(
        Offset(x.toDouble(), visible.top),
        Offset(x.toDouble(), visible.bottom),
        paint,
      );
    }
    final top = (visible.top / step).ceil() * step;
    for (var y = top; y <= visible.bottom; y += step) {
      canvas.drawLine(
        Offset(visible.left, y.toDouble()),
        Offset(visible.right, y.toDouble()),
        paint,
      );
    }
  }
}
