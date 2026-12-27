import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/detail_painter.dart';
import '../widgets/picture_loader.dart';

/// Asks how many rows and columns to add to each side of a pattern, or to take
/// away. Returns null if the user cancels.
Future<CanvasChange?> chooseCanvasSize(
  BuildContext context,
  ProjectSession session,
  ProjectImage image,
) => showDialog(
  context: context,
  builder: (_) => _CanvasSizeDialog(session, image),
);

class _CanvasSizeDialog extends StatefulWidget {
  const _CanvasSizeDialog(this.session, this.image);

  final ProjectSession session;
  final ProjectImage image;

  @override
  State<_CanvasSizeDialog> createState() => _CanvasSizeDialogState();
}

class _CanvasSizeDialogState extends State<_CanvasSizeDialog> {
  late final _pattern = widget.image.pattern!.editor.pattern;
  late final _details = DetailPainter.ofImage(widget.image);
  late final _fabric = Fabric.load(widget.session.storage);

  late final _left = _field(), _right = _field();
  late final _top = _field(), _bottom = _field();

  /// Cuts off everything around the stitches. Null if there is nothing to cut.
  late final CanvasChange? _trimmed = switch (_pattern.stitchedArea) {
    null => null,
    final area => switch (CanvasChange(
      left: -area.left,
      top: -area.top,
      right: area.right - _pattern.width,
      bottom: area.bottom - _pattern.height,
    )) {
      final change => change.isNone ? null : change,
    },
  };

  late CanvasChange _change;
  ColorUse? _lost;

  TextEditingController _field() => TextEditingController(text: '0');

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    for (final field in [_left, _right, _top, _bottom]) {
      field.dispose();
    }
    super.dispose();
  }

  /// An empty field, or one with only a minus so far, changes nothing.
  static int _valueOf(TextEditingController field) =>
      int.tryParse(field.text) ?? 0;

  void _read() {
    _change = CanvasChange(
      left: _valueOf(_left),
      top: _valueOf(_top),
      right: _valueOf(_right),
      bottom: _valueOf(_bottom),
    );
    _lost = _isPossible ? _pattern.cutOffBy(_change) : null;
  }

  void _set(TextEditingController field, int value) {
    final text = '${value.clamp(-9999, 9999)}';
    field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _add(TextEditingController field, int more) => setState(() {
    _set(field, _valueOf(field) + more);
    _read();
  });

  void _trim(CanvasChange change) => setState(() {
    _set(_left, change.left);
    _set(_top, change.top);
    _set(_right, change.right);
    _set(_bottom, change.bottom);
    _read();
  });

  StitchedSize get _size => StitchedSize(
    _pattern.width + _change.left + _change.right,
    _pattern.height + _change.top + _change.bottom,
  );

  /// A pattern from a large photo may be larger than a canvas that starts
  /// empty. It just can't grow then.
  bool get _isPossible =>
      _change.fits(_pattern.width, _pattern.height) &&
      _size.isPossible &&
      _size.width <= max(ProjectSession.maxCanvasSide, _pattern.width) &&
      _size.height <= max(ProjectSession.maxCanvasSide, _pattern.height);

  String get _limits => texts.canvasLimits('${ProjectSession.maxCanvasSide}');

  static String _describe(ColorUse lost) => [
    if (lost.stitches > 0) texts.stitchCount(lost.stitches),
    if (lost.lines > 0) texts.backstitchCount(lost.lines),
    if (lost.knots > 0) texts.knotCount(lost.knots),
    if (lost.beads > 0) texts.beadCount(lost.beads),
  ].join(', ');

  Widget _side(TextEditingController field, String label) {
    final name = ExcludeSemantics(child: Text(label));
    // Large text leaves no room for it in the row.
    if (MediaQuery.textScalerOf(context).scale(1) <= 1.3) {
      return _sideRow(field, label, Expanded(child: name));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [name, _sideRow(field, label, const Spacer())],
    );
  }

  Widget _sideRow(TextEditingController field, String label, Widget first) =>
      Row(
        children: [
          first,
          IconButton(
            icon: const Icon(Icons.remove),
            tooltip: texts.oneLess(label),
            onPressed: () => _add(field, -1),
          ),
          SizedBox(
            width: 24 + MediaQuery.textScalerOf(context).scale(44),
            child: Semantics(
              label: label,
              child: TextField(
                controller: field,
                textAlign: TextAlign.center,
                // Some keyboards for numbers have no minus otherwise.
                keyboardType: const TextInputType.numberWithOptions(
                  signed: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^-?\d{0,4}')),
                ],
                decoration: const InputDecoration(isDense: true),
                onTap: () => field.selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: field.text.length,
                ),
                onChanged: (_) => setState(_read),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: texts.oneMore(label),
            onPressed: () => _add(field, 1),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final lost = _lost;
    final losing = lost == null || lost.isUsed;
    return AlertDialog(
      title: Text(texts.canvasSize),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            SizedBox(height: 130, child: _preview(colors)),
            if (lost != null)
              Text(texts.stitchesAndSize('$_size', _fabric.describe(_size))),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Icon(
                  losing ? Icons.warning_amber : Icons.check,
                  size: 20,
                  color: losing ? colors.error : colors.primary,
                ),
                Expanded(
                  child: Text(
                    lost == null
                        ? _limits
                        : lost.isUsed
                        ? texts.cutsOff(_describe(lost))
                        : texts.cutsNothing,
                    style: TextStyle(color: losing ? colors.error : null),
                  ),
                ),
              ],
            ),
            Text(texts.canvasSizeHow),
            Column(
              children: [
                _side(_left, texts.leftSide),
                _side(_right, texts.rightSide),
                _side(_top, texts.topSide),
                _side(_bottom, texts.bottomSide),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.crop),
                label: Text(texts.trimFabric),
                onPressed: switch (_trimmed) {
                  null => null,
                  final change => () => _trim(change),
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: _change.isNone || lost == null
              ? null
              : () => Navigator.pop(context, _change),
          style: losing && lost != null
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          child: Text(
            losing && lost != null ? texts.cutAndChange : texts.changeSize,
          ),
        ),
      ],
    );
  }

  Widget _preview(ColorScheme colors) => PictureLoader(
    session: widget.session,
    image: widget.image,
    builder: (_, picture) => CustomPaint(
      size: Size.infinite,
      painter: _SizePainter(
        picture,
        _details,
        _isPossible ? _change : const CanvasChange(),
        fabric: widget.image.pattern!.fabricColor,
        colors: colors,
      ),
    ),
  );
}

/// The pattern with its new edges. What is cut off fades.
class _SizePainter extends CustomPainter {
  const _SizePainter(
    this.picture,
    this.details,
    this.change, {
    required this.fabric,
    required this.colors,
  });

  final ui.Image picture;
  final DetailPainter? details;
  final CanvasChange change;
  final Rgb fabric;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    // One unit is one square, from the corner of the pattern as it is.
    final old =
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble());
    final after = Rect.fromLTRB(
      -change.left.toDouble(),
      -change.top.toDouble(),
      old.right + change.right,
      old.bottom + change.bottom,
    );
    final all = old.expandToInclude(after);
    final scale = min(
      (size.width - 4) / all.width,
      (size.height - 4) / all.height,
    );
    final corner = size.center(Offset.zero) - all.center * scale;
    Rect shown(Rect squares) => Rect.fromPoints(
      corner + squares.topLeft * scale,
      corner + squares.bottomRight * scale,
    );

    void pattern() {
      canvas.drawImageRect(
        picture,
        old,
        shown(old),
        Paint()
          ..filterQuality = scale < 1
              ? FilterQuality.medium
              : FilterQuality.none,
      );
      if (details case final details?) {
        canvas
          ..save()
          ..translate(corner.dx, corner.dy)
          ..scale(scale);
        details.paint(canvas, old, scale);
        canvas.restore();
      }
    }

    if (after.expandToInclude(old) != after) {
      canvas.saveLayer(
        shown(old),
        Paint()..color = const Color.fromRGBO(0, 0, 0, 0.3),
      );
      pattern();
      canvas.restore();
    }
    canvas
      ..drawRect(
        shown(after),
        Paint()..color = Color(0xff000000 | fabric.value),
      )
      ..save()
      ..clipRect(shown(after));
    pattern();
    canvas
      ..restore()
      ..drawRect(
        shown(after),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.primary,
      );
    if (after != old) {
      // Where the edges were.
      canvas.drawRect(
        shown(old),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = colors.outline,
      );
    }
  }

  @override
  bool shouldRepaint(_SizePainter old) =>
      old.picture != picture || old.change != change || old.colors != colors;
}
