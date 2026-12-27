import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/stitched_size.dart';
import '../widgets/color_names.dart';

/// Asks for text to stitch in [color]. Returns null if the user cancels.
Future<Piece?> chooseText(
  BuildContext context,
  StitchColor color, {
  Rgb fabric = const Rgb(255, 255, 255),
}) => showDialog(context: context, builder: (_) => _TextDialog(color, fabric));

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.color, this.fabric);

  final StitchColor color;
  final Rgb fabric;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  /// How tall capitals are.
  static const _height = 7;

  final _text = TextEditingController();
  int _scale = 1;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final piece = writeText(_text.text, widget.color, scale: _scale);
    final missing = missingLetters(_text.text);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(texts.addText),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: 200,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: texts.yourText),
              onChanged: (_) => setState(() {}),
            ),
            Text(texts.letterSize(_scale * _height)),
            Slider(
              value: _scale.toDouble(),
              min: 1,
              max: 6,
              divisions: 5,
              label: '${_scale * _height}',
              semanticFormatterCallback: (value) =>
                  texts.letterSize(value.round() * _height),
              onChanged: (value) => setState(() => _scale = value.round()),
            ),
            if (missing.isNotEmpty)
              Text(
                texts.cantStitch(missing.join(' ')),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            if (piece != null) ...[
              SizedBox(
                height: 100,
                child: CustomPaint(
                  painter: _PiecePainter(piece, widget.fabric),
                ),
              ),
              Text(
                texts.sizeInStitches(
                  '${StitchedSize(piece.width, piece.height)}',
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: piece == null ? null : () => Navigator.pop(context, piece),
          child: Text(texts.use),
        ),
      ],
    );
  }
}

/// Shows all of a piece on the fabric.
class _PiecePainter extends CustomPainter {
  _PiecePainter(this.piece, this.fabric);

  final Piece piece;
  final Rgb fabric;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colorOnScreen(fabric));
    final scale = min(
      (size.width - 8) / piece.width,
      (size.height - 8) / piece.height,
    ).clamp(0.0, 8.0);
    canvas
      ..translate(
        (size.width - piece.width * scale) / 2,
        (size.height - piece.height * scale) / 2,
      )
      ..scale(scale);
    final paint = Paint();
    for (final (i, stitch) in piece.stitches.indexed) {
      if (stitch == null) continue;
      canvas.drawRect(
        Rect.fromLTWH(
          (i % piece.width).toDouble(),
          (i ~/ piece.width).toDouble(),
          // A little more, so that there are no gaps between them.
          1.02,
          1.02,
        ),
        paint..color = colorOnScreen(stitch.color),
      );
    }
  }

  @override
  bool shouldRepaint(_PiecePainter old) => old.piece != piece;
}
