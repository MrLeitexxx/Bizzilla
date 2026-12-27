import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'color_names.dart';
import 'detail_painter.dart';
import 'loose_piece.dart';

/// Shows all of a piece on the fabric, as large as fits.
class PiecePreview extends StatefulWidget {
  const PiecePreview(this.piece, {super.key, required this.fabric});

  final Piece piece;
  final Rgb fabric;

  @override
  State<PiecePreview> createState() => _PiecePreviewState();
}

class _PiecePreviewState extends State<PiecePreview> {
  /// Stays until the picture of the next piece is ready.
  (Piece, ui.Image)? _shown;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(PiecePreview old) {
    super.didUpdateWidget(old);
    if (!identical(old.piece, widget.piece)) unawaited(_load());
  }

  Future<void> _load() async {
    final piece = widget.piece;
    final picture = await pictureOfPiece(piece);
    if (!mounted || !identical(piece, widget.piece)) return picture.dispose();
    final old = _shown;
    setState(() => _shown = (piece, picture));
    old?.$2.dispose();
  }

  @override
  void dispose() {
    _shown?.$2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: CustomPaint(painter: _PiecePainter(_shown, widget.fabric)),
  );
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.shown, this.fabric);

  final (Piece, ui.Image)? shown;
  final Rgb fabric;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = colorOnScreen(fabric));
    final (piece, picture) = shown ?? (null, null);
    if (piece == null) return;
    final scale = min(
      (size.width - 8) / piece.width,
      (size.height - 8) / piece.height,
    ).clamp(0.0, 8.0);
    final whole = Size(piece.width.toDouble(), piece.height.toDouble());
    canvas
      ..translate(
        (size.width - whole.width * scale) / 2,
        (size.height - whole.height * scale) / 2,
      )
      ..scale(scale)
      ..drawImage(
        picture!,
        Offset.zero,
        Paint()
          ..filterQuality = scale < 1
              ? FilterQuality.medium
              : FilterQuality.none,
      );
    if (piece.pattern.hasDetails) {
      DetailPainter.of(piece.pattern).paint(canvas, Offset.zero & whole, scale);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter old) =>
      old.shown != shown || old.fabric != fabric;
}
