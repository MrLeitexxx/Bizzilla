import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/photo.dart';
import 'package:bizzilla/photo_location.dart';
import 'package:bizzilla/project/session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final kind in ['jpg', 'png', 'webp']) {
    test('removes the location from a $kind file', () async {
      final file = File('test/photos/location.$kind').readAsBytesSync();
      final before = latin1.decode(file);
      expect(before, contains('35,53.9N'));
      expect(before, contains('2026:12:23'));

      final clean = withoutLocation(file);
      final after = latin1.decode(clean);
      expect(clean, hasLength(file.length));
      for (final secret in ['35,53.9N', '14,30.8E', '2026:12:23']) {
        expect(after, isNot(contains(secret)));
      }
      // Other details stay.
      expect(after, contains('Maker'));
      expect(after, contains('Flash="0"'));

      final (old, now) = (await decodePhoto(file), await decodePhoto(clean));
      expect((now.width, now.height), (old.width, old.height));
      for (var i = 0; i < old.pixelCount; i++) {
        expect(now[i], old[i]);
      }
      // Nothing is left to remove, and then the file isn't copied.
      expect(identical(withoutLocation(clean), clean), true);
    });
  }

  test('a damaged file does no harm', () {
    final file = File('test/photos/location.jpg').readAsBytesSync();
    for (var length = 0; length < file.length; length++) {
      final part = Uint8List.sublistView(file, 0, length);
      expect(withoutLocation(part), hasLength(length));
    }
  });

  test('a project never holds the location', () async {
    final session = await ProjectSession.fromPhoto(
      File('test/photos/location.jpg').readAsBytesSync(),
      'Beach.jpg',
      temporaryStorage(),
    );
    expect(
      latin1.decode(session.project.photoFile),
      isNot(contains('35,53.9N')),
    );
  });
}
