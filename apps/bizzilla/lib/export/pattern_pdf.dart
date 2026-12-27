import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:flutter/widgets.dart' show Matrix4;
import 'package:image/image.dart' as image;
import 'package:pdf/pdf.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/obj/font_descriptor.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/stitch_kind.dart'
    show backstitchWidth, ornamentRadius, ornamentSymbolRadius;
import '../project/stitched_size.dart' show formatNumber;
import 'pdf_options.dart';
import 'threads_in_use.dart';

/// The fonts to write into a PDF.
typedef PdfFonts = ({ByteData text, ByteData symbols});

/// Makes a PDF for paper and for apps such as Pattern Keeper.
///
/// Apps find the symbols because they are text, and the threads because each
/// is on one line under the headings Number and Name. See
/// `docs/FILE_FORMATS.md` before changing how it looks.
Future<Uint8List> makePdf(
  Chart chart,
  PdfOptions options,
  PdfFonts fonts, {
  RgbImage? photo,

  /// Such as `87.3 × 49.1 cm on fabric with 5.5 stitches per cm`.
  required String finishedSize,
  OnProgress? onProgress,
}) {
  final writer = _PdfWriter(chart, options, fonts)
    ..titlePage(options.includePhoto ? photo : null)
    ..picturePage(finishedSize)
    ..threadPages()
    ..backstitchPages()
    ..ornamentPages();
  if (writer.layout.hasMap) writer.mapPage();
  final parts = writer.layout.chartPages;
  for (final (i, part) in parts.indexed) {
    writer.chartPage(part);
    onProgress?.call(0.1 + 0.6 * (i + 1) / parts.length);
  }
  return writer.finish();
}

const _black = PdfColor(0, 0, 0);
const _grey = PdfColor(0.35, 0.35, 0.35);

class _PdfWriter {
  _PdfWriter(this.chart, this.options, PdfFonts fonts)
    : layout = PdfLayout(
        options,
        chart.width,
        chart.height,
        threadsInUse(chart).where((t) => t.count > 0).length,
        lineColorCount: chart.backstitches.values.toSet().length,
        ornamentCount: chart.ornaments.values.toSet().length,
      ) {
    _text = PdfTtfFont(_document, fonts.text);
    _symbolFont = PdfTtfFont(_document, fonts.symbols);
    _symbolFont.descriptor.inUse = false;
    _symbolFont.descriptor = _TallDescriptor(_symbolFont);
    PdfInfo(
      _document,
      title: options.title,
      author: options.patternBy.isEmpty ? null : options.patternBy,
      creator: 'Bizzilla',
    );
  }

  final Chart chart;
  final PdfOptions options;
  final PdfLayout layout;
  final _document = PdfDocument();
  late final PdfTtfFont _text, _symbolFont;
  late final List<ChartThreadInUse> _allThreads = threadsInUse(chart);

  /// Those of full and part stitches.
  late final List<ChartThreadInUse> _threads = [
    for (final thread in _allThreads)
      if (thread.count > 0) thread,
  ];
  late final List<StitchSymbol> _symbols = symbolsOf(chart);

  late PdfGraphics _page;
  int _pageNumber = 0;

  double get _width => layout.pageWidth;
  double get _height => layout.pageHeight;
  double get _areaWidth => _width - 2 * PdfLayout.margin;

  /// Starts a page. Positions in this class count down from the top, so use
  /// [_up] to turn them into the PDF's, which count up from the bottom.
  void _newPage([String details = '']) {
    _page = PdfPage(
      _document,
      pageFormat: PdfPageFormat(_width, _height),
    ).getGraphics();
    _pageNumber++;
    _write(
      [
        texts.pageOf(_pageNumber, layout.pageCount),
        details,
      ].where((part) => part.isNotEmpty).join(' · '),
      PdfLayout.margin,
      _height - PdfLayout.margin,
      size: 8,
      color: _grey,
    );
  }

  double _up(double y) => _height - y;

  /// Characters that the font doesn't have become question marks.
  String _printable(String text) => String.fromCharCodes([
    for (final rune in text.runes) _text.isRuneSupported(rune) ? rune : 0x3f,
  ]);

  double _widthOf(String text, double size) =>
      _text.stringMetrics(text).advanceWidth * size;

  /// Writes one line, with its foot at [y].
  void _write(
    String text,
    double x,
    double y, {
    double size = 10,
    PdfColor color = _black,
    double? maxWidth,
    double align = 0,
  }) {
    var line = _printable(text);
    if (maxWidth != null && _widthOf(line, size) > maxWidth) {
      while (line.isNotEmpty && _widthOf('$line…', size) > maxWidth) {
        line = String.fromCharCodes(line.runes.toList()..removeLast());
      }
      line = '$line…';
    }
    if (line.isEmpty) return;
    _page
      ..setFillColor(color)
      ..drawString(_text, size, line, x - _widthOf(line, size) * align, _up(y));
  }

  /// Splits [text] into lines that fit the page.
  List<String> _wrap(String text, double size) {
    final lines = <String>[];
    for (final paragraph in text.replaceAll('\r', '').split('\n')) {
      var line = '';
      for (var word in _printable(paragraph).split(' ')) {
        final longer = line.isEmpty ? word : '$line $word';
        if (_widthOf(longer, size) <= _areaWidth) {
          line = longer;
          continue;
        }
        if (line.isNotEmpty) lines.add(line);
        while (_widthOf(word, size) > _areaWidth) {
          var end = word.length;
          while (_widthOf(word.substring(0, end), size) > _areaWidth) {
            end--;
          }
          lines.add(word.substring(0, end));
          word = word.substring(end);
        }
        line = word;
      }
      lines.add(line);
    }
    return lines;
  }

  double _writeLines(
    List<String> lines,
    double y, {
    double size = 10,
    PdfColor color = _black,
  }) {
    for (final line in lines) {
      y += size * 1.35;
      _write(line, PdfLayout.margin, y, size: size, color: color);
    }
    return y;
  }

  /// Draws [picture] as large as fits between two heights.
  void _drawPicture(PdfImage picture, double top, double bottom) {
    final scale = min(
      _areaWidth / picture.width,
      (bottom - top) / picture.height,
    );
    final (width, height) = (picture.width * scale, picture.height * scale);
    _page.drawImage(
      picture,
      (_width - width) / 2,
      _up(top + height),
      width,
      height,
    );
  }

  void titlePage(RgbImage? photo) {
    _newPage();
    var y = _writeLines(
      _wrap(options.title, 24).take(4).toList(),
      PdfLayout.margin,
      size: 24,
    );
    y = _writeLines(
      [
        if (options.patternBy.isNotEmpty)
          ..._wrap(texts.patternBy(options.patternBy), 12).take(3),
        if (options.photoBy.isNotEmpty)
          ..._wrap(texts.photoBy(options.photoBy), 12).take(3),
      ],
      y + 6,
      size: 12,
    );
    final notes = options.notes.trim().isEmpty
        ? const <String>[]
        : _wrap(options.notes.trim(), 9).take(20).toList();
    final notesTop =
        _height - PdfLayout.margin - PdfLayout.footer - notes.length * 9 * 1.35;
    if (photo != null) {
      _drawPicture(
        PdfImage.jpeg(_document, image: _jpeg(photo)),
        y + 20,
        notesTop - 12,
      );
    }
    _writeLines(notes, notesTop, size: 9, color: _grey);
  }

  void picturePage(String finishedSize) {
    _newPage();
    _write(texts.finishedPicture, PdfLayout.margin, 54, size: 16);
    final count = _threads.fold(0, (sum, thread) => sum + thread.count);
    final lines = [
      texts.squaresAndStitches(
        chart.width,
        chart.height,
        texts.stitchCount(count),
      ),
      texts.colorCount(_allThreads.length),
      finishedSize,
    ].expand((line) => _wrap(line, 11)).toList();
    final top = _writeLines(lines, 60, size: 11);
    _drawPicture(
      _chartPicture(),
      top + 14,
      _height - PdfLayout.margin - PdfLayout.footer,
    );
  }

  /// The chart in colour. There are no grid lines, since apps could take it
  /// for the chart itself.
  PdfImage _chartPicture() {
    // Some viewers blur enlarged pictures, so make the squares larger here.
    final scale = (1200 ~/ max(chart.width, chart.height)).clamp(1, 8);
    final (width, height) = (chart.width * scale, chart.height * scale);
    final colors = [
      chart.fabric.color,
      for (final color in chart.palette) color.color,
    ];
    final bytes = Uint8List(width * height * 3);
    var at = 0;
    for (var y = 0; y < height; y++) {
      final row = y ~/ scale * chart.width;
      for (var x = 0; x < width; x++) {
        final color = colors[chart.cells[row + x ~/ scale]];
        bytes[at++] = color >> 16;
        bytes[at++] = color >> 8;
        bytes[at++] = color;
      }
    }
    _paintDetails(bytes, width, height, scale);
    return PdfImage(
      _document,
      image: bytes,
      width: width,
      height: height,
      alpha: false,
    );
  }

  /// Adds everything but full stitches to a picture in which each square is
  /// [scale] pixels wide.
  void _paintDetails(Uint8List bytes, int width, int height, int scale) {
    void dot(int x, int y, int color) {
      if (x < 0 || y < 0 || x >= width || y >= height) return;
      final at = (y * width + x) * 3;
      bytes[at] = color >> 16;
      bytes[at + 1] = color >> 8;
      bytes[at + 2] = color;
    }

    chart.partStitches.forEach((cell, quarters) {
      final (left, top) = (
        cell % chart.width * scale,
        cell ~/ chart.width * scale,
      );
      for (final shape in shapesOf(quarters)) {
        for (var y = 0; y < scale; y++) {
          for (var x = 0; x < scale; x++) {
            final point = ((x + 0.5) / scale, (y + 0.5) / scale);
            if (shape.contains(point)) {
              dot(left + x, top + y, chart.palette[shape.color - 1].color);
            }
          }
        }
      }
    });
    final radius = max(1, (scale * backstitchWidth).round()) / 2;
    chart.backstitches.forEach((line, color) {
      final steps = max(1, (line.length * scale * 2).ceil());
      for (var i = 0; i <= steps; i++) {
        final x = (line.x1 + (line.x2 - line.x1) * i / steps) * scale;
        final y = (line.y1 + (line.y2 - line.y1) * i / steps) * scale;
        for (var py = (y - radius).round(); py < (y + radius).round(); py++) {
          for (var px = (x - radius).round(); px < (x + radius).round(); px++) {
            dot(px, py, chart.palette[color - 1].color);
          }
        }
      }
    });
    chart.ornaments.forEach((point, ornament) {
      final color = chart.palette[ornament.color - 1].color;
      final edge = Rgb.fromValue(color).intensity > 300 ? 0x404040 : 0xc0c0c0;
      void disc(double radius, int color) {
        final (x, y) = (point.x * scale, point.y * scale);
        for (var py = (y - radius).floor(); py < y + radius; py++) {
          for (var px = (x - radius).floor(); px < x + radius; px++) {
            final (dx, dy) = (px + 0.5 - x, py + 0.5 - y);
            if (dx * dx + dy * dy <= radius * radius) dot(px, py, color);
          }
        }
      }

      final radius = max(1.0, scale * ornamentRadius);
      if (scale >= 4) disc(radius + 1, edge);
      disc(radius, color);
      if (scale >= 4 && ornament.kind == OrnamentKind.bead) disc(0.9, edge);
    });
  }

  void threadPages() {
    const left = PdfLayout.margin;
    final right = _width - PdfLayout.margin;
    const symbolSize = 10.0, numberLeft = left + 80;
    // The numbers of a blend need more room than those of one thread.
    final widest = _threads.fold(
      0.0,
      (widest, thread) => max(widest, _widthOf(numberInPdf(thread), 9)),
    );
    final nameLeft = left + (widest + 85).clamp(180.0, 280.0);
    for (var page = 0; page < layout.threadPages; page++) {
      _newPage();
      _write(
        page == 0 ? texts.threads : texts.threadsContinued,
        left,
        PdfLayout.margin + 12,
        size: 14,
      );
      const heading = PdfLayout.margin + PdfLayout.threadTop - 6;
      _write('Symbol', left, heading, size: 9);
      _write('Number', numberLeft, heading, size: 9);
      _write('Name', nameLeft, heading, size: 9);
      _write('Count', right, heading, size: 9, align: 1);
      _line(left, heading + 4, right, heading + 4, 0.8, _black);
      final first = page * layout.threadsPerPage;
      for (final (i, thread)
          in _threads.skip(first).take(layout.threadsPerPage).indexed) {
        final foot =
            PdfLayout.margin +
            PdfLayout.threadTop +
            (i + 1) * PdfLayout.threadRow -
            1;
        _page
          ..setFillColor(_black)
          ..drawString(
            _symbolFont,
            symbolSize,
            _symbols[thread.cell - 1].character,
            left + 6,
            _up(foot + 1.5),
          )
          ..setFillColor(_pdfColor(thread.color))
          ..setStrokeColor(_grey)
          ..setLineWidth(0.4)
          ..drawRect(left + 40, _up(foot + 1), 26, 9.5)
          ..fillAndStrokePath();
        _write(
          numberInPdf(thread),
          numberLeft,
          foot,
          size: 9,
          maxWidth: nameLeft - numberLeft - 5,
        );
        _write(
          thread.name,
          nameLeft,
          foot,
          size: 9,
          maxWidth: right - nameLeft - 60,
        );
        _write('${thread.count}', right, foot, size: 9, align: 1);
      }
    }
  }

  /// A list of its own, so that apps don't mistake these for more colours of
  /// full stitches.
  void backstitchPages() {
    const left = PdfLayout.margin;
    final right = _width - PdfLayout.margin;
    final threads = [
      for (final thread in _allThreads)
        if (thread.use.lines > 0) thread,
    ];
    for (var page = 0; page < layout.backstitchPages; page++) {
      _newPage();
      _write(texts.backstitch, left, PdfLayout.margin + 12, size: 14);
      const heading = PdfLayout.margin + PdfLayout.threadTop - 6;
      _write(texts.thread, left + 80, heading, size: 9);
      _write(texts.length, right, heading, size: 9, align: 1);
      _line(left, heading + 4, right, heading + 4, 0.8, _black);
      final first = page * layout.threadsPerPage;
      for (final (i, thread)
          in threads.skip(first).take(layout.threadsPerPage).indexed) {
        final foot =
            PdfLayout.margin +
            PdfLayout.threadTop +
            (i + 1) * PdfLayout.threadRow -
            1;
        _backstitch(thread.color, 3, [(left, foot - 3, left + 66, foot - 3)]);
        _write(
          '$thread',
          left + 80,
          foot,
          size: 9,
          maxWidth: right - left - 170,
        );
        _write(
          texts.squares(thread.use.length.ceil()),
          right,
          foot,
          size: 9,
          align: 1,
        );
      }
    }
  }

  /// French knots and beads, also in a list of their own.
  void ornamentPages() {
    const left = PdfLayout.margin;
    final right = _width - PdfLayout.margin;
    final counts = <Ornament, int>{};
    for (final ornament in chart.ornaments.values) {
      counts.update(ornament, (count) => count + 1, ifAbsent: () => 1);
    }
    final rows = [
      for (final kind in OrnamentKind.values)
        for (final thread in _allThreads)
          for (final MapEntry(key: ornament, value: count) in counts.entries)
            if (ornament.kind == kind && ornament.color == thread.cell)
              (ornament, thread, count),
    ];
    for (var page = 0; page < layout.ornamentPages; page++) {
      _newPage();
      _write(texts.knotsAndBeads, left, PdfLayout.margin + 12, size: 14);
      const heading = PdfLayout.margin + PdfLayout.threadTop - 6;
      _write(texts.threadOrBeadColor, left + 180, heading, size: 9);
      _write(texts.howMany, right, heading, size: 9, align: 1);
      _line(left, heading + 4, right, heading + 4, 0.8, _black);
      final first = page * layout.threadsPerPage;
      for (final (i, (ornament, thread, count))
          in rows.skip(first).take(layout.threadsPerPage).indexed) {
        final foot =
            PdfLayout.margin +
            PdfLayout.threadTop +
            (i + 1) * PdfLayout.threadRow -
            1;
        _ornament(ornament, left + 11, foot - 3, 15);
        _page
          ..setFillColor(_pdfColor(thread.color))
          ..setStrokeColor(_grey)
          ..setLineWidth(0.4)
          ..drawRect(left + 40, _up(foot + 1), 26, 9.5)
          ..fillAndStrokePath();
        _write(
          switch (ornament) {
            Ornament(kind: OrnamentKind.knot) => texts.frenchKnot,
            Ornament(size: final size?) =>
              '${texts.bead}, ${formatNumber(size.toDouble())} mm',
            _ => texts.bead,
          },
          left + 80,
          foot,
          size: 9,
          maxWidth: 95,
        );
        _write(
          '$thread',
          left + 180,
          foot,
          size: 9,
          maxWidth: right - left - 240,
        );
        _write('$count', right, foot, size: 9, align: 1);
      }
    }
  }

  /// Draws a French knot, or a bead with a double edge, as on a chart with
  /// squares of [square] points. The symbol is a drawing instead of text, so
  /// that apps don't take it for a full stitch.
  void _ornament(Ornament ornament, double x, double y, double square) {
    final color = chart.palette[ornament.color - 1].color;
    final behind = options.coloring == ChartColoring.behind;
    final ink = !behind || Rgb.fromValue(color).intensity > 380
        ? _black
        : const PdfColor(1, 1, 1);
    // Light edges would be hard to see on paper.
    final edge = options.coloring != ChartColoring.border
        ? ink
        : Rgb.fromValue(color).intensity > 600
        ? _grey
        : _pdfColor(color);
    final radius = square * ornamentSymbolRadius;
    final isBead = ornament.kind == OrnamentKind.bead;
    _page
      ..setFillColor(behind ? _pdfColor(color) : const PdfColor(1, 1, 1))
      ..setStrokeColor(edge)
      ..setLineWidth(square * 0.05)
      ..drawEllipse(x, _up(y), radius, radius)
      ..fillAndStrokePath();
    if (isBead) {
      final inner = radius - square * 0.1;
      _page
        ..drawEllipse(x, _up(y), inner, inner)
        ..strokePath();
    }
    // Symbols are ten units wide and count down from the top.
    final size = square * (isBead ? 0.38 : 0.44);
    _page
      ..saveContext()
      ..setTransform(
        Matrix4.identity()
          ..translateByDouble(x - size / 2, _up(y - size / 2), 0, 1)
          ..scaleByDouble(size / 10, -size / 10, 1, 1),
      )
      ..setFillColor(ink)
      ..drawShape(_symbols[ornament.color - 1].path)
      ..fillPath()
      ..restoreContext();
  }

  void _ornaments(ChartPart part, double left, double top) {
    final square = layout.square;
    chart.ornaments.forEach((point, ornament) {
      final (x, y) = (point.x - part.left, point.y - part.top);
      // Those between two pages are on both.
      if (x < 0 || y < 0 || x > part.columns || y > part.rows) return;
      _ornament(ornament, left + x * square, top + y * square, square);
    });
  }

  /// Draws lines in [color], with dark edges if it's hard to see on paper.
  void _backstitch(
    int color,
    double width,
    List<(double, double, double, double)> lines,
  ) {
    _page.setLineCap(PdfLineCap.round);
    void draw(PdfColor color, double width) {
      _page
        ..setStrokeColor(color)
        ..setLineWidth(width);
      for (final (x1, y1, x2, y2) in lines) {
        _page.drawLine(x1, _up(y1), x2, _up(y2));
      }
      _page.strokePath();
    }

    if (Rgb.fromValue(color).intensity > 600) draw(_grey, width + 0.8);
    draw(_pdfColor(color), width);
    _page.setLineCap(PdfLineCap.butt);
  }

  /// Shows which page has which part. Boxes only, for the same reason that the
  /// picture has no grid.
  void mapPage() {
    _newPage();
    _write(texts.pages, PdfLayout.margin, 54, size: 16);
    const top = 70.0;
    final scale = min(
      _areaWidth / chart.width,
      (_height - top - PdfLayout.margin - PdfLayout.footer) / chart.height,
    );
    final left = (_width - chart.width * scale) / 2;
    for (final (i, part) in layout.chartPages.indexed) {
      final (width, height) = (part.columns * scale, part.rows * scale);
      final (x, y) = (left + part.left * scale, top + part.top * scale);
      _page
        ..setStrokeColor(_grey)
        ..setLineWidth(0.6)
        ..drawRect(x, _up(y + height), width, height)
        ..strokePath();
      final number = '${layout.firstPages + i + 1}';
      final size = min(
        24.0,
        min(height * 0.6, width * 0.8 / _widthOf(number, 1)),
      );
      _write(
        number,
        x + width / 2,
        y + height / 2 + size * 0.36,
        size: size,
        align: 0.5,
      );
    }
  }

  void chartPage(ChartPart part) {
    final (firstColumn, firstRow) = (part.left + 1, part.top + 1);
    final (lastColumn, lastRow) = (
      part.left + part.columns,
      part.top + part.rows,
    );
    _newPage(texts.partOfChart(firstColumn, lastColumn, firstRow, lastRow));
    final square = layout.square;
    const left = PdfLayout.margin + PdfLayout.chartLeft;
    const top = PdfLayout.margin + PdfLayout.chartTop;
    final (width, height) = (part.columns * square, part.rows * square);
    _write(
      options.title,
      PdfLayout.margin,
      PdfLayout.margin + 8,
      size: 9,
      color: _grey,
      maxWidth: _areaWidth,
    );

    if (options.coloring == ChartColoring.behind) {
      _eachColor(part, (cell, squares) {
        _page.setFillColor(_pdfColor(chart.palette[cell - 1].color));
        for (final (x, y, count) in _runs(squares, part.columns)) {
          _page.drawRect(
            left + x * square,
            _up(top + (y + 1) * square),
            count * square,
            square,
          );
        }
        _page.fillPath();
      });
    }

    _lines(part, left, top);

    if (options.coloring == ChartColoring.border) {
      final thickness = square * 0.12;
      _page.setLineWidth(thickness);
      _eachColor(part, (cell, squares) {
        _page.setStrokeColor(_pdfColor(chart.palette[cell - 1].color));
        for (final at in squares) {
          final (x, y) = (at % part.columns, at ~/ part.columns);
          _page.drawRect(
            left + x * square + thickness / 2 + 0.2,
            _up(top + (y + 1) * square) + thickness / 2 + 0.2,
            square - thickness - 0.4,
            square - thickness - 0.4,
          );
        }
        _page.strokePath();
      });
    }

    for (var y = 0; y < part.rows; y++) {
      _symbolRow(part, y, left, _up(top + (y + 1) * square));
    }
    _parts(part, left, top);
    _backstitches(part, left, top);
    _ornaments(part, left, top);
    _middleMarks(part, left, top, width, height);
  }

  /// Part stitches, each with a small symbol in its own part of the square.
  void _parts(ChartPart part, double left, double top) {
    final square = layout.square;
    final behind = options.coloring == ChartColoring.behind;
    for (final MapEntry(key: cell, value: quarters)
        in chart.partStitches.entries) {
      final (x, y) = (
        cell % chart.width - part.left,
        cell ~/ chart.width - part.top,
      );
      if (x < 0 || y < 0 || x >= part.columns || y >= part.rows) continue;
      for (final shape in shapesOf(quarters)) {
        final color = chart.palette[shape.color - 1].color;
        for (final (i, (dx, dy)) in shape.outline.indexed) {
          final (px, py) = (left + (x + dx) * square, top + (y + dy) * square);
          i == 0 ? _page.moveTo(px, _up(py)) : _page.lineTo(px, _up(py));
        }
        _page
          ..setFillColor(behind ? _pdfColor(color) : const PdfColor(1, 1, 1))
          ..setStrokeColor(
            options.coloring == ChartColoring.border ? _pdfColor(color) : _grey,
          )
          ..setLineWidth(options.coloring == ChartColoring.border ? 0.8 : 0.4)
          ..closePath()
          ..fillAndStrokePath();
        final size = square * shape.symbolSize;
        final (dx, dy) = shape.center;
        final light = !behind || Rgb.fromValue(color).intensity > 380;
        _page
          ..setFillColor(light ? _black : const PdfColor(1, 1, 1))
          ..drawString(
            _symbolFont,
            size,
            _symbols[shape.color - 1].character,
            left + (x + dx) * square - size / 2,
            _up(top + (y + dy) * square + size / 2),
          );
      }
    }
  }

  void _backstitches(ChartPart part, double left, double top) {
    final square = layout.square;
    final lines = <int, List<(double, double, double, double)>>{};
    chart.backstitches.forEach((line, color) {
      final (x1, y1) = (line.x1 - part.left, line.y1 - part.top);
      final (x2, y2) = (line.x2 - part.left, line.y2 - part.top);
      if (max(x1, x2) < 0 ||
          min(x1, x2) > part.columns ||
          // The first end is never lower than the other.
          y2 < 0 ||
          y1 > part.rows) {
        return;
      }
      (lines[color] ??= []).add((
        left + x1 * square,
        top + y1 * square,
        left + x2 * square,
        top + y2 * square,
      ));
    });
    if (lines.isEmpty) return;
    // Long lines may go on to another page.
    final edge = square * 0.2;
    _page
      ..saveContext()
      ..drawRect(
        left - edge,
        _up(top + part.rows * square + edge),
        part.columns * square + 2 * edge,
        part.rows * square + 2 * edge,
      )
      ..clipPath();
    lines.forEach((color, lines) {
      _backstitch(
        chart.palette[color - 1].color,
        max(1.5, square * backstitchWidth),
        lines,
      );
    });
    _page.restoreContext();
  }

  /// Writes the symbols of one row as text.
  void _symbolRow(ChartPart part, int y, double left, double foot) {
    final square = layout.square;
    final start = (part.top + y) * chart.width + part.left;
    final behind = options.coloring == ChartColoring.behind;
    bool isLight(int cell) =>
        !behind || Rgb.fromValue(chart.palette[cell - 1].color).intensity > 380;
    // Symbols in the same colour go into one string.
    var from = 0;
    while (from < part.columns) {
      if (chart.cells[start + from] == 0) {
        from++;
        continue;
      }
      final light = isLight(chart.cells[start + from]);
      final row = StringBuffer();
      var end = from;
      for (var x = from; x < part.columns; x++) {
        final cell = chart.cells[start + x];
        if (cell == 0) {
          row.write(' ');
          continue;
        }
        if (isLight(cell) != light) break;
        row.write(_symbols[cell - 1].character);
        end = x + 1;
      }
      // Spaces at the end say nothing. Every symbol is one unit long.
      _page
        ..setFillColor(light ? _black : const PdfColor(1, 1, 1))
        ..drawString(
          _symbolFont,
          square,
          row.toString().substring(0, end - from),
          left + from * square,
          foot,
        );
      from = end;
    }
  }

  void _line(
    double x1,
    double y1,
    double x2,
    double y2,
    double width,
    PdfColor color,
  ) => _page
    ..setStrokeColor(color)
    ..setLineWidth(width)
    ..drawLine(x1, _up(y1), x2, _up(y2))
    ..strokePath();

  /// Draws the thin lines, then the thick ones with their numbers.
  void _lines(ChartPart part, double left, double top) {
    final square = layout.square;
    final (width, height) = (part.columns * square, part.rows * square);
    final every = options.boldEvery;
    // Leave out numbers that would touch.
    final step = every * max(1, (16 / (every * square)).ceil());
    bool isThick(int line, int size) => line % every == 0 || line == size;
    for (final thick in [false, true]) {
      final (thickness, color) = thick ? (1.0, _black) : (0.3, _grey);
      _page
        ..setStrokeColor(color)
        ..setLineWidth(thickness);
      for (var i = 0; i <= part.columns; i++) {
        if (isThick(part.left + i, chart.width) != thick) continue;
        final x = left + i * square;
        _page.drawLine(x, _up(top), x, _up(top + height));
      }
      for (var i = 0; i <= part.rows; i++) {
        if (isThick(part.top + i, chart.height) != thick) continue;
        final y = _up(top + i * square);
        _page.drawLine(left, y, left + width, y);
      }
      _page.strokePath();
    }
    for (var i = 1; i <= part.columns; i++) {
      final column = part.left + i;
      if (column % step != 0) continue;
      _write('$column', left + i * square, top - 7, size: 6.5, align: 0.5);
    }
    for (var i = 1; i <= part.rows; i++) {
      final row = part.top + i;
      if (row % step != 0) continue;
      _write('$row', left - 7, top + i * square + 2.3, size: 6.5, align: 1);
    }
  }

  /// Small arrows at the middle of the chart, where many people start.
  void _middleMarks(
    ChartPart part,
    double left,
    double top,
    double width,
    double height,
  ) {
    _page.setFillColor(_black);
    final x = chart.width / 2 - part.left;
    if (x >= 0 && x < part.columns) {
      final at = left + x * layout.square;
      _page
        ..moveTo(at - 3, _up(top - 5))
        ..lineTo(at + 3, _up(top - 5))
        ..lineTo(at, _up(top - 1))
        ..fillPath();
    }
    final y = chart.height / 2 - part.top;
    if (y >= 0 && y < part.rows) {
      final at = top + y * layout.square;
      _page
        ..moveTo(left - 5, _up(at - 3))
        ..lineTo(left - 5, _up(at + 3))
        ..lineTo(left - 1, _up(at))
        ..fillPath();
    }
  }

  /// Calls [draw] for each colour of this page with its squares, counted
  /// along the rows of the page.
  void _eachColor(
    ChartPart part,
    void Function(int cell, List<int> squares) draw,
  ) {
    final squares = <int, List<int>>{};
    for (var y = 0; y < part.rows; y++) {
      for (var x = 0; x < part.columns; x++) {
        final cell = chart.cells[(part.top + y) * chart.width + part.left + x];
        if (cell > 0) (squares[cell] ??= []).add(y * part.columns + x);
      }
    }
    squares.forEach(draw);
  }

  /// Joins squares that are next to each other: where they start, and how many.
  Iterable<(int, int, int)> _runs(List<int> squares, int columns) sync* {
    var i = 0;
    while (i < squares.length) {
      final first = squares[i];
      var count = 1;
      while (i + count < squares.length &&
          squares[i + count] == first + count &&
          (first + count) % columns != 0) {
        count++;
      }
      yield (first % columns, first ~/ columns, count);
      i += count;
    }
  }

  Future<Uint8List> finish() async {
    // Not `save`, which would start yet another background task.
    final out = PdfStream();
    await _document.write(out);
    return out.output();
  }
}

PdfColor _pdfColor(int color) => PdfColor.fromInt(0xff000000 | color);

/// The photo, small enough for a page. It's written anew, so it holds nothing
/// about where and when it was taken.
Uint8List _jpeg(RgbImage photo) {
  const longest = 1600;
  final scale = min(1, longest / max(photo.width, photo.height));
  var picture = image.Image(width: photo.width, height: photo.height);
  for (var i = 0; i < photo.pixelCount; i++) {
    final color = photo[i];
    picture.setPixelRgb(
      i % photo.width,
      i ~/ photo.width,
      color.r,
      color.g,
      color.b,
    );
  }
  if (scale < 1) {
    picture = image.copyResize(
      picture,
      width: max(1, (photo.width * scale).round()),
      height: max(1, (photo.height * scale).round()),
      interpolation: image.Interpolation.average,
    );
  }
  return image.encodeJpg(picture, quality: 88);
}

/// Pattern Keeper reads only the first number of a blend, which would hide the
/// other thread. Written like this, it asks for both instead.
String numberInPdf(ChartThreadInUse thread) {
  if (thread.threadCount < 2) return thread.number;
  final [first, ...others] = thread.number.split(' + ');
  final brand = first.substring(0, first.lastIndexOf(' ') + 1);
  return 'Blend ${[first, for (final other in others) other.startsWith(brand) ? other.substring(brand.length) : other].join(' + ')}';
}

/// Says that symbols are as tall as the font. The package always writes 0.01,
/// so Pattern Keeper showed only the lower half of each in its thread list.
class _TallDescriptor extends PdfFontDescriptor {
  _TallDescriptor(PdfTtfFont font) : super(font, font.file);

  @override
  void prepare() {
    super.prepare();
    params['/CapHeight'] = params['/Ascent']!;
  }
}
