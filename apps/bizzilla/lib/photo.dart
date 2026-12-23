import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:stitch_engine/stitch_engine.dart';

/// Photos with more pixels, or a longer side, are reduced to this. A pattern
/// has far fewer stitches, so it loses nothing, and phones have enough memory.
const maxPhotoPixels = 12000000, maxPhotoSide = 8192;

/// Reads a JPEG, PNG or other image file with the system's decoder.
///
/// Turns the photo upright if the camera held it sideways, and corrects its
/// colours. Cstitch does neither, so use [asCstitch] for the photos in its
/// projects.
///
/// Reduces the photo to [size], or if that's null, to the limits above.
Future<RgbImage> decodePhoto(
  Uint8List file, {
  bool asCstitch = false,
  ({int width, int height})? size,
}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(
    asCstitch ? withoutJpegMetadata(file) : file,
  );
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      final target = asCstitch
          ? (width: width, height: height)
          : size ?? workingSize(width, height);
      return ui.TargetImageSize(width: target.width, height: target.height);
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final data = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      return RgbImage.fromRgba(
        image.width,
        image.height,
        data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

/// The size at which to use a photo of the given size.
({int width, int height}) workingSize(int width, int height) {
  final scale = min(
    sqrt(maxPhotoPixels / (width * height)),
    maxPhotoSide / max(width, height),
  );
  if (scale >= 1) return (width: width, height: height);
  return (
    width: max(1, (width * scale).floor()),
    height: max(1, (height * scale).floor()),
  );
}

/// Makes a picture that can be drawn on screen, from four bytes per pixel.
Future<ui.Image> pictureFromRgba(int width, int height, Uint8List rgba) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(rgba);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: width,
    height: height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await descriptor.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  descriptor.dispose();
  buffer.dispose();
  return image;
}

/// Four bytes per pixel, from the colour of each.
Uint8List toRgba(int pixelCount, Rgb Function(int pixel) colorOf) {
  final rgba = Uint8List(pixelCount * 4);
  for (var i = 0, at = 0; i < pixelCount; i++, at += 4) {
    final color = colorOf(i);
    rgba[at] = color.r;
    rgba[at + 1] = color.g;
    rgba[at + 2] = color.b;
    rgba[at + 3] = 255;
  }
  return rgba;
}

/// Removes the parts of a JPEG that say how to turn it (APP1) and how to
/// correct its colours (APP2). Returns any other file unchanged.
Uint8List withoutJpegMetadata(Uint8List file) {
  if (file.length < 4 || file[0] != 0xff || file[1] != 0xd8) return file;
  final out = BytesBuilder(copy: false)..add([0xff, 0xd8]);
  var at = 2;
  while (at + 4 <= file.length && file[at] == 0xff) {
    final marker = file[at + 1];
    final end = at + 2 + (file[at + 2] << 8 | file[at + 3]);
    // The picture itself starts after this marker.
    if (marker == 0xda || end > file.length) break;
    if (marker != 0xe1 && marker != 0xe2) {
      out.add(Uint8List.sublistView(file, at, end));
    }
    at = end;
  }
  out.add(Uint8List.sublistView(file, at));
  return out.takeBytes();
}
