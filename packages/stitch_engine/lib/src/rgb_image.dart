import 'dart:typed_data';

import 'rgb.dart';

/// A picture held as red, green and blue bytes, row by row.
class RgbImage {
  RgbImage(this.width, this.height, this.bytes) {
    if (width < 1 || height < 1 || bytes.length != width * height * 3) {
      throw ArgumentError(
        'A $width x $height picture does not fit ${bytes.length} bytes',
      );
    }
  }

  /// Takes four bytes per pixel and ignores the fourth, transparency.
  factory RgbImage.fromRgba(int width, int height, Uint8List rgba) {
    if (rgba.length != width * height * 4) {
      throw ArgumentError(
        'A $width x $height picture does not fit ${rgba.length} bytes',
      );
    }
    final bytes = Uint8List(width * height * 3);
    for (var from = 0, to = 0; to < bytes.length; from += 4, to += 3) {
      bytes[to] = rgba[from];
      bytes[to + 1] = rgba[from + 1];
      bytes[to + 2] = rgba[from + 2];
    }
    return RgbImage(width, height, bytes);
  }

  final int width;
  final int height;
  final Uint8List bytes;

  int get pixelCount => width * height;

  /// The colour of pixel number [index], counted along the rows.
  Rgb operator [](int index) {
    final i = index * 3;
    return Rgb.fromValue(bytes[i] << 16 | bytes[i + 1] << 8 | bytes[i + 2]);
  }

  int countColors() {
    final seen = Uint8List(1 << 21);
    var count = 0;
    for (var i = 0; i < pixelCount; i++) {
      final color = this[i].value;
      final bit = 1 << (color & 7);
      if (seen[color >> 3] & bit == 0) {
        seen[color >> 3] |= bit;
        count++;
      }
    }
    return count;
  }
}
