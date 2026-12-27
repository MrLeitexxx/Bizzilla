import 'dart:typed_data';

import 'details.dart';
import 'ids.dart';
import 'json.dart';

/// The most squares a chart can have. A limit keeps damaged files from using
/// up all memory.
const maxChartSquares = 1 << 25;

/// How far along a chart is.
enum ChartStage {
  /// Still being edited. Colours may not have symbols yet.
  draft,

  /// Ready to stitch.
  pattern,
}

/// A finished grid of stitches: everything needed to stitch it.
class Chart {
  Chart({
    required this.id,
    this.revision = 1,
    this.title = '',
    this.stage = ChartStage.draft,
    required this.width,
    required this.height,
    this.fabric = const Fabric(),
    required this.palette,
    required this.cells,
    this.partStitches = const {},
    this.backstitches = const {},
    this.ornaments = const {},
    this.otherOrnaments = const [],
    this.extra = const {},
  }) {
    checkId(id);
    if (width < 1 || height < 1 || width * height > maxChartSquares) {
      throw FormatException('Bad chart size: $width x $height');
    }
    if (cells.length != width * height) {
      throw FormatException('${cells.length} squares in $width x $height');
    }
    if (palette.length >= 0xffff) throw const FormatException('Many colours');
    if (cells.any((cell) => cell > palette.length)) {
      throw const FormatException('A stitch has an unknown colour');
    }
    partStitches.forEach((cell, quarters) {
      if (cell < 0 ||
          cell >= cells.length ||
          quarters.colors.any((color) => color > palette.length)) {
        throw const FormatException('Bad part stitch');
      }
    });
    backstitches.forEach((line, color) {
      if (!line.fits(width, height) || color < 1 || color > palette.length) {
        throw FormatException('Bad backstitch: $line');
      }
    });
    ornaments.forEach((point, ornament) {
      if (!point.fits(width, height) ||
          ornament.color < 1 ||
          ornament.color > palette.length) {
        throw FormatException('Bad knot or bead: $point');
      }
    });
  }

  factory Chart.fromJson(Object? json) {
    final o = JsonObject.from(json);
    final width = o.integer('width', min: 1, max: maxChartSquares);
    final height = o.integer('height', min: 1, max: maxChartSquares ~/ width);
    final rows = o.get<List<Object?>>('fullStitches');
    if (rows.length != height) {
      throw FormatException('${rows.length} rows instead of $height');
    }
    final cells = Uint16List(width * height);
    for (final (y, row) in rows.indexed) {
      var x = 0;
      for (final run in row is List ? row : const [null]) {
        if (run case [final int count, final int color]
            when count > 0 &&
                count <= width - x &&
                color >= 0 &&
                color <= 0xffff) {
          cells.fillRange(y * width + x, y * width + x + count, color);
          x += count;
        } else {
          throw FormatException('Bad stitches in row $y', run);
        }
      }
      if (x != width) throw FormatException('Row $y has $x squares');
    }
    final palette = o.list('palette', JsonObject.from);
    for (final (i, item) in palette.indexed) {
      if (item.integer('index') != i + 1) {
        throw const FormatException('Palette numbers must be 1, 2, 3...');
      }
    }
    final colors = [for (final item in palette) ChartColor.fromJson(item.map)];
    if (cells.any((cell) => cell > colors.length)) {
      throw const FormatException('A stitch has an unknown colour');
    }
    final details = _readDetails(o, colors, width, height);
    return Chart(
      id: checkId(o.map['id']),
      revision: o.integer('revision', min: 1),
      title: o.get<String?>('title') ?? '',
      stage: o.name('stage', ChartStage.values),
      width: width,
      height: height,
      fabric: Fabric.fromJson(o.map['fabric']),
      palette: colors,
      cells: cells,
      partStitches: details.partStitches,
      backstitches: details.backstitches,
      ornaments: details.ornaments,
      otherOrnaments: details.others,
      extra: o.without(const {
        'id', 'revision', 'title', 'stage', 'width', 'height', //
        'fabric', 'palette', 'fullStitches',
        'partStitches', 'backstitches', 'ornaments',
      }),
    );
  }

  /// Everything but full stitches names its own colour and thread, because
  /// older versions list only the colours of what they know when they save.
  /// Colours that [palette] lacks are added to it.
  static ({
    Map<int, Quarters> partStitches,
    Map<StitchLine, int> backstitches,
    Map<StitchPoint, Ornament> ornaments,
    List<Object?> others,
  })
  _readDetails(
    JsonObject chart,
    List<ChartColor> palette,
    int width,
    int height,
  ) {
    final partStitches = <int, Quarters>{};
    final backstitches = <StitchLine, int>{};
    final ornaments = <StitchPoint, Ornament>{};
    final others = <Object?>[];
    int numberOf(JsonObject group, Set<String> others) {
      final color = ChartColor.fromJson(group.without(others));
      final known = palette.indexWhere((other) => other.key == color.key);
      if (known >= 0) return known + 1;
      final symbolTaken = palette.any((c) => c.symbol?.id == color.symbol?.id);
      palette.add(
        symbolTaken
            ? ChartColor(
                color: color.color,
                threads: color.threads,
                extra: color.extra,
              )
            : color,
      );
      return palette.length;
    }

    for (final group in chart.list('partStitches', JsonObject.from)) {
      final color = numberOf(group, const {'stitches'});
      for (final item in group.get<List<Object?>>('stitches')) {
        if (item case [final int x, final int y, final String corners]
            when x >= 0 && x < width && y >= 0 && y < height) {
          partStitches.update(
            y * width + x,
            (old) => old.painted(cornersFromJson(corners), color),
            ifAbsent: () => Quarters.of(cornersFromJson(corners), color),
          );
        } else {
          throw FormatException('Bad part stitch', item);
        }
      }
    }
    for (final group in chart.list('backstitches', JsonObject.from)) {
      final color = numberOf(group, const {'lines'});
      for (final item in group.get<List<Object?>>('lines')) {
        final line = StitchLine.fromJson(item is List ? item : const []);
        backstitches[line] = color;
      }
    }
    for (final item in chart.get<List<Object?>?>('ornaments') ?? const []) {
      final group = item is Map<String, Object?> ? JsonObject.from(item) : null;
      final kind = OrnamentKind.values.asNameMap()[group?.map['kind']];
      if (group == null || kind == null) {
        others.add(item);
        continue;
      }
      final ornament = Ornament(
        kind,
        numberOf(group, const {'kind', 'size', 'points'}),
        size: Ornament.checkSize(group.map['size']),
      );
      for (final point in group.get<List<Object?>>('points')) {
        ornaments[StitchPoint.fromJson(point)] = ornament;
      }
    }
    return (
      partStitches: partStitches,
      backstitches: backstitches,
      ornaments: ornaments,
      others: others,
    );
  }

  final String id;

  /// Goes up by one whenever a saved chart has changed. See [revisedFrom].
  final int revision;
  final String title;
  final ChartStage stage;
  final int width;
  final int height;
  final Fabric fabric;
  final List<ChartColor> palette;

  /// For each square, row by row: 0 for bare fabric, otherwise the colour's
  /// position in [palette] plus 1.
  final Uint16List cells;

  /// The squares with part stitches, by their position in [cells]. Those are
  /// normally bare there. If not, the part stitches go on top.
  final Map<int, Quarters> partStitches;

  /// The colour of each line, as its position in [palette] plus 1.
  final Map<StitchLine, int> backstitches;

  /// French knots and beads.
  final Map<StitchPoint, Ornament> ornaments;

  /// Kinds of ornaments that this version doesn't know, kept as they are.
  final List<Object?> otherOrnaments;

  /// Unknown fields, kept as they are.
  final Map<String, Object?> extra;

  /// How each colour is used. The first item is for bare fabric.
  List<ColorUse> countUses() => ColorUse.count(
    palette.length,
    cells,
    partStitches,
    backstitches,
    ornaments,
  );

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'revision': revision,
    'title': title,
    'stage': stage.name,
    'width': width,
    'height': height,
    'fabric': fabric.toJson(),
    'palette': [
      for (final (i, color) in palette.indexed)
        {'index': i + 1, ...color.toJson()},
    ],
    'fullStitches': [for (var y = 0; y < height; y++) _row(y)],
    'partStitches': _partGroups(),
    'backstitches': _lineGroups(),
    'ornaments': [..._ornamentGroups(), ...otherOrnaments],
  };

  List<Map<String, Object?>> _partGroups() {
    final stitches = <int, List<Object?>>{};
    for (final cell in partStitches.keys.toList()..sort()) {
      for (final stitch in partStitches[cell]!.stitches) {
        (stitches[stitch.color] ??= []).add([
          cell % width,
          cell ~/ width,
          cornersToJson(stitch.corners),
        ]);
      }
    }
    return [
      for (final color in stitches.keys.toList()..sort())
        {...palette[color - 1].toJson(), 'stitches': stitches[color]},
    ];
  }

  List<Map<String, Object?>> _lineGroups() {
    final lines = <int, List<Object?>>{};
    for (final line in backstitches.keys.toList()..sort(StitchLine.compare)) {
      (lines[backstitches[line]!] ??= []).add(line.toJson());
    }
    return [
      for (final color in lines.keys.toList()..sort())
        {...palette[color - 1].toJson(), 'lines': lines[color]},
    ];
  }

  List<Map<String, Object?>> _ornamentGroups() {
    final points = <Ornament, List<Object?>>{};
    for (final point in ornaments.keys.toList()..sort(StitchPoint.compare)) {
      (points[ornaments[point]!] ??= []).add(point.toJson());
    }
    final order = points.keys.toList()
      ..sort((a, b) {
        if (a.color != b.color) return a.color - b.color;
        if (a.kind != b.kind) return a.kind.index - b.kind.index;
        return (a.size ?? 0).compareTo(b.size ?? 0);
      });
    return [
      for (final ornament in order)
        {
          ...palette[ornament.color - 1].toJson(),
          'kind': ornament.kind.name,
          'size': ?ornament.size,
          'points': points[ornament],
        },
    ];
  }

  List<List<int>> _row(int y) {
    final runs = <List<int>>[];
    for (var i = y * width; i < (y + 1) * width; i++) {
      if (runs.isNotEmpty && runs.last[1] == cells[i]) {
        runs.last[0]++;
      } else {
        runs.add([1, cells[i]]);
      }
    }
    return runs;
  }

  /// This chart with the right revision for replacing [saved]: the same one if
  /// nothing differs, otherwise the next.
  Chart revisedFrom(Chart saved) {
    if (saved.id != id) throw ArgumentError('Not the same chart');
    final now = withRevision(saved.revision);
    final same = _sameJson(now.toJson(), saved.toJson());
    return same ? now : withRevision(saved.revision + 1);
  }

  Chart withRevision(int revision) => copyWith(revision: revision);

  Chart copyWith({
    String? id,
    int? revision,
    String? title,
    ChartStage? stage,
    Fabric? fabric,
    List<ChartColor>? palette,
  }) => Chart(
    id: id ?? this.id,
    revision: revision ?? this.revision,
    title: title ?? this.title,
    stage: stage ?? this.stage,
    width: width,
    height: height,
    fabric: fabric ?? this.fabric,
    palette: palette ?? this.palette,
    cells: cells,
    partStitches: partStitches,
    backstitches: backstitches,
    ornaments: ornaments,
    otherOrnaments: otherOrnaments,
    extra: extra,
  );
}

bool _sameJson(Object? a, Object? b) => switch ((a, b)) {
  (final Map<Object?, Object?> a, final Map<Object?, Object?> b) =>
    a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _sameJson(a[k], b[k])),
  (final List<Object?> a, final List<Object?> b) =>
    a.length == b.length &&
        a.indexed.every((item) => _sameJson(item.$2, b[item.$1])),
  _ => a == b,
};

class Fabric {
  const Fabric({
    this.name = 'Aida',
    this.countPerInch = 14,
    this.color = 0xffffff,
    this.extra = const {},
  });

  factory Fabric.fromJson(Object? json) {
    final o = JsonObject.from(json);
    final count = o.get<num>('countPerInch');
    if (!(count > 0 && count <= 1000)) {
      throw FormatException('Bad fabric count: $count');
    }
    return Fabric(
      name: o.get('name'),
      countPerInch: count,
      color: colorFromJson(o.map['color']),
      extra: o.without(const {'name', 'countPerInch', 'color'}),
    );
  }

  final String name;
  final num countPerInch;

  /// Written as `0xRRGGBB`.
  final int color;
  final Map<String, Object?> extra;

  Fabric withColor(int color) => Fabric(
    name: name,
    countPerInch: countPerInch,
    color: color,
    extra: extra,
  );

  Map<String, Object?> toJson() => {
    ...extra,
    'name': name,
    'countPerInch': countPerInch,
    'color': colorToJson(color),
  };
}

/// A colour of a chart, with the threads to stitch it with.
class ChartColor {
  const ChartColor({
    required this.color,
    this.threads = const [],
    this.symbol,
    this.extra = const {},
  });

  factory ChartColor.fromJson(Object? json) {
    final o = JsonObject.from(json);
    final symbol = o.map['symbol'];
    return ChartColor(
      color: colorFromJson(o.map['color']),
      threads: o.list('threads', ChartThread.fromJson),
      symbol: symbol == null ? null : ChartSymbol.fromJson(symbol),
      extra: o.without(const {'index', 'color', 'threads', 'symbol'}),
    );
  }

  /// How it looks on screen, written as `0xRRGGBB`.
  final int color;

  /// More than one for a blend. Empty for a colour that isn't a known thread.
  final List<ChartThread> threads;
  final ChartSymbol? symbol;
  final Map<String, Object?> extra;

  /// What makes two colours the same for a stitcher.
  Object get key =>
      (color, threads.map((t) => '${t.brand} ${t.code}').join('+'));

  ChartColor withSymbol(ChartSymbol symbol) =>
      ChartColor(color: color, threads: threads, symbol: symbol, extra: extra);

  Map<String, Object?> toJson() => {
    ...extra,
    'threads': [for (final thread in threads) thread.toJson()],
    'color': colorToJson(color),
    if (symbol case final symbol?) 'symbol': symbol.toJson(),
  };
}

class ChartThread {
  const ChartThread({
    required this.brand,
    required this.code,
    this.name = '',
    this.strands = 2,
    this.extra = const {},
  });

  factory ChartThread.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return ChartThread(
      brand: o.get('brand'),
      code: o.get('code'),
      name: o.get<String?>('name') ?? '',
      strands: o.integer('strands', min: 1, max: 100),
      extra: o.without(const {'brand', 'code', 'name', 'strands'}),
    );
  }

  /// Such as `DMC`. Empty if a file from another program doesn't say.
  final String brand;

  /// Such as `310`. Not always a number.
  final String code;

  /// Such as `DMC 310`.
  String get number => '$brand $code'.trim();
  final String name;
  final int strands;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {
    ...extra,
    'brand': brand,
    'code': code,
    'name': name,
    'strands': strands,
  };
}

/// The shape that stands for a colour on the chart.
class ChartSymbol {
  const ChartSymbol({
    required this.id,
    required this.path,
    this.extra = const {},
  });

  factory ChartSymbol.fromJson(Object? json) {
    final o = JsonObject.from(json);
    return ChartSymbol(
      id: o.get('id'),
      path: o.get('path'),
      extra: o.without(const {'id', 'path'}),
    );
  }

  final String id;

  /// The outline as SVG path data, in a square of 10 by 10.
  final String path;
  final Map<String, Object?> extra;

  Map<String, Object?> toJson() => {...extra, 'id': id, 'path': path};
}
