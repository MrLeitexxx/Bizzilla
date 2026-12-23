import 'dart:io';
import 'dart:typed_data';

/// Writes [bytes] to [path] without ever leaving a half-written file there.
///
/// It writes a second file next to it, checks that, and only then puts it in
/// place. If anything goes wrong, the old file is still there, unchanged.
Future<void> writeSafely(String path, Uint8List bytes) async {
  final temporary = File('$path.saving');
  try {
    await temporary.writeAsBytes(bytes, flush: true);
    if (!_same(await temporary.readAsBytes(), bytes)) {
      throw FileSystemException('The file was not written correctly', path);
    }
    await temporary.rename(path);
  } catch (_) {
    try {
      await temporary.delete();
    } on FileSystemException {
      // It may not exist, and the first error matters more.
    }
    rethrow;
  }
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
