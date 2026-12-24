import 'dart:math';
import 'dart:typed_data';

import 'match_colors.dart' show OnProgress;
import 'rgb_image.dart';

/// The sides of a rectangle, as fractions of a picture's width and height.
typedef CropArea = ({double left, double top, double right, double bottom});

/// How to turn, crop and recolour a photo.
///
/// The photo is first turned by quarters, then straightened, and then cropped.
/// Straightening also enlarges it, just enough to leave no empty corners, so
/// its size only changes with the crop.
class PhotoAdjustment {
  const PhotoAdjustment({
    this.quarterTurns = 0,
    this.degrees = 0,
    this.crop = wholePhoto,
    this.brightness = 0,
    this.contrast = 0,
    this.saturation = 0,
  });

  static const wholePhoto = (left: 0.0, top: 0.0, right: 1.0, bottom: 1.0);

  /// The furthest a photo can be straightened to either side.
  static const maxDegrees = 15.0;

  /// To the right, from 0 to 3.
  final int quarterTurns;

  /// To the right.
  final double degrees;

  /// The part to keep.
  final CropArea crop;

  /// From -1 to 1, and 0 for no change.
  final double brightness, contrast, saturation;

  bool get isNone => this == const PhotoAdjustment();
  bool get _changesColors =>
      brightness != 0 || contrast != 0 || saturation != 0;

  PhotoAdjustment copyWith({
    int? quarterTurns,
    double? degrees,
    CropArea? crop,
    double? brightness,
    double? contrast,
    double? saturation,
  }) => PhotoAdjustment(
    quarterTurns: quarterTurns ?? this.quarterTurns,
    degrees: degrees ?? this.degrees,
    crop: crop ?? this.crop,
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation,
  );

  /// A quarter turn further to the right, with the same part of the photo.
  PhotoAdjustment turnedRight() => copyWith(
    quarterTurns: (quarterTurns + 1) % 4,
    crop: (
      left: 1 - crop.bottom,
      top: crop.left,
      right: 1 - crop.top,
      bottom: crop.right,
    ),
  );

  PhotoAdjustment turnedLeft() => turnedRight().turnedRight().turnedRight();

  /// The size of a [width] by [height] photo before cropping.
  ({int width, int height}) turnedSize(int width, int height) =>
      quarterTurns.isOdd
      ? (width: height, height: width)
      : (width: width, height: height);

  /// How much straightening enlarges a [width] by [height] photo.
  double enlargement(int width, int height) {
    final angle = (degrees * pi / 180).abs();
    final size = turnedSize(width, height);
    final longer = max(size.width / size.height, size.height / size.width);
    return cos(angle) + longer * sin(angle);
  }

  /// The part to keep of a [width] by [height] photo, in whole pixels after
  /// turning.
  ({int left, int top, int width, int height}) cropOf(int width, int height) {
    final size = turnedSize(width, height);
    (int, int) side(double from, double to, int length) {
      final start = (from * length).round().clamp(0, length - 1);
      return (start, max(1, (to * length).round().clamp(0, length) - start));
    }

    final (left, newWidth) = side(crop.left, crop.right, size.width);
    final (top, newHeight) = side(crop.top, crop.bottom, size.height);
    return (left: left, top: top, width: newWidth, height: newHeight);
  }

  /// How to work out the new red, green, blue and opacity. Each row holds what
  /// to multiply the old four by, and what to add, on a scale of 0 to 255.
  List<double> get colorMatrix {
    final c = pow(2, contrast).toDouble();
    final s = 1 + saturation;
    final add = 127.5 * (1 - c) + brightness * 100;
    // How bright red, green and blue look.
    final r = 0.2126 * (1 - s) * c;
    final g = 0.7152 * (1 - s) * c;
    final b = 0.0722 * (1 - s) * c;
    final own = s * c;
    return [
      r + own, g, b, 0, add, //
      r, g + own, b, 0, add,
      r, g, b + own, 0, add,
      0, 0, 0, 1, 0,
    ];
  }

  Object get _all =>
      (quarterTurns, degrees, crop, brightness, contrast, saturation);

  @override
  bool operator ==(Object other) =>
      other is PhotoAdjustment && other._all == _all;

  @override
  int get hashCode => _all.hashCode;
}

/// Makes a new picture from [photo]. Without straightening or new colours,
/// every pixel stays exactly as it was.
RgbImage adjustPhoto(
  RgbImage photo,
  PhotoAdjustment adjustment, {
  OnProgress? onProgress,
}) {
  final area = adjustment.cropOf(photo.width, photo.height);
  final size = adjustment.turnedSize(photo.width, photo.height);
  final out = Uint8List(area.width * area.height * 3);

  // One pixel to the right or down in the new picture is this far in [photo].
  final angle = (adjustment.quarterTurns * 90 + adjustment.degrees) * pi / 180;
  final enlargement = adjustment.enlargement(photo.width, photo.height);
  final across = cos(angle) / enlargement, down = sin(angle) / enlargement;
  final centerX = area.left + 0.5 - size.width / 2;
  final centerY = area.top + 0.5 - size.height / 2;

  final from = photo.bytes;
  final lastX = photo.width - 1, lastY = photo.height - 1;
  final straight = adjustment.degrees == 0;
  for (var to = 0, y = 0; y < area.height; y++) {
    if (y % 64 == 0) onProgress?.call(y / area.height);
    for (var x = 0; x < area.width; x++) {
      final dx = centerX + x, dy = centerY + y;
      final px = photo.width / 2 - 0.5 + dx * across + dy * down;
      final py = photo.height / 2 - 0.5 - dx * down + dy * across;
      if (straight) {
        var at =
            (py.round().clamp(0, lastY) * photo.width +
                px.round().clamp(0, lastX)) *
            3;
        out[to++] = from[at++];
        out[to++] = from[at++];
        out[to++] = from[at];
        continue;
      }
      // Mixes the four nearest pixels.
      final x0 = px.floor(), y0 = py.floor();
      final fx = px - x0, fy = py - y0;
      final left = x0.clamp(0, lastX), right = (x0 + 1).clamp(0, lastX);
      final top = y0.clamp(0, lastY) * photo.width;
      final bottom = (y0 + 1).clamp(0, lastY) * photo.width;
      final a = (top + left) * 3, b = (top + right) * 3;
      final c = (bottom + left) * 3, d = (bottom + right) * 3;
      for (var i = 0; i < 3; i++) {
        final above = from[a + i] + (from[b + i] - from[a + i]) * fx;
        final below = from[c + i] + (from[d + i] - from[c + i]) * fx;
        out[to++] = (above + (below - above) * fy).round();
      }
    }
  }
  if (adjustment._changesColors) _recolor(out, adjustment.colorMatrix);
  return RgbImage(area.width, area.height, out);
}

void _recolor(Uint8List bytes, List<double> m) {
  for (var i = 0; i < bytes.length; i += 3) {
    final r = bytes[i], g = bytes[i + 1], b = bytes[i + 2];
    for (var j = 0; j < 3; j++) {
      final row = j * 5;
      bytes[i + j] = (r * m[row] + g * m[row + 1] + b * m[row + 2] + m[row + 4])
          .round()
          .clamp(0, 255);
    }
  }
}
