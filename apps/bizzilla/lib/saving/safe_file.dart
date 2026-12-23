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
    await _replace(temporary, path);
  } catch (_) {
    try {
      await temporary.delete();
    } on FileSystemException {
      // It may not exist, and the first error matters more.
    }
    rethrow;
  }
}

/// Windows refuses to replace a file while another program reads it, such as a
/// virus scanner. That only takes a moment, so try again for a second.
Future<void> _replace(File temporary, String path) async {
  for (var tries = 1; ; tries++) {
    try {
      await temporary.rename(path);
      return;
    } on FileSystemException {
      if (tries == 10 || !Platform.isWindows) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
