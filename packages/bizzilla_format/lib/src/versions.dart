import 'ids.dart';
import 'json.dart';

/// How the nearest colour is found.
enum ColorMatching {
  /// By the differences in red, green and blue, as Cstitch does.
  classic,

  /// By how different the colours look to people (OKLab).
  natural,
}

/// The photo in fewer colours, and the charts made from that.
class ColorVersion {
  ColorVersion({
    required this.id,
    required this.number,
    this.hidden = false,
    this.brand,
    this.count,
    this.matching = ColorMatching.classic,
    this.picked = const [],
    required this.colors,
    this.squareVersions = const [],
    this.extra = const {},
  });

  factory ColorVersion.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return ColorVersion(
      id: checkId(o.map['id']),
      number: o.integer('number'),
      hidden: o.get('hidden'),
      brand: o.get('brand'),
      count: o.map['count'] == null ? null : o.integer('count'),
      matching: o.name('matching', ColorMatching.values),
      picked: o.list('picked', colorFromJson),
      colors: o.list('colors', colorFromJson),
      squareVersions: o.list('squareVersions', SquareVersion.fromJson),
      extra: o.without(const {
        'id', 'number', 'hidden', 'brand', 'count', 'matching', //
        'picked', 'colors', 'squareVersions',
      }),
    );
  }

  final String id;

  /// For telling versions apart on screen.
  final int number;

  /// Removed by the user, and kept only for the charts made from it.
  final bool hidden;

  /// The brand of the threads, such as `DMC`, or null for free colours.
  final String? brand;

  /// The number of colours asked for, or null for all threads of [brand].
  final int? count;

  final ColorMatching matching;

  /// The colours the user chose, written as `0xRRGGBB`.
  final List<int> picked;

  /// All colours the photo was matched with. The order matters: if two are
  /// equally near, the first one wins.
  final List<int> colors;
  final List<SquareVersion> squareVersions;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'number': number,
    'hidden': hidden,
    'brand': brand,
    'count': count,
    'matching': matching.name,
    'picked': [...picked.map(colorToJson)],
    'colors': [...colors.map(colorToJson)],
    'squareVersions': [for (final v in squareVersions) v.toJson()],
  };
}

/// How the colour of a square is decided.
enum SquareRule { median, mostCommon }

/// A [ColorVersion] divided into stitches, and the patterns made from that.
class SquareVersion {
  SquareVersion({
    required this.id,
    required this.number,
    this.hidden = false,
    required this.squareSize,
    this.exact = false,
    this.rule = SquareRule.median,
    required this.chartId,
    this.patterns = const [],
    this.extra = const {},
  });

  factory SquareVersion.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return SquareVersion(
      id: checkId(o.map['id']),
      number: o.integer('number'),
      hidden: o.get('hidden'),
      squareSize: o.integer('squareSize', min: 1),
      exact: o.map['exact'] == true,
      rule: o.name('rule', SquareRule.values),
      chartId: checkId(o.map['chart']),
      patterns: o.list('patterns', PatternVersion.fromJson),
      extra: o.without(const {
        'id',
        'number',
        'hidden',
        'squareSize',
        'exact',
        'rule',
        'chart',
        'patterns',
      }),
    );
  }

  final String id;

  /// For telling versions apart on screen.
  final int number;
  final bool hidden;

  /// The width of one stitch in pixels of the photo. Rounded down if [exact].
  final int squareSize;

  /// Whether the chart covers the whole photo evenly, instead of in squares of
  /// [squareSize]. Column x then starts at pixel x × photo width ÷ columns,
  /// rounded down, and rows work the same way. Since version 1.1.
  final bool exact;
  final SquareRule rule;

  /// The chart with the user's edits.
  final String chartId;

  /// Charts made from that one, with symbols.
  final List<PatternVersion> patterns;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'number': number,
    'hidden': hidden,
    'squareSize': squareSize,
    if (exact) 'exact': true,
    'rule': rule.name,
    'chart': chartId,
    'patterns': [for (final p in patterns) p.toJson()],
  };
}

/// A chart with symbols, made from a [SquareVersion] and ready to stitch.
class PatternVersion {
  PatternVersion({
    required this.number,
    required this.chartId,
    this.extra = const {},
  });

  factory PatternVersion.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return PatternVersion(
      number: o.integer('number'),
      chartId: checkId(o.map['chart']),
      extra: o.without(const {'number', 'chart'}),
    );
  }

  /// For telling versions apart on screen.
  final int number;
  final String chartId;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
    ...extra,
    'number': number,
    'chart': chartId,
  };
}
