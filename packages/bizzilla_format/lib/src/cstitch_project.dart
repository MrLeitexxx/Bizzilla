import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

/// The contents of a Cstitch project, a `.xst` file.
///
/// These files hold the photo and the steps taken, not the finished patterns.
/// Colours are numbers written as `0xRRGGBB`.
class CstitchProject {
  CstitchProject._(
    this.version,
    this.photo,
    this.photoColorCount,
    this.colorVersions,
  );

  /// Throws a [FormatException] if [bytes] aren't a readable Cstitch project.
  factory CstitchProject.parse(Uint8List bytes) {
    // The file is XML, then line breaks, the length of the photo in four
    // bytes, and the photo itself.
    final end = _find(bytes, ascii.encode('</cstitch>'));
    if (end < 0) throw const FormatException('This is not a Cstitch project');
    var at = end;
    while (at < bytes.length && (bytes[at] == 10 || bytes[at] == 13)) {
      at++;
    }
    final length = at + 4 <= bytes.length
        ? ByteData.sublistView(bytes, at, at + 4).getUint32(0)
        : 0;
    if (length == 0 || at + 4 + length > bytes.length) {
      throw const FormatException('The photo is missing or incomplete');
    }
    final photo = Uint8List.sublistView(bytes, at + 4, at + 4 + length);

    final XmlElement root;
    try {
      root = XmlDocument.parse(
        utf8.decode(Uint8List.sublistView(bytes, 0, end)),
      ).rootElement;
    } on XmlException catch (e) {
      throw FormatException('The project is damaged: ${e.message}');
    }
    final version = root.getAttribute('version');
    if (root.name.local != 'cstitch' || version == null) {
      throw const FormatException('This is not a Cstitch project');
    }
    return CstitchProject._(
      version,
      photo,
      int.tryParse(root.getElement('color_count')?.innerText ?? '') ?? 0,
      [
        for (final e in root.findAllElements('color_compare_image'))
          CstitchColorVersion._parse(e),
      ],
    );
  }

  /// The version of Cstitch that made the project, such as `0.9.8.84`.
  final String version;

  /// The photo as it was opened: a complete JPEG, PNG or other image file.
  final Uint8List photo;

  /// The number of colours in the photo, or 0 if Cstitch hadn't counted them.
  final int photoColorCount;

  final List<CstitchColorVersion> colorVersions;

  bool isNewerThan(String other) {
    List<int> parts(String v) => [
      for (final part in v.split('.')) int.tryParse(part) ?? 0,
    ];
    final a = parts(version), b = parts(other);
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }
}

/// The photo in fewer colours, and the patterns made from that.
class CstitchColorVersion {
  CstitchColorVersion._(
    this.index,
    this.hidden,
    this.mode,
    this.colors,
    this.squareVersions,
  );

  factory CstitchColorVersion._parse(XmlElement e) => CstitchColorVersion._(
    _int(e, 'index'),
    _text(e, 'hidden') == 'true',
    CstitchColorMode.values.firstWhere(
      (mode) => mode._text == _text(e, 'creation_mode'),
      orElse: () => throw FormatException(
        'Unknown colour mode "${_text(e, 'creation_mode')}"',
      ),
    ),
    [for (final color in _list(_text(e, 'color_list'), ';')) _color(color)],
    [
      for (final square in e.findAllElements('square_window_image'))
        CstitchSquareVersion._parse(square),
    ],
  );

  final int index;

  /// Removed by the user, and kept only for the patterns made from it.
  final bool hidden;
  final CstitchColorMode mode;

  /// In no particular order if [mode] uses a complete thread list.
  final List<int> colors;
  final List<CstitchSquareVersion> squareVersions;
}

enum CstitchColorMode {
  countToDmc('Num Colors to DMC'),
  countToAnchor('Num Colors to Anchor'),
  count('Num Colors'),
  allDmc('DMC'),
  allAnchor('Anchor');

  const CstitchColorMode(this._text);
  final String _text;
}

/// A pattern: how it was made from the photo, and the changes made since.
class CstitchSquareVersion {
  CstitchSquareVersion._(
    this.index,
    this.hidden,
    this.useMedian,
    this.squareSize,
    this.edits,
    this.undoneEdits,
    this.patterns,
  );

  factory CstitchSquareVersion._parse(XmlElement e) {
    final squareSize = _int(e, 'square_dimension');
    if (squareSize < 1) throw FormatException('Bad square size $squareSize');
    final history = e.getElement('history');
    return CstitchSquareVersion._(
      _int(e, 'index'),
      _text(e, 'hidden') == 'true',
      switch (_text(e, 'creation_mode')) {
        'median' => true,
        'mode' => false,
        final other => throw FormatException('Unknown method "$other"'),
      },
      squareSize,
      _edits(history, 'backward_history', squareSize),
      _edits(history, 'forward_history', squareSize),
      [
        for (final pattern in e.findAllElements('pattern_window_image'))
          CstitchPattern._parse(pattern, squareSize),
      ],
    );
  }

  final int index;
  final bool hidden;

  /// Whether squares have the median colour, rather than the most common one.
  final bool useMedian;
  final int squareSize;

  /// The changes, oldest first.
  final List<CstitchEdit> edits;

  /// Changes that were undone and can be redone, starting with the next.
  final List<CstitchEdit> undoneEdits;

  /// The patterns with symbols that were made from this.
  final List<CstitchPattern> patterns;
}

/// A pattern with symbols, ready to stitch.
class CstitchPattern {
  CstitchPattern._(this.index, this.edits, this.symbolChanges);

  factory CstitchPattern._parse(XmlElement e, int squareSize) =>
      CstitchPattern._(
        _int(e, 'index'),
        _edits(e.getElement('square_history'), 'backward_history', squareSize),
        [
          for (final item in _items(
            e.getElement('symbol_history'),
            'backward_history',
          ))
            if (_match(_symbolChange, item.innerText.trim()) case final m)
              (color: _color(m[1]!), to: int.parse(m[2]!)),
        ],
      );

  final int index;

  /// The changes to the stitches before this pattern was made, oldest first.
  final List<CstitchEdit> edits;

  /// The colours that the user gave another symbol, oldest first. Symbols are
  /// numbers in Cstitch's own list.
  final List<({int color, int to})> symbolChanges;
}

/// A thread or free colour. [maker] is `d` for DMC, `a` for Anchor and `v` for
/// a free colour, or null if the file doesn't say.
typedef CstitchColor = ({int color, String? maker});

/// A change to a pattern: squares that got the same colour, or several groups
/// of those.
class CstitchEdit {
  CstitchEdit._(this.changes);

  factory CstitchEdit._parse(XmlElement e, int squareSize) {
    final tool = _text(e, 'tool');
    switch (tool) {
      case 'change all' || 'fill region':
        return CstitchEdit._([
          (
            to: _typedColor(_text(e, 'tool_color')),
            squares: _points(_text(e, 'coordinate_list')),
          ),
        ]);
      case 'change one':
        // This tool counts in pixels instead of squares.
        return CstitchEdit._([
          (
            to: _typedColor(_text(e, 'tool_color')),
            squares: [
              for (final pixel in _list(_text(e, 'pixel_list'), ';'))
                if (_match(_pixel, pixel) case final m)
                  (
                    int.parse(m[1]!) ~/ squareSize,
                    int.parse(m[2]!) ~/ squareSize,
                  ),
            ],
          ),
        ]);
      case 'detail':
        final maker = _text(e, 'new_colors_type');
        final squares = <int, List<(int, int)>>{};
        for (final item in _list(_text(e, 'history_pixel_list'), ';')) {
          final m = _match(_historyPixel, item);
          (squares[_color(m[3]!)] ??= []).add((
            int.parse(m[1]!),
            int.parse(m[2]!),
          ));
        }
        return CstitchEdit._([
          for (final MapEntry(key: color, :value) in squares.entries)
            (to: (color: color, maker: maker), squares: value),
        ]);
      case 'rare colors':
        return CstitchEdit._([
          for (final item in _list(_text(e, 'color_change_list'), '+'))
            if (_match(_colorChange, item) case final m)
              (
                to: (color: _color(m[1]!), maker: null),
                squares: _points(m[2]!),
              ),
        ]);
    }
    throw FormatException('Unknown tool "$tool"');
  }

  /// Squares are given as column and row, counted from 0.
  final List<({CstitchColor to, List<(int, int)> squares})> changes;
}

final _pixel = RegExp(r'^\[\((\d+),(\d+)\)\.\(\d+,\d+,\d+\)\]$');
final _historyPixel = RegExp(
  r'^\{\[\((\d+),(\d+)\)\.\(\d+,\d+,\d+\)\]:(\(\d+,\d+,\d+\)):(?:true|false)\}$',
);
final _colorChange = RegExp(r'^\{\([\d,]+\):(\([\d,]+\)):([^:]*)\}$');
final _symbolChange = RegExp(r'^\[(\([\d,]+\)),\d+,(\d+)\]$');
final _point = RegExp(r'^\((\d+),(\d+)\)$');
final _rgb = RegExp(r'^\((\d{1,3}),(\d{1,3}),(\d{1,3})\)$');

/// The position just after [part], or -1.
int _find(Uint8List bytes, List<int> part) {
  outer:
  for (var i = 0; i <= bytes.length - part.length; i++) {
    for (var j = 0; j < part.length; j++) {
      if (bytes[i + j] != part[j]) continue outer;
    }
    return i + part.length;
  }
  return -1;
}

Iterable<XmlElement> _items(XmlElement? history, String name) =>
    history?.getElement(name)?.findElements('history_item') ?? const [];

List<CstitchEdit> _edits(XmlElement? history, String name, int squareSize) => [
  for (final item in _items(history, name))
    CstitchEdit._parse(item, squareSize),
];

String _text(XmlElement e, String name) =>
    e.getElement(name)?.innerText.trim() ?? '';

int _int(XmlElement e, String name) => int.parse(_text(e, name));

List<String> _list(String text, String separator) =>
    text.isEmpty ? const [] : text.split(separator);

RegExpMatch _match(RegExp pattern, String text) =>
    pattern.firstMatch(text) ??
    (throw FormatException('The project is damaged', text));

List<(int, int)> _points(String text) => [
  for (final point in _list(text, ';'))
    if (_match(_point, point) case final m)
      (int.parse(m[1]!), int.parse(m[2]!)),
];

int _color(String text) {
  final m = _match(_rgb, text);
  final [r, g, b] = [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
  if (r > 255 || g > 255 || b > 255) {
    throw FormatException('Bad colour', text);
  }
  return r << 16 | g << 8 | b;
}

CstitchColor _typedColor(String text) => text.startsWith('(')
    ? (color: _color(text), maker: null)
    : (
        color: _color(text.isEmpty ? '' : text.substring(1)),
        maker: text.isEmpty ? null : text[0],
      );
