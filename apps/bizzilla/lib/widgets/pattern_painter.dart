import 'dart:math';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/highlight.dart';
import '../project/stitch_kind.dart' show offsetOf, ornamentSymbolRadius;
import 'color_names.dart';
import 'detail_painter.dart';
import 'symbols.dart';

/// Draws the symbols of a chart. One unit of the canvas is one square.
///
/// It lays out the text for blocks of squares, and keeps the last ones, so
/// that moving around stays smooth.
class PatternPainter {
  Chart? _chart;
  bool _onColors = false;
  Highlight? _highlight;
  List<StitchSymbol> _symbols = const [];
  final _blocks = <int, ui.Paragraph>{};

  /// Single symbols, for all but full stitches: by number, and their colour.
  final _single = <(int, Color), ui.Paragraph>{};
  DetailPainter? _details;

  static const _side = 32;

  /// Text this small isn't reliable, so it's drawn larger and scaled down.
  static const _fontSize = 20.0;

  /// The smallest size on screen at which symbols can be told apart.
  static const smallestScale = 8.0;

  /// Backstitches, knots and beads are left out, because they go over the
  /// grid. See [paintOrnaments].
  ///
  /// With [onColors], the symbols go over the chart's colours. Otherwise they
  /// are on white, with [selected] marked. With [highlight], the symbols of
  /// other colours fade.
  void paint(
    Canvas canvas,
    Rect visible,
    Chart chart, {
    required bool onColors,
    int? selected,
    required Color mark,
    Highlight? highlight,
  }) {
    if (visible.isEmpty) return;
    if (!identical(chart, _chart) ||
        onColors != _onColors ||
        highlight != _highlight) {
      _chart = chart;
      _onColors = onColors;
      _highlight = highlight;
      _symbols = symbolsOf(chart);
      _details = DetailPainter.ofChart(chart, highlight);
      _dispose();
    }
    if (!onColors) {
      canvas.drawRect(visible, Paint()..color = Colors.white);
      if (selected != null) _mark(canvas, visible, chart, selected, mark);
    }
    final columns = (chart.width / _side).ceil();
    final lastX = ((visible.right / _side).ceil()).clamp(0, columns);
    final lastY = ((visible.bottom / _side).ceil()).clamp(
      0,
      (chart.height / _side).ceil(),
    );
    for (var y = visible.top ~/ _side; y < lastY; y++) {
      for (var x = visible.left ~/ _side; x < lastX; x++) {
        final key = y * columns + x;
        final block = _blocks.remove(key) ?? _layOut(chart, x, y);
        _blocks[key] = block;
        canvas
          ..save()
          ..translate((x * _side).toDouble(), (y * _side).toDouble())
          ..scale(1 / _fontSize)
          ..drawParagraph(block, Offset.zero)
          ..restore();
      }
    }
    while (_blocks.length > 300) {
      _blocks.remove(_blocks.keys.first)!.dispose();
    }
    _paintParts(canvas, visible, onColors ? null : (selected, mark));
  }

  /// Without [marking], they are filled with their colours. Otherwise only the
  /// selected colour is marked.
  void _paintParts(Canvas canvas, Rect visible, (int?, Color)? marking) {
    final details = _details!;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.03
      ..color = Colors.black54;
    details.eachSquare(visible, (x, y, quarters) {
      for (final shape in shapesOf(quarters)) {
        final color = details.colorOf(shape.color);
        final fill = marking == null
            ? colorOnScreen(color)
            : marking.$1 == shape.color
            ? marking.$2
            : Colors.white;
        final path = pathOf(shape, x, y);
        canvas
          ..drawPath(path, Paint()..color = fill)
          ..drawPath(path, edge);
        final (dx, dy) = shape.center;
        _paintSymbol(
          canvas,
          Offset(x + dx, y + dy),
          shape.symbolSize,
          shape.color,
        );
      }
    });
  }

  /// French knots and beads with the symbol of their colour, for after the
  /// backstitches. [paint] has to come first.
  void paintOrnaments(
    Canvas canvas,
    Rect visible, {
    int? selected,
    required Color mark,
  }) => _details!.eachOrnament(visible, (place, ornament) {
    final color = ornament.color;
    final middle = offsetOf(place);
    final ink = _inkOf(color);
    final isBead = ornament.kind == OrnamentKind.bead;
    canvas.drawCircle(
      middle,
      ornamentSymbolRadius,
      Paint()
        ..color = _onColors
            ? colorOnScreen(_details!.colorOf(color))
            : selected == color
            ? mark
            : Colors.white,
    );
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink
      ..strokeWidth = 0.05;
    canvas.drawCircle(middle, ornamentSymbolRadius, edge);
    if (isBead) canvas.drawCircle(middle, ornamentSymbolRadius - 0.1, edge);
    _paintSymbol(canvas, middle, isBead ? 0.38 : 0.44, color);
  });

  /// The symbol of a colour around [middle], in [size] compared to a full
  /// stitch.
  void _paintSymbol(Canvas canvas, Offset middle, double size, int color) {
    final ink = _inkOf(color);
    final symbol = _single[(color, ink)] ??= _layOutText(
      _symbols[color - 1].character,
      ink,
    );
    canvas
      ..save()
      ..translate(middle.dx - size / 2, middle.dy - size / 2)
      ..scale(size / _fontSize)
      ..drawParagraph(symbol, Offset.zero)
      ..restore();
  }

  /// The colour of a symbol.
  Color _inkOf(int cell) {
    final highlight = _highlight;
    if (highlight != null && cell != highlight.color) {
      return _onColors && highlight.onDark
          ? const Color(0xff707070)
          : const Color(0xffc0c0c0);
    }
    return _onColors &&
            Rgb.fromValue(_chart!.palette[cell - 1].color).intensity <= 380
        ? Colors.white
        : Colors.black;
  }

  ui.Paragraph _layOutText(String text, Color color) {
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              fontFamily: symbolFont,
              fontSize: _fontSize,
              height: 1,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              fontFamily: symbolFont,
              fontSize: _fontSize,
              height: 1,
              color: color,
            ),
          )
          ..addText(text);
    return builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
  }

  void _mark(
    Canvas canvas,
    Rect visible,
    Chart chart,
    int selected,
    Color color,
  ) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final right = min(visible.right.ceil(), chart.width);
    final bottom = min(visible.bottom.ceil(), chart.height);
    for (var y = visible.top.floor(); y < bottom; y++) {
      for (var x = visible.left.floor(); x < right; x++) {
        if (chart.cells[y * chart.width + x] == selected) {
          canvas.drawRect(
            Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
            paint,
          );
        }
      }
    }
  }

  ui.Paragraph _layOut(Chart chart, int blockX, int blockY) {
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(fontFamily: symbolFont, fontSize: _fontSize, height: 1),
    );
    final left = blockX * _side;
    final right = min(left + _side, chart.width);
    final bottom = min((blockY + 1) * _side, chart.height);
    final text = StringBuffer();
    var ink = Colors.black;
    void write() {
      if (text.isEmpty) return;
      builder
        ..pushStyle(
          ui.TextStyle(
            fontFamily: symbolFont,
            fontSize: _fontSize,
            height: 1,
            color: ink,
          ),
        )
        ..addText('$text')
        ..pop();
      text.clear();
    }

    for (var y = blockY * _side; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        final cell = chart.cells[y * chart.width + x];
        // Any colour will do for a space.
        final next = cell == 0 ? ink : _inkOf(cell);
        if (next != ink) {
          write();
          ink = next;
        }
        text.write(cell == 0 ? ' ' : _symbols[cell - 1].character);
      }
      text.write('\n');
    }
    write();
    return builder.build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));
  }

  void _dispose() {
    for (final block in _blocks.values.followedBy(_single.values)) {
      block.dispose();
    }
    _blocks.clear();
    _single.clear();
  }

  void dispose() => _dispose();
}
