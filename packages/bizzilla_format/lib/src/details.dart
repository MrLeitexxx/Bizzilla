import 'dart:math';

/// The four corners of a square, as [Quarters] counts them.
const topLeft = 0, topRight = 1, bottomLeft = 2, bottomRight = 3;

/// How files write the corners.
const _names = ['tl', 'tr', 'bl', 'br'];

/// What part stitches put in the four quarters of a square: for each corner 0
/// for bare fabric, otherwise the colour's position in the palette plus 1.
///
/// A quarter stitch goes from one corner to the middle. A half stitch covers
/// two opposite quarters, and a three-quarter stitch three.
extension type const Quarters._(int _bits) {
  /// [corners] has a bit for each corner that gets [color].
  Quarters.of(int corners, int color) : this._(_fill(corners, color));

  static const none = Quarters._(0);

  static int _fill(int corners, int color) {
    var bits = 0;
    for (var i = 0; i < 4; i++) {
      if (corners >> i & 1 == 1) bits |= color << 16 * i;
    }
    return bits;
  }

  int operator [](int corner) => _bits >>> 16 * corner & 0xffff;

  bool get isEmpty => _bits == 0;

  List<int> get colors => [for (var i = 0; i < 4; i++) this[i]];

  /// Whether all four have the same colour, which makes it a full stitch.
  bool get isWhole => this[0] != 0 && colors.every((color) => color == this[0]);

  /// This with [color] in the [corners] that have a bit.
  Quarters painted(int corners, int color) {
    final mask = _fill(corners, 0xffff);
    return Quarters._(_bits & ~mask | _fill(corners, color));
  }

  Quarters mapped(int Function(int color) change) {
    var result = none;
    for (var i = 0; i < 4; i++) {
      if (this[i] != 0) result = result.painted(1 << i, change(this[i]));
    }
    return result;
  }

  /// The stitches that this consists of, each with a bit for every corner it
  /// covers. The ones to draw first come first: halves go over quarters.
  List<PartStitch> get stitches {
    final result = <PartStitch>[];
    for (final color in {...colors}..remove(0)) {
      var corners = 0;
      for (var i = 0; i < 4; i++) {
        if (this[i] == color) corners |= 1 << i;
      }
      if (PartStitch._isOne(corners)) {
        result.add(PartStitch(corners, color));
      } else {
        // Two quarters side by side.
        for (var i = 0; i < 4; i++) {
          if (corners >> i & 1 == 1) result.add(PartStitch(1 << i, color));
        }
      }
    }
    return result..sort((a, b) => a._order - b._order);
  }
}

/// One stitch that covers a part of a square.
class PartStitch {
  const PartStitch(this.corners, this.color);

  /// A bit for each corner: `1 << topLeft` and so on.
  final int corners;
  final int color;

  /// The half stitches, like a slash and a backslash.
  static const slash = 1 << topRight | 1 << bottomLeft;
  static const backslash = 1 << topLeft | 1 << bottomRight;

  bool get isHalf => corners == slash || corners == backslash;

  /// Three quarters.
  bool get isLarge => _count == 3;
  bool get isQuarter => _count == 1;

  int get _count {
    var count = 0;
    for (var i = 0; i < 4; i++) {
      count += corners >> i & 1;
    }
    return count;
  }

  static bool _isOne(int corners) {
    final stitch = PartStitch(corners, 1);
    return stitch.isHalf || stitch.isQuarter || stitch._count >= 3;
  }

  // Quarters, then halves. A slash goes over a backslash, as stitchers do.
  int get _order => (isHalf ? 256 : 0) + (corners == slash ? 128 : corners);

  @override
  bool operator ==(Object other) =>
      other is PartStitch && other.corners == corners && other.color == color;

  @override
  int get hashCode => Object.hash(corners, color);

  @override
  String toString() => '${cornersToJson(corners)}: $color';
}

/// Such as `tr bl` for a half stitch.
String cornersToJson(int corners) => [
  for (var i = 0; i < 4; i++)
    if (corners >> i & 1 == 1) _names[i],
].join(' ');

int cornersFromJson(String text) {
  var corners = 0;
  for (final name in text.split(' ')) {
    final corner = _names.indexOf(name);
    if (corner < 0) throw FormatException('Unknown corner', text);
    corners |= 1 << corner;
  }
  return corners;
}

/// Where a backstitch goes. One unit is one square, counted from the top left
/// corner of the chart. The two directions of a line are equal.
class StitchLine {
  factory StitchLine(num x1, num y1, num x2, num y2) {
    final swap = y1 > y2 || y1 == y2 && x1 > x2;
    return swap
        ? StitchLine._(_plain(x2), _plain(y2), _plain(x1), _plain(y1))
        : StitchLine._(_plain(x1), _plain(y1), _plain(x2), _plain(y2));
  }

  const StitchLine._(this.x1, this.y1, this.x2, this.y2);

  factory StitchLine.fromJson(List<Object?> json) => switch (json) {
    [final num x1, final num y1, final num x2, final num y2] => StitchLine(
      x1,
      y1,
      x2,
      y2,
    ),
    _ => throw FormatException('Bad backstitch', json),
  };

  /// Whole numbers without a decimal point, which keeps files small.
  static num _plain(num value) =>
      value.isFinite && value == value.truncate() ? value.truncate() : value;

  final num x1, y1, x2, y2;

  double get length => sqrt(pow(x2 - x1, 2) + pow(y2 - y1, 2));

  bool fits(int width, int height) =>
      [x1, x2].every((x) => x >= 0 && x <= width) &&
      [y1, y2].every((y) => y >= 0 && y <= height) &&
      (x1 != x2 || y1 != y2);

  List<num> toJson() => [x1, y1, x2, y2];

  /// Row by row.
  static int compare(StitchLine a, StitchLine b) {
    for (final (p, q) in [(a.y1, b.y1), (a.x1, b.x1), (a.y2, b.y2)]) {
      if (p != q) return p.compareTo(q);
    }
    return a.x2.compareTo(b.x2);
  }

  @override
  bool operator ==(Object other) =>
      other is StitchLine &&
      other.x1 == x1 &&
      other.y1 == y1 &&
      other.x2 == x2 &&
      other.y2 == y2;

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);

  @override
  String toString() => '($x1, $y1) - ($x2, $y2)';
}

/// A place on the chart, which can be on the edge of a square or a corner. One
/// unit is one square, counted from the top left corner of the chart.
class StitchPoint {
  StitchPoint(num x, num y)
    : x = StitchLine._plain(x),
      y = StitchLine._plain(y);

  factory StitchPoint.fromJson(Object? json) => switch (json) {
    [final num x, final num y] => StitchPoint(x, y),
    _ => throw FormatException('Bad point', json),
  };

  final num x, y;

  bool fits(int width, int height) =>
      x >= 0 && x <= width && y >= 0 && y <= height;

  List<num> toJson() => [x, y];

  /// Row by row.
  static int compare(StitchPoint a, StitchPoint b) =>
      a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x);

  @override
  bool operator ==(Object other) =>
      other is StitchPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

/// What can be put on a chart at one point. Files write these names.
enum OrnamentKind {
  /// A French knot.
  knot,
  bead,
}

/// A French knot or a bead.
class Ornament {
  const Ornament(this.kind, this.color, {this.size});

  final OrnamentKind kind;

  /// The position of its colour in the palette plus 1.
  final int color;

  /// How large a bead is, in millimetres. Null if the pattern doesn't say.
  final num? size;

  Ornament withColor(int color) => Ornament(kind, color, size: size);

  /// [size] as it's in a file. Throws a [FormatException] if it's impossible.
  static num? checkSize(Object? size) => switch (size) {
    null => null,
    final num size when size > 0 && size <= 1000 => StitchLine._plain(size),
    _ => throw FormatException('Bad size', size),
  };

  @override
  bool operator ==(Object other) =>
      other is Ornament &&
      other.kind == kind &&
      other.color == color &&
      other.size == size;

  @override
  int get hashCode => Object.hash(kind, color, size);

  @override
  String toString() => '${kind.name}${size ?? ''}: $color';
}

/// How much one colour is used.
class ColorUse {
  /// The number of whole stitches, and of stitches that cover a part.
  int full = 0, parts = 0;

  /// How many quarters of a square the part stitches cover.
  int quarters = 0;

  /// The number of backstitches, and their length in squares.
  int lines = 0;
  double length = 0;

  /// The number of French knots, and of beads.
  int knots = 0, beads = 0;

  bool get isUsed => full + parts + lines + knots + beads > 0;

  /// All stitches except backstitches and French knots.
  int get stitches => full + parts;

  void add(ColorUse other) {
    full += other.full;
    parts += other.parts;
    quarters += other.quarters;
    lines += other.lines;
    length += other.length;
    knots += other.knots;
    beads += other.beads;
  }

  /// How each colour is used. The first item is for bare fabric.
  static List<ColorUse> count(
    int colorCount,
    List<int> cells,
    Map<int, Quarters> partStitches,
    Map<StitchLine, int> backstitches,
    Map<StitchPoint, Ornament> ornaments,
  ) {
    final uses = List.generate(colorCount + 1, (_) => ColorUse());
    for (final cell in cells) {
      uses[cell].full++;
    }
    for (final quarters in partStitches.values) {
      for (final stitch in quarters.stitches) {
        uses[stitch.color].parts++;
        uses[stitch.color].quarters += stitch._count;
      }
    }
    for (final MapEntry(key: line, value: color) in backstitches.entries) {
      uses[color].lines++;
      uses[color].length += line.length;
    }
    for (final Ornament(:kind, :color) in ornaments.values) {
      switch (kind) {
        case OrnamentKind.knot:
          uses[color].knots++;
        case OrnamentKind.bead:
          uses[color].beads++;
      }
    }
    return uses;
  }
}
