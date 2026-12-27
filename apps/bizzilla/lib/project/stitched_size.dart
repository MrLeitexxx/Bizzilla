import 'dart:math';
import 'dart:ui' show PlatformDispatcher;

import 'package:bizzilla_format/bizzilla_format.dart'
    show ColorUse, maxChartSquares;

import '../l10n/texts.dart';
import 'storage.dart';

/// The size of a pattern in stitches.
class StitchedSize {
  const StitchedSize(this.width, this.height);

  /// Pixels that don't fill a whole square are left out.
  StitchedSize.of(int photoWidth, int photoHeight, int squareSize)
    : this(photoWidth ~/ squareSize, photoHeight ~/ squareSize);

  /// [width] stitches wide, and as tall as the photo then is. At most one
  /// stitch per pixel.
  factory StitchedSize.withWidth(int photoWidth, int photoHeight, int width) {
    final columns = width.clamp(1, photoWidth);
    final rows = (photoHeight * columns / photoWidth).round();
    return StitchedSize(columns, rows.clamp(1, photoHeight));
  }

  factory StitchedSize.withHeight(int photoWidth, int photoHeight, int height) {
    final turned = StitchedSize.withWidth(photoHeight, photoWidth, height);
    return StitchedSize(turned.height, turned.width);
  }

  final int width, height;

  bool get isPossible =>
      width > 0 && height > 0 && width * height <= maxChartSquares;

  @override
  String toString() => '$width × $height';
}

enum LengthUnit {
  inch([7, 10, 11, 12, 14, 16, 18, 20, 22, 24, 25, 28], 14),
  cm([2.4, 4.4, 5.5, 7], 5.5);

  const LengthUnit(this.counts, this.usualCount);

  /// For after a length.
  String get symbol => this == inch ? texts.inchSymbol : 'cm';

  /// For after “per”.
  String get label => this == inch ? texts.inch : 'cm';

  /// The usual fabrics, in stitches per unit.
  final List<double> counts;
  final double usualCount;
}

/// The fabric that is stitched on.
class Fabric {
  const Fabric(this.unit, this.count);

  /// The one chosen last time. Starts with what is usual in the user's country.
  factory Fabric.load(Storage storage) {
    final country = PlatformDispatcher.instance.locale.countryCode;
    final unit =
        LengthUnit.values.asNameMap()[storage.get<String>('unit')] ??
        (country == 'US' ? LengthUnit.inch : LengthUnit.cm);
    final count = storage.get<num>('fabricCount')?.toDouble();
    return Fabric(
      unit,
      count != null && count > 0 && count <= maxCount ? count : unit.usualCount,
    );
  }

  Future<void> save(Storage storage) async {
    await storage.set('unit', unit.name);
    await storage.set('fabricCount', count);
  }

  /// The fabric that a file names, in the same unit as this one. If it's
  /// nearly the same as one of the usual fabrics, it's that one.
  Fabric withCountPerInch(num countPerInch) {
    final count = unit == LengthUnit.cm ? countPerInch / 2.54 : countPerInch;
    return Fabric(
      unit,
      unit.counts
              .where((usual) => (usual - count).abs() < usual * 0.02)
              .firstOrNull ??
          ((count * 100).round() / 100).clamp(0.01, maxCount),
    );
  }

  static const maxCount = 99.5;

  /// How files store it.
  double get countPerInch => unit == LengthUnit.cm ? count * 2.54 : count;

  final LengthUnit unit;

  /// Stitches per [unit].
  final double count;

  /// How wide or tall [stitches] stitches are.
  double lengthOf(int stitches) => stitches / count;

  String describe(StitchedSize size) =>
      '${formatNumber(lengthOf(size.width))} × '
      '${formatNumber(lengthOf(size.height))} ${unit.symbol}';

  /// How many stitches come nearest to [length]. At least one.
  int stitchesFor(double length) => max(1, (length * count).round());
}

/// How many full stitches take about as much thread as [use]. Backstitches are
/// made with one strand instead of two. A French knot needs about two
/// centimetres, and beads aren't made of thread.
double threadFor(ColorUse use) {
  const perSquare = 1 / (2 * sqrt2 + 2);
  return use.full + use.quarters / 4 + use.length * perSquare + use.knots * 2;
}

/// About how many skeins [stitches] need, on fabric with [countPerInch]
/// stitches per inch. For two of the six strands of a skein of 8 metres.
int skeinsFor(num stitches, double countPerInch) {
  final square = 0.0254 / countPerInch;
  // Two diagonals on the front, and two sides on the back.
  final perStitch = (2 * sqrt2 + 2) * square;
  // Threads are also started, finished and cut before they run out.
  const spare = 1.35;
  return (stitches * perStitch * spare / (8 * 3)).ceil();
}

/// How large [size] is on the user's fabric, or on one with [countPerInch], in
/// the unit that the user chose.
String describeOnFabric(
  Storage storage,
  StitchedSize size, [
  double? countPerInch,
]) {
  final chosen = Fabric.load(storage);
  final unit = chosen.unit;
  final fabric = countPerInch == null
      ? chosen
      : Fabric(
          unit,
          unit == LengthUnit.cm ? countPerInch / 2.54 : countPerInch,
        );
  return texts.sizeOnFabric(
    fabric.describe(size),
    formatNumber(fabric.count),
    unit.label,
  );
}

/// With one decimal, unless that is zero.
String formatNumber(double value) {
  final text = value.toStringAsFixed(1);
  return text.endsWith('.0')
      ? text.substring(0, text.length - 2)
      : text.replaceFirst('.', texts.decimalPoint);
}

/// Reads what the user typed. Many countries write a comma for the decimal
/// point.
double? parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));
