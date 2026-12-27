import 'package:bizzilla_format/bizzilla_format.dart';

import 'rgb.dart';
import 'symbol_data.dart';

/// A shape that stands for a colour on a pattern.
class StitchSymbol {
  const StitchSymbol._(this.id, this.character, this.path);

  final String id;

  /// How to write it in the app's symbol font, `BizzillaSymbols.ttf`.
  final String character;

  /// The outline as SVG path data, in a square of 10 by 10.
  final String path;

  /// The symbols to choose from. None is another one turned or mirrored. The
  /// ones that are easiest to tell apart come first.
  static final all = List<StitchSymbol>.unmodifiable(symbolData.map(_read));

  static StitchSymbol _read((String, int, String) data) =>
      StitchSymbol._(data.$1, String.fromCharCode(data.$2), data.$3);

  /// Whether it's a bare character, without a circle or corners around it.
  bool get isPlain => character.codeUnitAt(0) < 0xe000;

  static final _byId = {
    for (final symbol in all.followedBy(olderSymbolData.map(_read)))
      symbol.id: symbol,
  };

  /// Symbol number [index] of Cstitch. Null if it's a blank square, or one of
  /// the few that this app lacks.
  static StitchSymbol? ofCstitch(int index) {
    final id = cstitchSymbols[index % cstitchSymbols.length];
    return switch (index ~/ cstitchSymbols.length) {
      0 => _byId[id],
      1 => _byId['$id-ring'],
      2 => _byId['$id-corners'],
      _ => null,
    };
  }

  /// The symbol of [color], or null if it has none that this app knows.
  static StitchSymbol? of(ChartColor color) => _byId[color.symbol?.id];

  ChartSymbol get forChart => ChartSymbol(id: id, path: path);
}

/// How many characters Cstitch makes its symbols from.
final cstitchSymbolCount = cstitchSymbols.length;

/// Makes a pattern that is ready to stitch from a [draft], by giving every
/// colour a symbol. The most used colours get the plain ones, and among those
/// the darkest get the first.
///
/// Colours that are also in [previous] keep their symbols and threads from
/// there, and the pattern becomes a new state of that one. Otherwise it gets
/// a new ID.
Chart makePattern(Chart draft, {Chart? previous, Fabric? fabric}) {
  if (draft.palette.length > StitchSymbol.all.length) {
    throw ArgumentError('There are more colours than symbols');
  }
  final before = {
    for (final color in previous?.palette ?? const <ChartColor>[])
      if (StitchSymbol.of(color) != null) color.key: color,
  };
  final palette = [
    for (final color in draft.palette) before[color.key] ?? color,
  ];
  final symbols = _fill(palette, draft);
  for (final (i, symbol) in symbols.indexed) {
    if (StitchSymbol.of(palette[i]) == null) {
      palette[i] = palette[i].withSymbol(symbol.forChart);
    }
  }
  return draft.copyWith(
    id: previous?.id ?? newId(),
    revision: previous?.revision ?? 1,
    stage: ChartStage.pattern,
    fabric: fabric ?? previous?.fabric,
    palette: palette,
  );
}

/// The symbol of every colour in [chart]. Those without one that this app
/// knows, such as from a newer version, get one that isn't used yet.
List<StitchSymbol> symbolsOf(Chart chart) => _fill(chart.palette, chart);

List<StitchSymbol> _fill(List<ChartColor> palette, Chart chart) {
  final symbols = [for (final color in palette) StitchSymbol.of(color)];
  final used = symbols.toSet();
  final unused = [
    for (final symbol in StitchSymbol.all)
      if (!used.contains(symbol)) symbol,
  ];
  final counts = [for (final use in chart.countUses()) use.stitches];
  final missing = [
    for (final (i, symbol) in symbols.indexed)
      if (symbol == null) i,
  ];
  missing.sort((a, b) {
    final byCount = counts[b + 1] - counts[a + 1];
    return byCount != 0 ? byCount : a - b;
  });
  final plainCount = unused.where((symbol) => symbol.isPlain).length;
  int byDarkness(int a, int b) {
    int intensity(int i) => Rgb.fromValue(palette[i].color).intensity;
    final difference = intensity(a) - intensity(b);
    return difference != 0 ? difference : a - b;
  }

  final order = [
    ...missing.take(plainCount).toList()..sort(byDarkness),
    ...missing.skip(plainCount).toList()..sort(byDarkness),
  ];
  for (final (at, i) in order.indexed) {
    // Only files from elsewhere can have too many colours. Those share one.
    symbols[i] = at < unused.length ? unused[at] : StitchSymbol.all.last;
  }
  return symbols.cast();
}

/// Gives colour number [index] of the palette another [symbol]. If a second
/// colour has that symbol already, the two change places.
Chart changeSymbol(Chart pattern, int index, StitchSymbol symbol) {
  final palette = [...pattern.palette];
  final old = palette[index].symbol;
  final other = palette.indexWhere((c) => c.symbol?.id == symbol.id);
  if (other >= 0 && old != null) {
    palette[other] = palette[other].withSymbol(old);
  }
  palette[index] = palette[index].withSymbol(symbol.forChart);
  return pattern.copyWith(palette: palette);
}

/// Whether two charts have the same stitches in the same colours.
bool sameStitches(Chart a, Chart b) {
  if (a.width != b.width || a.height != b.height) return false;
  // Colours can have different numbers in each chart.
  List<Object?> keys(Chart chart) => [
    null,
    for (final color in chart.palette) color.key,
  ];
  final (inA, inB) = (keys(a), keys(b));
  final numbers = [for (final key in inA) inB.indexOf(key)];
  for (var i = 0; i < a.cells.length; i++) {
    if (numbers[a.cells[i]] != b.cells[i]) return false;
  }
  return a.partStitches.length == b.partStitches.length &&
      a.backstitches.length == b.backstitches.length &&
      a.ornaments.length == b.ornaments.length &&
      a.partStitches.entries.every(
        (entry) =>
            // Colours that b lacks are -1, and can't be in a square.
            entry.value.colors.every((color) => numbers[color] >= 0) &&
            entry.value.mapped((color) => numbers[color]) ==
                b.partStitches[entry.key],
      ) &&
      a.backstitches.entries.every(
        (entry) => numbers[entry.value] == b.backstitches[entry.key],
      ) &&
      a.ornaments.entries.every(
        (entry) =>
            entry.value.withColor(numbers[entry.value.color]) ==
            b.ornaments[entry.key],
      );
}
