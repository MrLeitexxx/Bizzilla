import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

import 'chart.dart';
import 'details.dart';
import 'ids.dart';
import 'oxs.dart';

/// Things in an OXS file that a [Chart] can't hold.
enum OxsLeftOut {
  /// Such as sequins, buttons and stitches over several squares.
  otherStitches,

  /// Stitches outside the chart, which can't be seen in other programs either.
  outside,

  /// Texts written on the chart.
  notes,

  /// Marks on stitches that are done.
  doneMarks,

  /// Not really left out: daisy stitches and long beads, which are lines now.
  asBackstitch,
}

/// What was read from an OXS file.
class OxsFile {
  const OxsFile(this.chart, this.leftOut);

  final Chart chart;

  /// How many of each there are. Empty if the chart has everything.
  final Map<OxsLeftOut, int> leftOut;
}

/// The file has more squares than a chart can have, or is too large to read.
class TooLargeException extends FormatException {
  const TooLargeException() : super('The pattern is too large');
}

/// The largest OXS file to read, in bytes. A full pattern of 2000 by 2000
/// stitches takes about 175 MB.
const maxOxsBytes = 200000000;

/// Whether [bytes] look like an OXS file, damaged or not.
bool isOxs(Uint8List bytes) {
  final start = _decode(
    Uint8List.sublistView(bytes, 0, min(4096, bytes.length)),
  );
  return RegExp(
    r'^\s*(<\?.*?\?>\s*|<!.*?>\s*)*<chart[\s/>]',
    dotAll: true,
  ).hasMatch(start);
}

/// Reads an OXS file from any program. See `encodeOxs` for the format.
///
/// Throws a [TooLargeException], or another [FormatException] if it's damaged
/// or something else.
OxsFile decodeOxs(Uint8List bytes) {
  if (bytes.length > maxOxsBytes) throw const TooLargeException();
  final reader = _OxsReader();
  try {
    // One tag at a time, because a tree of everything takes far more memory.
    // Checking the nesting finds files that were cut off.
    for (final event in parseEvents(_decode(bytes), validateNesting: true)) {
      if (event is XmlStartElementEvent) reader.read(event);
    }
  } on XmlException catch (e) {
    throw FormatException('The file is damaged: ${e.message}');
  }
  return reader.finish();
}

/// The description says UTF-8, but not every program follows that.
String _decode(Uint8List bytes) {
  if (bytes.length >= 2) {
    final mark = bytes[0] << 8 | bytes[1];
    if (mark == 0xfeff || mark == 0xfffe) {
      final data = ByteData.sublistView(bytes);
      final endian = mark == 0xfeff ? Endian.big : Endian.little;
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2) data.getUint16(i, endian),
      ]);
    }
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}

class _OxsReader {
  var _isChart = false;
  int? _width, _height;
  var _title = '', _author = '', _copyright = '';
  num _count = 14;
  var _fabric = const Fabric();

  final _palette = <ChartColor>[];

  /// The position in [_palette] plus 1 of each number that the file uses.
  final _numbers = <int, int>{0: 0};

  /// Threads of the last colour, if the file lists them one by one.
  final _blend = <ChartThread>[];

  // Each stitch in one number, because there can be millions. The palette may
  // come later in the file, so they keep the file's own colour numbers.
  final _full = <int>[];
  final _parts = <({int x, int y, int corners, int color})>[];
  final _lines = <({num x1, num y1, num x2, num y2, int color})>[];
  final _ornaments = <({num x, num y, Ornament ornament})>[];
  final _leftOut = <OxsLeftOut, int>{};

  static const _maxSide = 0xffff, _maxColor = 0xffff;

  void read(XmlStartElementEvent tag) {
    final name = tag.name.toLowerCase();
    if (!_isChart) {
      if (name != 'chart') throw const FormatException('This is not OXS');
      _isChart = true;
      return;
    }
    switch (name) {
      case 'properties':
        _readProperties(tag);
      case 'palette_item':
        _readColor(tag);
      case 'blend':
        final strands = _whole(tag, 'strands') ?? 1;
        _blend.addAll(_threads(tag.text('number'), tag.text('name'), strands));
        if (_palette.isNotEmpty && _blend.isNotEmpty) {
          _palette.last = ChartColor(
            color: _palette.last.color,
            threads: [..._blend],
          );
        }
      case 'stitch':
        if (const ['true', '1'].contains(tag.text('marked').toLowerCase())) {
          _leave(OxsLeftOut.doneMarks);
        }
        _addFull(_position(tag, 'x'), _position(tag, 'y'), _color(tag));
      case 'partstitch':
        _readPart(tag);
      case 'backstitch':
        _readLine(tag);
      case 'object':
        _readObject(tag);
      case 'commentbox':
        _leave(OxsLeftOut.notes);
    }
  }

  void _leave(OxsLeftOut kind) =>
      _leftOut.update(kind, (count) => count + 1, ifAbsent: () => 1);

  void _readProperties(XmlStartElementEvent tag) {
    _width = _whole(tag, 'chartwidth');
    _height = _whole(tag, 'chartheight');
    for (final side in [_width, _height]) {
      if (side != null && side < 1) throw const FormatException('No size');
    }
    _title = tag.text('charttitle');
    _author = tag.text('author');
    _copyright = tag.text('copyright');
    final count = _number(tag, 'stitchesperinch');
    if (count != null && count > 0 && count <= 1000) _count = count;
  }

  void _readColor(XmlStartElementEvent tag) {
    final index = _whole(tag, 'index');
    if (index == null || index < 0) throw const FormatException('Bad colour');
    final color =
        _rgb(tag.text('color')) ?? _rgb(tag.text('printcolor')) ?? 0x808080;
    final number = tag.text('number'), name = tag.text('name');
    if (index == 0) {
      final names = [tag.text('comments'), tag.text('kind'), name];
      _fabric = Fabric(
        name: names.firstWhere(
          (name) => name.isNotEmpty && name.toLowerCase() != 'cloth',
          orElse: () => _fabric.name,
        ),
        color: color,
      );
      return;
    }
    if (_numbers.containsKey(index) || _palette.length >= _maxColor - 1) {
      throw const FormatException('Bad list of colours');
    }
    _blend.clear();
    _palette.add(
      ChartColor(
        color: color,
        threads: _rgb(number.isEmpty ? name : number) == color
            ? const []
            : _threads(number, name, _whole(tag, 'strands') ?? 2),
      ),
    );
    _numbers[index] = _palette.length;
  }

  /// [number] is such as `DMC 310`, or `DMC 310 + DMC 550` for a blend.
  static List<ChartThread> _threads(String number, String name, int strands) {
    // A colour without a number still has a name to recognise it by.
    if (number.isEmpty) (number, name) = (name, '');
    if (number.isEmpty) return const [];
    final numbers = number.split(' + ');
    final names = name.split(' + ');
    final each = strands ~/ numbers.length;
    final more = strands % numbers.length;
    return [
      for (final (i, number) in numbers.indexed)
        _thread(
          number,
          names.length == numbers.length
              ? names[i]
              : i == 0
              ? name
              : '',
          (i < more ? each + 1 : each).clamp(1, 100),
        ),
    ];
  }

  /// As Bizzilla writes them, whatever the file does.
  static const _brands = {
    'dmc': 'DMC',
    'anchor': 'Anchor',
    'madeira': 'Madeira',
    'cosmo': 'Cosmo',
  };

  static ChartThread _thread(String number, String name, int strands) {
    number = number.trim().replaceAll(RegExp(r'\s+'), ' ');
    final known = RegExp(
      r'^(dmc|anchor|madeira|cosmo)(?![a-z])[ :.#-]*(.+)$',
      caseSensitive: false,
    ).firstMatch(number);
    final space = number.lastIndexOf(' ');
    final (brand, code) = known != null
        ? (_brands[known[1]!.toLowerCase()]!, known[2]!)
        // Without a digit, it's a name.
        : space < 0 || !number.contains(RegExp('[0-9]'), space)
        ? ('', number)
        : (number.substring(0, space), number.substring(space + 1));
    return ChartThread(
      brand: brand,
      code: code,
      name: name.trim(),
      strands: strands,
    );
  }

  void _addFull(int x, int y, int color) {
    if (color == 0) return;
    if (x < 0 || y < 0 || x > _maxSide || y > _maxSide) {
      return _leave(OxsLeftOut.outside);
    }
    if (_full.length >= maxChartSquares) throw const TooLargeException();
    _full.add(x << 32 | y << 16 | color);
  }

  void _addPart(int x, int y, int corners, int color) {
    if (color == 0) return;
    if (x < 0 || y < 0 || x > _maxSide || y > _maxSide) {
      return _leave(OxsLeftOut.outside);
    }
    _parts.add((x: x, y: y, corners: corners, color: color));
  }

  /// A square that is divided along a diagonal. The description doesn't say
  /// how far the stitch on each side goes.
  void _readPart(XmlStartElementEvent tag) {
    final x = _position(tag, 'x'), y = _position(tag, 'y');
    final left = _color(tag, 'palindex1'), right = _color(tag, 'palindex2');
    final direction = _whole(tag, 'direction');
    if (direction == 3 || direction == 4) {
      final corners = direction == 3 ? PartStitch.slash : PartStitch.backslash;
      return _addPart(x, y, corners, left == 0 ? right : left);
    }
    if (direction != 1 && direction != 2) {
      return _leave(OxsLeftOut.otherStitches);
    }
    // One is a three-quarter stitch, and any other fills the bare corner.
    final (leftCorner, rightCorner) = direction == 1
        ? (bottomLeft, topRight)
        : (topLeft, bottomRight);
    final leftIsLarge = right == 0 || left != 0 && _whole(tag, largeSide) != 2;
    final (large, small, corner) = leftIsLarge
        ? (left, right, rightCorner)
        : (right, left, leftCorner);
    _addPart(x, y, 0xf & ~(1 << corner), large);
    _addPart(x, y, 1 << corner, small);
  }

  void _readLine(XmlStartElementEvent tag) {
    num at(String name) =>
        _number(tag, name) ?? (throw FormatException('No $name'));
    final color = _color(tag);
    if (color == 0) return;
    final kind = tag.text('objecttype').toLowerCase();
    // The description says that these may be drawn as lines.
    if (kind.isNotEmpty && kind != 'backstitch') {
      _leave(OxsLeftOut.asBackstitch);
    }
    _lines.add((
      x1: at('x1'),
      y1: at('y1'),
      x2: at('x2'),
      y2: at('y2'),
      color: color,
    ));
  }

  /// Such as `knot`, `bead` or `bead3mm`. Null for anything else.
  static Ornament? _ornamentOf(String kind, int color) {
    if (kind == 'knot') return Ornament(OrnamentKind.knot, color);
    if (!kind.startsWith('bead')) return null;
    final written = RegExp(r'^bead([0-9]{1,3}(\.[0-9]+)?)mm$').firstMatch(kind);
    final size = num.parse(written?[1] ?? '0');
    return Ornament(OrnamentKind.bead, color, size: size > 0 ? size : null);
  }

  void _readObject(XmlStartElementEvent tag) {
    final kind = tag.text('objecttype').toLowerCase();
    final x = _number(tag, 'x1'), y = _number(tag, 'y1');
    if (x != null && y != null) {
      final column = x.floor(), row = y.floor();
      final direction = _whole(tag, 'direction');
      if (kind == 'quarter') {
        final corner = (y - row >= 0.5 ? 2 : 0) + (x - column >= 0.5 ? 1 : 0);
        return _addPart(column, row, 1 << corner, _color(tag));
      }
      // The other way round from half stitches among the part stitches.
      if (kind == 'tent' && (direction == 1 || direction == 2)) {
        final corners = direction == 1
            ? PartStitch.backslash
            : PartStitch.slash;
        return _addPart(column, row, corners, _color(tag));
      }
      if (kind == 'fullcross' && x == column && y == row) {
        return _addFull(column, row, _color(tag));
      }
      if (_ornamentOf(kind, _color(tag)) case final ornament?) {
        if (ornament.color > 0) {
          _ornaments.add((x: x, y: y, ornament: ornament));
        }
        return;
      }
    }
    _leave(switch (kind) {
      'minikey' || 'copylabel' => OxsLeftOut.notes,
      _ => OxsLeftOut.otherStitches,
    });
  }

  OxsFile finish() {
    if (!_isChart) throw const FormatException('This is not OXS');
    _countFromZero();
    var width = _width, height = _height;
    if (width == null || height == null) {
      // Leaving out the size is allowed.
      var right = 1, bottom = 1;
      for (final (x, y) in _squares) {
        right = max(right, x + 1);
        bottom = max(bottom, y + 1);
      }
      for (final line in _lines) {
        right = max(right, max(line.x1, line.x2).ceil());
        bottom = max(bottom, max(line.y1, line.y2).ceil());
      }
      for (final (:x, :y, ornament: _) in _ornaments) {
        right = max(right, x.ceil());
        bottom = max(bottom, y.ceil());
      }
      width ??= right;
      height ??= bottom;
    }
    if (width > maxChartSquares ||
        height > maxChartSquares ||
        width * height > maxChartSquares) {
      throw const TooLargeException();
    }

    final cells = Uint16List(width * height);
    for (final stitch in _full) {
      final x = stitch >> 32, y = stitch >> 16 & 0xffff;
      if (x >= width || y >= height) {
        _leave(OxsLeftOut.outside);
      } else {
        cells[y * width + x] = _numberOf(stitch & 0xffff);
      }
    }
    final partStitches = <int, Quarters>{};
    for (final (:x, :y, :corners, :color) in _parts) {
      if (x >= width || y >= height) {
        _leave(OxsLeftOut.outside);
        continue;
      }
      final cell = y * width + x;
      final under = partStitches[cell] ?? Quarters.of(0xf, cells[cell]);
      partStitches[cell] = under.painted(corners, _numberOf(color));
      cells[cell] = 0;
    }
    partStitches.removeWhere((cell, quarters) {
      if (quarters.isWhole) cells[cell] = quarters[topLeft];
      return quarters.isWhole;
    });
    final backstitches = <StitchLine, int>{};
    for (final (:x1, :y1, :x2, :y2, :color) in _lines) {
      if (x1 == x2 && y1 == y2) continue;
      final line = StitchLine(x1, y1, x2, y2);
      if (line.fits(width, height)) {
        backstitches[line] = _numberOf(color);
      } else {
        _leave(OxsLeftOut.outside);
      }
    }
    final ornaments = <StitchPoint, Ornament>{};
    for (final (:x, :y, :ornament) in _ornaments) {
      final point = StitchPoint(x, y);
      final own = ornament.withColor(_numberOf(ornament.color));
      if (!point.fits(width, height)) {
        _leave(OxsLeftOut.outside);
      } else if ((ornaments[point] ??= own) != own) {
        // Two different ones in the same place.
        _leave(OxsLeftOut.otherStitches);
      }
    }
    return OxsFile(
      Chart(
        id: newId(),
        title: _title,
        width: width,
        height: height,
        fabric: Fabric(
          name: _fabric.name,
          countPerInch: _count,
          color: _fabric.color,
        ),
        palette: _palette,
        cells: cells,
        partStitches: partStitches,
        backstitches: backstitches,
        ornaments: ornaments,
        extra: {
          if (_author.isNotEmpty) authorField: _author,
          if (_copyright.isNotEmpty) copyrightField: _copyright,
        },
      ),
      _leftOut,
    );
  }

  int _numberOf(int color) =>
      _numbers[color] ??
      (throw const FormatException('A stitch has an unknown colour'));

  Iterable<(int, int)> get _squares => _full
      .map((stitch) => (stitch >> 32, stitch >> 16 & 0xffff))
      .followedBy(_parts.map((part) => (part.x, part.y)));

  /// The description doesn't say whether squares count from 0 or 1. Programs
  /// use 0, but if that puts the last ones just outside the chart, and there
  /// is nothing at 0, this file uses 1.
  void _countFromZero() {
    final width = _width, height = _height;
    if (width == null || height == null) return;
    var left = _maxSide, top = _maxSide, right = 0, bottom = 0;
    for (final (x, y) in _squares) {
      left = min(left, x);
      top = min(top, y);
      right = max(right, x);
      bottom = max(bottom, y);
    }
    final fromOne =
        left > 0 &&
        top > 0 &&
        right <= width &&
        bottom <= height &&
        (right == width || bottom == height);
    if (!fromOne) return;
    for (var i = 0; i < _full.length; i++) {
      _full[i] -= 1 << 32 | 1 << 16;
    }
    for (final (i, part) in _parts.indexed) {
      _parts[i] = (
        x: part.x - 1,
        y: part.y - 1,
        corners: part.corners,
        color: part.color,
      );
    }
    if (_lines.any((l) => [l.x1, l.y1, l.x2, l.y2].any((at) => at < 1)) ||
        _ornaments.any((o) => o.x < 1 || o.y < 1)) {
      return;
    }
    for (final (i, (:x, :y, :ornament)) in _ornaments.indexed) {
      _ornaments[i] = (x: x - 1, y: y - 1, ornament: ornament);
    }
    for (final (i, line) in _lines.indexed) {
      _lines[i] = (
        x1: line.x1 - 1,
        y1: line.y1 - 1,
        x2: line.x2 - 1,
        y2: line.y2 - 1,
        color: line.color,
      );
    }
  }

  static int _position(XmlStartElementEvent tag, String name) =>
      _whole(tag, name) ?? (throw FormatException('No $name'));

  static int _color(XmlStartElementEvent tag, [String name = 'palindex']) {
    final color = _whole(tag, name) ?? 0;
    if (color < 0 || color > _maxColor) throw FormatException('Bad $name');
    return color;
  }

  static int? _whole(XmlStartElementEvent tag, String name) =>
      _number(tag, name)?.floor();

  /// Null if it's missing or empty.
  static num? _number(XmlStartElementEvent tag, String name) {
    final text = tag.text(name);
    if (text.isEmpty) return null;
    final value = num.tryParse(text.replaceFirst(',', '.'));
    if (value == null || value.abs() > 1e9 || !value.isFinite) {
      throw FormatException('Bad $name', text);
    }
    return value;
  }

  static int? _rgb(String text) {
    final hex = text.startsWith('#') ? text.substring(1) : text;
    return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)
        ? int.parse(hex, radix: 16)
        : null;
  }
}

extension on XmlStartElementEvent {
  /// Empty if it's missing.
  String text(String name) => getAttribute(name)?.trim() ?? '';
}
