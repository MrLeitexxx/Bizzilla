import 'dart:typed_data';

/// What the app needs to know about a font: its name, and which
/// characters it has.
///
/// The layout of font files is described at
/// https://learn.microsoft.com/typography/opentype/spec/otff.
class FontFile {
  FontFile._(this.name, this._characters);

  /// Such as `Georgia Bold`.
  final String name;

  final bool Function(int rune) _characters;

  bool has(int rune) => _characters(rune);

  /// The characters of [text] that aren't in the font.
  Set<String> missingFrom(String text) => {
    for (final rune in text.runes)
      if (rune > 0x20 && rune != 0xa0 && rune != 0xfe0f && !has(rune))
        String.fromCharCode(rune),
  };

  /// Reads a font, or the first one of a collection. [read] gives a part of the
  /// file, so that a large one needn't be read whole. Returns null if it isn't
  /// a font, or not one with an alphabet.
  static FontFile? parse(ByteData Function(int offset, int length) read) {
    try {
      final font = _parse(read);
      return font != null && 'AZaz'.runes.every(font.has) ? font : null;
    } on RangeError {
      // Damaged: something is outside the file.
      return null;
    }
  }

  static FontFile? of(Uint8List bytes) => parse(
    (offset, length) => ByteData.sublistView(bytes, offset, offset + length),
  );

  static FontFile? _parse(ByteData Function(int offset, int length) read) {
    var start = 0;
    var kind = read(0, 4).getUint32(0);
    if (kind == _tag('ttcf')) {
      start = read(12, 4).getUint32(0);
      kind = read(start, 4).getUint32(0);
    }
    if (kind != 0x00010000 && kind != _tag('OTTO') && kind != _tag('true')) {
      return null;
    }
    final count = read(start + 4, 2).getUint16(0);
    final directory = read(start + 12, count * 16);
    final tables = {
      for (var i = 0; i < count; i++)
        directory.getUint32(i * 16): (
          directory.getUint32(i * 16 + 8),
          directory.getUint32(i * 16 + 12),
        ),
    };
    ByteData? table(String name) => switch (tables[_tag(name)]) {
      // No table that is read here is as large as this.
      (final offset, final length) when length < 1 << 24 => read(
        offset,
        length,
      ),
      _ => null,
    };
    final (names, cmap) = (table('name'), table('cmap'));
    if (names == null || cmap == null) return null;
    final name = _name(names), characters = _charactersOf(cmap);
    if (name == null || characters == null) return null;
    return FontFile._(name, characters);
  }

  static int _tag(String name) =>
      name.codeUnits.fold(0, (value, unit) => value << 8 | unit);

  /// The full name, in English if possible.
  static String? _name(ByteData table) {
    final count = table.getUint16(2), texts = table.getUint16(4);
    String? best;
    var bestRank = 0;
    for (var i = 0; i < count; i++) {
      final at = 6 + i * 12;
      if (table.getUint16(at + 6) != 4) continue;
      final platform = table.getUint16(at), language = table.getUint16(at + 4);
      final rank = platform == 3 && language == 0x409
          ? 4
          : platform == 0
          ? 3
          : platform == 3
          ? 2
          : 1;
      if (rank <= bestRank) continue;
      final length = table.getUint16(at + 8);
      final from = texts + table.getUint16(at + 10);
      final name = String.fromCharCodes([
        if (platform == 1)
          for (var j = 0; j < length; j++) table.getUint8(from + j)
        else
          for (var j = 0; j + 1 < length; j += 2) table.getUint16(from + j),
      ]).trim();
      if (name.isEmpty) continue;
      best = name;
      bestRank = rank;
    }
    return best;
  }

  static bool Function(int rune)? _charactersOf(ByteData table) {
    bool Function(int)? best;
    var bestFormat = 0;
    for (var i = 0; i < table.getUint16(2); i++) {
      final platform = table.getUint16(4 + i * 8);
      final encoding = table.getUint16(6 + i * 8);
      // Unicode. Others are for symbols, and for old languages.
      if (platform != 0 &&
          !(platform == 3 && (encoding == 1 || encoding == 10))) {
        continue;
      }
      final offset = table.getUint32(8 + i * 8);
      final format = table.getUint16(offset);
      if (format <= bestFormat) continue;
      final part = ByteData.sublistView(table, offset);
      final characters = switch (format) {
        4 => _segments(part),
        12 => _groups(part),
        _ => null,
      };
      if (characters == null) continue;
      best = characters;
      bestFormat = format;
    }
    return best;
  }

  static bool Function(int rune) _segments(ByteData part) {
    final size = part.getUint16(6);
    bool has(int rune) {
      for (var i = 0; i < size; i += 2) {
        if (rune > part.getUint16(14 + i)) continue;
        final start = part.getUint16(16 + size + i);
        if (rune < start) return false;
        final delta = part.getUint16(16 + 2 * size + i);
        final at = 16 + 3 * size + i;
        final range = part.getUint16(at);
        if (range == 0) return (rune + delta) & 0xffff != 0;
        return part.getUint16(at + range + 2 * (rune - start)) != 0;
      }
      return false;
    }

    return (rune) => rune <= 0xffff && has(rune);
  }

  static bool Function(int rune) _groups(ByteData part) {
    final count = part.getUint32(12);
    return (rune) {
      for (var i = 0; i < count; i++) {
        final at = 16 + i * 12;
        if (rune <= part.getUint32(at + 4)) return rune >= part.getUint32(at);
      }
      return false;
    };
  }
}
