import 'dart:typed_data';

import 'package:bizzilla/photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('removes only the turning and colour parts of a JPEG', () {
    final file = Uint8List.fromList([
      0xff, 0xd8, //
      0xff, 0xe0, 0, 3, 1,
      0xff, 0xe1, 0, 4, 2, 2,
      0xff, 0xe2, 0, 2,
      0xff, 0xdb, 0, 3, 3,
      0xff, 0xda, 0, 2, 0xff, 0xe1, 9, 9,
    ]);
    expect(withoutJpegMetadata(file), [
      0xff, 0xd8, //
      0xff, 0xe0, 0, 3, 1,
      0xff, 0xdb, 0, 3, 3,
      0xff, 0xda, 0, 2, 0xff, 0xe1, 9, 9,
    ]);
  });

  test('leaves other and damaged files alone', () {
    for (final bytes in [
      <int>[],
      [0x89, 0x50, 0x4e, 0x47, 1, 2],
      [0xff, 0xd8, 0xff, 0xe1, 0xff, 0xff, 1],
    ]) {
      expect(withoutJpegMetadata(Uint8List.fromList(bytes)), bytes);
    }
  });
}
