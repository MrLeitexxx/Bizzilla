import 'package:material_ui/material_ui.dart';

import '../project/stitch_kind.dart';

/// The threads of one stitch in a square.
class StitchKindIcon extends StatelessWidget {
  const StitchKindIcon(this.kind, {super.key});

  final StitchKind kind;

  @override
  Widget build(BuildContext context) => Semantics(
    label: kind.label,
    child: CustomPaint(
      size: const Size.square(20),
      painter: _KindPainter(kind, IconTheme.of(context).color!),
    ),
  );
}

class _KindPainter extends CustomPainter {
  _KindPainter(this.kind, this.color);

  final StitchKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width);
    final square = Paint()
      ..style = PaintingStyle.stroke
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = 0.05;
    final thread = Paint()
      ..color = color
      ..strokeWidth = 0.16
      ..strokeCap = StrokeCap.round;
    canvas.drawRect(const Rect.fromLTWH(0, 0, 1, 1), square);
    const middle = Offset(0.5, 0.5);
    void leg(double x, double y) =>
        canvas.drawLine(Offset(x, y), middle, thread);
    if (kind.ornament != null) {
      kind == StitchKind.knot
          ? canvas.drawCircle(middle, 0.27, Paint()..color = color)
          : canvas.drawCircle(
              middle,
              0.2,
              thread..style = PaintingStyle.stroke,
            );
      return;
    }
    if (kind == StitchKind.line) {
      canvas.drawLine(const Offset(0, 1), const Offset(1, 1), thread);
      canvas.drawLine(const Offset(1, 1), const Offset(1, 0), thread);
      return;
    }
    leg(0.2, 0.8);
    if (kind != StitchKind.quarter) leg(0.8, 0.2);
    if (kind == StitchKind.threeQuarter || kind == StitchKind.full) {
      leg(0.8, 0.8);
    }
    if (kind == StitchKind.full) leg(0.2, 0.2);
  }

  @override
  bool shouldRepaint(_KindPainter old) =>
      old.kind != kind || old.color != color;
}
