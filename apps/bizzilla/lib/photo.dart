import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:stitch_engine/stitch_engine.dart';

/// Reads a JPEG, PNG or other image file with the system's decoder.
///
/// Turns the photo upright if the camera held it sideways, and corrects its
/// colours. Cstitch does neither, so use [asCstitch] for the photos in its
/// projects.
Future<RgbImage> decodePhoto(Uint8List file, {bool asCstitch = false}) async {
  final codec = await ui.instantiateImageCodec(
    asCstitch ? withoutJpegMetadata(file) : file,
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
