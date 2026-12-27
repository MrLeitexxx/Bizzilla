import 'dart:math';

import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/highlight.dart';
import '../project/session.dart';
import '../project/stitch_kind.dart';
import 'color_names.dart';
import 'ornaments.dart';

/// Lines in colours lighter than this get dark edges, to show on white.
bool needsEdge(Rgb color) => color.intensity > 600;

Path pathOf(DetailShape shape, double x, double y) => Path()
  ..addPolygon([
    for (final (dx, dy) in shape.outline) Offset(x + dx, y + dy),
  ], true);

/// The pixels of the photo under a pattern. Some of them may not exist, if rows
/// or columns were added to it.
Rect coveredBy(SquareGrid grid) =>
    Offset(-grid.left * grid.stitchWidth, -grid.top * grid.stitchHeight) &
    Size(grid.width * grid.stitchWidth, grid.height * grid.stitchHeight);

/// Draws what a picture with one pixel for each stitch can't show: part
/// stitches, backstitches, French knots and beads. One unit is one square of [width] in a row.
class DetailPainter {
  const DetailPainter({
    required this.width,
    required this.height,
    required this.partStitches,
    required this.backstitches,
    required this.ornaments,
    required this._colorOf,
    this.highlight,
  });

  DetailPainter.of(StitchPattern pattern, [Highlight? highlight])
    : this(
        width: pattern.width,
        height: pattern.height,
        partStitches: pattern.partStitches,
        backstitches: pattern.backstitches,
        ornaments: pattern.ornaments,
        colorOf: (color) => pattern.palette[color - 1].color,
        highlight: highlight,
      );

  DetailPainter.ofChart(Chart chart, [Highlight? highlight])
    : this(
        width: chart.width,
        height: chart.height,
        partStitches: chart.partStitches,
        backstitches: chart.backstitches,
        ornaments: chart.ornaments,
        colorOf: (color) => Rgb.fromValue(chart.palette[color - 1].color),
        highlight: highlight,
      );

  /// For the picture of [image]. Null if that shows everything already.
  static DetailPainter? ofImage(ProjectImage image, [Highlight? highlight]) {
    if (image.finished?.chart case final chart?) {
      return chart.partStitches.isEmpty &&
              chart.backstitches.isEmpty &&
              chart.ornaments.isEmpty
          ? null
          : DetailPainter.ofChart(chart, highlight);
    }
    final pattern = image.pattern?.editor.pattern;
    return pattern == null || !pattern.hasDetails
        ? null
        : DetailPainter.of(pattern, highlight);
  }

  final int width, height;
  final Map<int, Quarters> partStitches;
  final Map<StitchLine, int> backstitches;
  final Map<StitchPoint, Ornament> ornaments;

  final Rgb Function(int color) _colorOf;

  /// If given, the other colours fade.
  final Highlight? highlight;

  /// How a colour looks. [color] is its position in the palette plus 1.
  Rgb colorOf(int color) {
    final looks = _colorOf(color);
    return highlight?.show(color, looks) ?? looks;
  }

  /// Everything. [scale] is the size of a square on screen.
  void paint(Canvas canvas, Rect visible, double scale) {
    paintParts(canvas, visible);
    paintLines(canvas, visible, scale);
    paintOrnaments(canvas, visible, scale);
  }

  /// Everything, on a canvas that uses pixels of the photo. [covered] are those
  /// that the pattern covers, and [scale] is the size of one on screen.
  void paintOnPhoto(Canvas canvas, Rect visible, double scale, Rect covered) {
    final width = covered.width / this.width;
    final height = covered.height / this.height;
    canvas
      ..save()
      ..translate(covered.left, covered.top)
      ..scale(width, height);
    paint(
      canvas,
      Rect.fromLTRB(
        (visible.left - covered.left) / width,
        (visible.top - covered.top) / height,
        (visible.right - covered.left) / width,
        (visible.bottom - covered.top) / height,
      ),
      scale * width,
    );
    canvas.restore();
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
    // Smooth edges alone would let the background through beside the next
    // square, so there are sharp ones below them.
    final sharp = Paint()..isAntiAlias = false;
    final smooth = Paint();
    eachSquare(visible, (x, y, quarters) {
      for (final shape in shapesOf(quarters)) {
        final path = pathOf(shape, x, y);
        final color = colorOnScreen(colorOf(shape.color));
        canvas
          ..drawPath(path, sharp..color = color)
          ..drawPath(path, smooth..color = color);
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
    // The highlighted ones go over the others.
    final shown = highlight?.color;
    final last = shown == null ? null : paths.remove(shown);
    paths.forEach(
      (color, path) => paintLinePath(
        canvas,
        path,
        colorOf(color),
        scale,
        withEdge: shown == null,
      ),
    );
    if (last != null) paintLinePath(canvas, last, colorOf(shown!), scale);
  }

  /// Calls [draw] for every French knot and bead that can be seen, the
  /// highlighted ones last.
  void eachOrnament(
    Rect visible,
    void Function(StitchPoint place, Ornament ornament) draw,
  ) {
    final near = visible.inflate(1);
    final last = <MapEntry<StitchPoint, Ornament>>[];
    for (final entry in ornaments.entries) {
      if (!near.contains(offsetOf(entry.key))) continue;
      if (entry.value.color == highlight?.color) {
        last.add(entry);
      } else {
        draw(entry.key, entry.value);
      }
    }
    for (final MapEntry(:key, :value) in last) {
      draw(key, value);
    }
  }

  void paintOrnaments(
    Canvas canvas,
    Rect visible,
    double scale, {
    Set<StitchPoint> except = const {},
  }) => eachOrnament(visible, (place, ornament) {
    if (except.contains(place)) return;
    paintOrnament(
      canvas,
      offsetOf(place),
      ornament.kind,
      colorOf(ornament.color),
      scale,
    );
  });
}

/// Draws backstitches, never too thin to see.
void paintLinePath(
  Canvas canvas,
  Path path,
  Rgb color,
  double scale, {
  bool withEdge = true,
}) {
  final width = max(backstitchWidth, 3 / scale);
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  if (withEdge && needsEdge(color)) {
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
