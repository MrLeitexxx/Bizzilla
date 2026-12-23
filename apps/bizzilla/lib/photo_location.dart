import 'dart:convert';
import 'dart:typed_data';

/// Removes the place where a photo was taken from its file, so that sharing a
/// project doesn't reveal it. Everything else stays the same, such as which
/// way up the photo is. Returns [file] itself if it holds no location.
///
/// Cameras write the location in Exif data, and photo programs may repeat it
/// in XMP text. Both look the same in JPEG, PNG, WebP and HEIC files, so this
/// looks for them instead of reading each kind of file. It overwrites them with
/// nothing in the same place, because moving data would damage a HEIC file.
Uint8List withoutLocation(Uint8List file) {
  final out = Uint8List.fromList(file);
  var changed = false;
  for (var i = 0; i + 8 <= out.length; i++) {
    final byte = out[i];
    // Most bytes are none of these letters, which keeps this fast.
    if ((byte == 0x49 || byte == 0x4d) && _isExif(out, i)) {
      changed = _clearExif(Uint8List.sublistView(out, i)) || changed;
    } else if (byte == 0x47 && out[i + 1] == 0x50 && out[i + 2] == 0x53) {
      changed = _clearXmp(out, i) || changed;
    }
  }
  if (!changed) return file;
  _correctPng(out);
  return out;
}

/// Exif data starts with its byte order, the number 42, and where its first
/// list is, which is nearly always straight after that.
bool _isExif(Uint8List bytes, int at) {
  final little = bytes[at] == 0x49;
  final start = little
      ? const [0x49, 0x49, 42, 0, 8, 0, 0, 0]
      : const [0x4d, 0x4d, 0, 42, 0, 0, 0, 8];
  for (var i = 0; i < 8; i++) {
    if (bytes[at + i] != start[i]) return false;
  }
  return true;
}

/// Empties the list with the location. [exif] starts where the Exif data does,
/// and may go on after its end.
bool _clearExif(Uint8List exif) {
  final data = ByteData.sublistView(exif);
  final order = exif[0] == 0x49 ? Endian.little : Endian.big;
  // Each list is a count, and 12 bytes for each entry.
  (int, int)? listAt(int at) {
    if (at < 8 || at + 2 > exif.length) return null;
    final count = data.getUint16(at, order);
    return at + 2 + count * 12 > exif.length ? null : (at + 2, count);
  }

  final first = listAt(8);
  if (first == null) return false;
  for (var i = 0; i < first.$2; i++) {
    final entry = first.$1 + i * 12;
    if (data.getUint16(entry, order) != 0x8825) continue;
    final location = listAt(data.getUint32(entry + 8, order));
    if (location == null || location.$2 == 0) return false;
    final (start, count) = location;
    for (var j = 0; j < count; j++) {
      final type = data.getUint16(start + j * 12 + 2, order);
      final values = data.getUint32(start + j * 12 + 4, order);
      final size = values * (type < _typeSizes.length ? _typeSizes[type] : 0);
      if (size <= 4) continue;
      // Longer values are elsewhere.
      final at = data.getUint32(start + j * 12 + 8, order);
      if (at >= 8 && at + size <= exif.length) exif.fillRange(at, at + size, 0);
    }
    exif.fillRange(start - 2, start + count * 12, 0);
    return true;
  }
  return false;
}

/// Bytes per value of each Exif type, from 0.
const _typeSizes = [0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8];

/// Clears a value such as `GPSLatitude="35,53.9N"` or `<…GPSLatitude>35…<`.
bool _clearXmp(Uint8List bytes, int at) {
  var i = at + 3;
  bool isLetter(int c) => c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a;
  while (i < bytes.length && i < at + 40 && isLetter(bytes[i])) {
    i++;
  }
  if (i == at + 3 || i + 2 >= bytes.length) return false;
  final int end;
  if (bytes[i] == 0x3e) {
    end = 0x3c;
    i++;
  } else if (bytes[i] == 0x3d && (bytes[i + 1] == 0x22 || bytes[i + 1] == 39)) {
    end = bytes[i + 1];
    i += 2;
  } else {
    return false;
  }
  final last = bytes.indexOf(end, i);
  if (last <= i || last > i + 100) return false;
  final isBlank = !Uint8List.sublistView(bytes, i, last).any((b) => b != 0x20);
  bytes.fillRange(i, last, 0x20);
  return !isBlank;
}

/// A PNG file has a checksum for each part. Others have none.
void _correctPng(Uint8List file) {
  const start = [0x89, 0x50, 0x4e, 0x47, 13, 10, 26, 10];
  for (var i = 0; i < 8; i++) {
    if (file[i] != start[i]) return;
  }
  final data = ByteData.sublistView(file);
  for (var at = 8; at + 12 <= file.length;) {
    final end = at + 8 + data.getUint32(at);
    if (end + 4 > file.length) return;
    final name = latin1.decode(Uint8List.sublistView(file, at + 4, at + 8));
    if (name == 'eXIf' || name == 'iTXt') {
      data.setUint32(end, _checksum(Uint8List.sublistView(file, at + 4, end)));
    }
    at = end + 4;
  }
}

/// CRC-32, as PNG uses it.
int _checksum(Uint8List bytes) {
  var crc = 0xffffffff;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = crc.isOdd ? (crc >>> 1) ^ 0xedb88320 : crc >>> 1;
    }
  }
  return crc ^ 0xffffffff;
}
