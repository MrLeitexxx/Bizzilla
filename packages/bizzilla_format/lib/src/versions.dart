import 'ids.dart';
import 'json.dart';

/// The photo in fewer colours, and the charts made from that.
class ColorVersion {
  ColorVersion({
    required this.id,
    this.hidden = false,
    this.brand,
    this.count,
    this.picked = const [],
    required this.colors,
    this.squareVersions = const [],
    this.extra = const {},
  });

  factory ColorVersion.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return ColorVersion(
      id: checkId(o.map['id']),
      hidden: o.get('hidden'),
      brand: o.get('brand'),
      count: o.map['count'] == null ? null : o.integer('count'),
      picked: o.list('picked', colorFromJson),
      colors: o.list('colors', colorFromJson),
      squareVersions: o.list('squareVersions', SquareVersion.fromJson),
      extra: o.without(const {
        'id', 'hidden', 'brand', 'count', //
        'picked', 'colors', 'squareVersions',
      }),
    );
  }

  final String id;

  /// Removed by the user, and kept only for the charts made from it.
  final bool hidden;

  /// The brand of the threads, such as `DMC`, or null for free colours.
  final String? brand;

  /// The number of colours asked for, or null for all threads of [brand].
  final int? count;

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
    'hidden': hidden,
    'brand': brand,
    'count': count,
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
    this.hidden = false,
    required this.squareSize,
    this.rule = SquareRule.median,
    required this.chartId,
    this.patternIds = const [],
    this.extra = const {},
  });

  factory SquareVersion.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return SquareVersion(
      id: checkId(o.map['id']),
      hidden: o.get('hidden'),
      squareSize: o.integer('squareSize', min: 1),
      rule: o.name('rule', SquareRule.values),
      chartId: checkId(o.map['chart']),
      patternIds: o.list('patterns', checkId),
      extra: o.without(const {
        'id', 'hidden', 'squareSize', 'rule', 'chart', 'patterns', //
      }),
    );
  }

  final String id;
  final bool hidden;

  /// The width of one stitch in pixels of the photo.
  final int squareSize;
  final SquareRule rule;

  /// The chart with the user's edits.
  final String chartId;

  /// Charts made from that one, with symbols.
  final List<String> patternIds;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'hidden': hidden,
    'squareSize': squareSize,
    'rule': rule.name,
    'chart': chartId,
    'patterns': patternIds,
  };
}
