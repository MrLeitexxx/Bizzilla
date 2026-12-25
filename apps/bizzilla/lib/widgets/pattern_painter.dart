import 'dart:math';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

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
  List<StitchSymbol> _symbols = const [];
  final _blocks = <int, ui.Paragraph>{};

  /// Single symbols, for part stitches: by colour, and whether it's white.
  final _single = <(int, bool), ui.Paragraph>{};
  DetailPainter? _details;

  static const _side = 32;

  /// Text this small isn't reliable, so it's drawn larger and scaled down.
  static const _fontSize = 20.0;

  /// The smallest size on screen at which symbols can be told apart.
  static const smallestScale = 8.0;

  /// Backstitches are left out, because they go over the grid.
  ///
  /// With [onColors], the symbols go over the chart's colours. Otherwise they
  /// are on white, with [selected] marked.
  void paint(
    Canvas canvas,
    Rect visible,
    Chart chart, {
    required bool onColors,
    int? selected,
    required Color highlight,
  }) {
    if (visible.isEmpty) return;
    if (!identical(chart, _chart) || onColors != _onColors) {
      _chart = chart;
      _onColors = onColors;
      _symbols = symbolsOf(chart);
      _details = DetailPainter.ofChart(chart);
      _dispose();
    }
    if (!onColors) {
      canvas.drawRect(visible, Paint()..color = Colors.white);
      if (selected != null) _mark(canvas, visible, chart, selected, highlight);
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
    _paintParts(canvas, visible, onColors ? null : (selected, highlight));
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
        final isWhite = marking == null && color.intensity <= 380;
        final symbol = _single[(shape.color, isWhite)] ??= _layOutText(
          _symbols[shape.color - 1].character,
          isWhite ? Colors.white : Colors.black,
        );
        final (dx, dy) = shape.center;
        final size = shape.symbolSize;
        canvas
          ..save()
          ..translate(x + dx - size / 2, y + dy - size / 2)
          ..scale(size / _fontSize)
          ..drawParagraph(symbol, Offset.zero)
          ..restore();
      }
    });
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
    Color highlight,
  ) {
    final paint = Paint()
      ..color = highlight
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
    bool isWhite(int cell) =>
        _onColors &&
        cell > 0 &&
        Rgb.fromValue(chart.palette[cell - 1].color).intensity <= 380;
    final text = StringBuffer();
    var white = false;
    void write() {
      if (text.isEmpty) return;
      builder
        ..pushStyle(
          ui.TextStyle(
            fontFamily: symbolFont,
            fontSize: _fontSize,
            height: 1,
            color: white ? Colors.white : Colors.black,
          ),
        )
        ..addText('$text')
        ..pop();
      text.clear();
    }

    for (var y = blockY * _side; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        final cell = chart.cells[y * chart.width + x];
        if (isWhite(cell) != white) {
          write();
          white = !white;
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
