import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show TooLargeException;
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/session.dart';
import 'device_fonts.dart';

/// Writes [text] with [font] in full stitches of [color], with every line in
/// the middle. Capitals are [height] stitches tall. A positive [thickness], up
/// to 4, also stitches squares that a letter covers for less than half, and a
/// negative one leaves out more.
///
/// Returns null if there is nothing to stitch. Throws a [TooLargeException] if
/// no pattern has room for it.
Future<Piece?> writeWithFont(
  String text,
  LoadedFont font,
  StitchColor color, {
  required int height,
  int thickness = 0,
}) async {
  final limit = 0.5 - 0.1 * thickness;
  final lines = <_Line>[];
  for (final line in text.split('\n')) {
    lines.add(await _Line.write(line, font, height));
  }
  final widest = lines.map((line) => line.columns).reduce(max);
  final rows = lines.fold(0, (sum, line) => sum + line.pitch) + lines.last.rows;
  final stitches = List<StitchColor?>.filled(widest * rows, null);
  var top = 0;
  for (final line in lines) {
    final left = (widest - line.columns) ~/ 2;
    for (var y = 0; y < line.rows; y++) {
      for (var x = 0; x < line.columns; x++) {
        if (line.covered[y * line.columns + x] > limit) {
          stitches[(top + y) * widest + left + x] = color;
        }
      }
    }
    top += line.pitch;
  }
  return widest == 0 ? null : Piece(widest, rows, stitches).trimmed();
}

/// How tall a capital is, as a part of the font size. Many fonts don't say it
/// themselves, or not correctly.
Future<double> measureCapitals(String family) async {
  const size = 400, sides = 2 * size;
  final painter = TextPainter(
    text: TextSpan(
      text: 'H',
      style: TextStyle(
        fontFamily: family,
        fontSize: size.toDouble(),
        color: const Color(0xff000000),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), const Offset(size / 4, size / 4));
  painter.dispose();
  final drawing = recorder.endRecording();
  final picture = await drawing.toImage(sides, sides);
  drawing.dispose();
  final rgba = (await picture.toByteData())!;
  picture.dispose();
  int? top, bottom;
  for (var y = 0; y < sides; y++) {
    for (var x = 0; x < sides; x++) {
      if (rgba.getUint8((y * sides + x) * 4 + 3) < 128) continue;
      top ??= y;
      bottom = y + 1;
      break;
    }
  }
  return top == null ? 0.7 : (bottom! - top) / size;
}

/// How much of each square one line of text covers.
class _Line {
  _Line(this.columns, this.rows, this.pitch, this.covered);

  final int columns, rows;

  /// From this line to the next.
  final int pitch;

  /// From 0 to 1, row by row.
  final Float32List covered;

  /// The widest picture that every phone can make.
  static const _maxWidth = 2048;

  static Future<_Line> write(String text, LoadedFont font, int height) async {
    // Pixels along the side of a square.
    final detail = height <= 24 ? 8 : 4;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: font.family,
          fontSize: height * detail / font.capitalHeight,
          color: const Color(0xff000000),
        ),
      ),
      textDirection: Bidi.detectRtlDirectionality(text)
          ? TextDirection.rtl
          : TextDirection.ltr,
    )..layout();
    try {
      final pitch = (painter.height / detail).round();
      if (text.trim().isEmpty) return _Line(0, 0, pitch, Float32List(0));
      // Some letters reach outside their own room.
      final room = height;
      final columns = (painter.width / detail).ceil() + 2 * room;
      if (columns - 2 * room > ProjectSession.maxCanvasSide) {
        throw const TooLargeException();
      }
      final baseline = painter.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      // The letters stand on a line between two rows.
      final above = (baseline / detail).ceil() + room ~/ 2;
      final rows =
          above + ((painter.height - baseline) / detail).ceil() + room ~/ 2;
      final sums = await _sums(
        painter,
        Offset((room * detail).toDouble(), above * detail - baseline),
        columns * detail,
        rows,
        detail,
      );
      return _Line(
        columns,
        rows,
        pitch,
        _sharpest(sums, columns, rows, detail),
      );
    } finally {
      painter.dispose();
    }
  }

  /// For each pixel along the rows of squares, how much of the [detail] pixels
  /// below each other is covered.
  static Future<Float32List> _sums(
    TextPainter painter,
    Offset offset,
    int width,
    int rows,
    int detail,
  ) async {
    final sums = Float32List(width * rows);
    for (var left = 0; left < width; left += _maxWidth) {
      final part = min(_maxWidth, width - left);
      final recorder = ui.PictureRecorder();
      painter.paint(Canvas(recorder), offset.translate(-left.toDouble(), 0));
      final drawing = recorder.endRecording();
      final picture = await drawing.toImage(part, rows * detail);
      drawing.dispose();
      final data = await picture.toByteData();
      picture.dispose();
      final rgba = data!.buffer.asUint8List(data.offsetInBytes);
      for (var y = 0; y < rows * detail; y++) {
        final row = y ~/ detail * width + left;
        for (var x = 0; x < part; x++) {
          sums[row + x] += rgba[(y * part + x) * 4 + 3];
        }
      }
    }
    for (var i = 0; i < sums.length; i++) {
      sums[i] /= 255 * detail;
    }
    return sums;
  }

  /// Moves the text by less than a square, to where most squares are either
  /// covered or not.
  static Float32List _sharpest(
    Float32List sums,
    int columns,
    int rows,
    int detail,
  ) {
    var best = Float32List(0);
    var bestScore = -1.0;
    for (var shift = 0; shift < detail; shift++) {
      final covered = Float32List(columns * rows);
      var score = 0.0;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < columns; x++) {
          var sum = 0.0;
          for (
            var i = max(0, x * detail - shift);
            i < (x + 1) * detail - shift;
            i++
          ) {
            sum += sums[y * columns * detail + i];
          }
          final part = sum / detail;
          covered[y * columns + x] = part;
          score += (part - 0.5).abs();
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = covered;
      }
    }
    return best;
  }
}
