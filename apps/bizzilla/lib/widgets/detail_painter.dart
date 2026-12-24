import 'dart:math';

import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/session.dart';
import 'color_names.dart';

/// How thick backstitches are, compared to a square.
const backstitchWidth = 0.16;

/// Lines in colours lighter than this get dark edges, to show on white.
bool needsEdge(Rgb color) => color.intensity > 600;

Path pathOf(DetailShape shape, double x, double y) => Path()
  ..addPolygon([
    for (final (dx, dy) in shape.outline) Offset(x + dx, y + dy),
  ], true);

/// Draws what a picture with one pixel for each stitch can't show: part
/// stitches and backstitches. One unit is one square of [width] in a row.
class DetailPainter {
  const DetailPainter({
    required this.width,
    required this.partStitches,
    required this.backstitches,
    required this.colorOf,
  });

  DetailPainter.of(StitchPattern pattern)
    : this(
        width: pattern.width,
        partStitches: pattern.partStitches,
        backstitches: pattern.backstitches,
        colorOf: (color) => pattern.palette[color - 1].color,
      );

  DetailPainter.ofChart(Chart chart)
    : this(
        width: chart.width,
        partStitches: chart.partStitches,
        backstitches: chart.backstitches,
        colorOf: (color) => Rgb.fromValue(chart.palette[color - 1].color),
      );

  /// For the picture of [image]. Null if that shows everything already.
  static DetailPainter? ofImage(ProjectImage image) {
    if (image.finished?.chart case final chart?) {
      return chart.partStitches.isEmpty && chart.backstitches.isEmpty
          ? null
          : DetailPainter.ofChart(chart);
    }
    final pattern = image.pattern?.editor.pattern;
    return pattern == null || !pattern.hasDetails
        ? null
        : DetailPainter.of(pattern);
  }

  final int width;
  final Map<int, Quarters> partStitches;
  final Map<StitchLine, int> backstitches;

  /// Gets a position in the palette plus 1.
  final Rgb Function(int color) colorOf;

  /// Everything. [scale] is the size of a square on screen.
  void paint(Canvas canvas, Rect visible, double scale) {
    paintParts(canvas, visible);
    paintLines(canvas, visible, scale);
  }

  /// Calls [draw] for every square with part stitches that can be seen.
  void eachSquare(
    Rect visible,
    void Function(double x, double y, Quarters quarters) draw,
  ) {
    partStitches.forEach((cell, quarters) {
      final (x, y) = ((cell % width).toDouble(), (cell ~/ width).toDouble());
      if (x + 1 < visible.left ||
          x > visible.right ||
          y + 1 < visible.top ||
          y > visible.bottom) {
        return;
      }
      draw(x, y, quarters);
    });
  }

  void paintParts(Canvas canvas, Rect visible) {
    final paint = Paint();
    eachSquare(visible, (x, y, quarters) {
      for (final shape in shapesOf(quarters)) {
        canvas.drawPath(
          pathOf(shape, x, y),
          paint..color = colorOnScreen(colorOf(shape.color)),
        );
      }
    });
  }

  void paintLines(
    Canvas canvas,
    Rect visible,
    double scale, {
    Set<StitchLine> except = const {},
  }) {
    if (backstitches.isEmpty) return;
    final near = visible.inflate(1);
    final paths = <int, Path>{};
    backstitches.forEach((line, color) {
      final (a, b) = (
        Offset(line.x1.toDouble(), line.y1.toDouble()),
        Offset(line.x2.toDouble(), line.y2.toDouble()),
      );
      if (except.contains(line) ||
          max(a.dx, b.dx) < near.left ||
          min(a.dx, b.dx) > near.right ||
          max(a.dy, b.dy) < near.top ||
          min(a.dy, b.dy) > near.bottom) {
        return;
      }
      (paths[color] ??= Path())
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    });
    paths.forEach(
      (color, path) => paintLinePath(canvas, path, colorOf(color), scale),
    );
  }
}

/// Draws backstitches, never too thin to see.
void paintLinePath(Canvas canvas, Path path, Rgb color, double scale) {
  final width = max(backstitchWidth, 1.2 / scale);
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  if (needsEdge(color)) {
    canvas.drawPath(
      path,
      paint
        ..color = const Color(0xff808080)
        ..strokeWidth = width + max(0.05, 1 / scale),
    );
  }
  canvas.drawPath(
    path,
    paint
      ..color = colorOnScreen(color)
      ..strokeWidth = width,
  );
}
