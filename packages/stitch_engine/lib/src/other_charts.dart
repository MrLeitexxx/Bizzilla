import 'package:bizzilla_format/bizzilla_format.dart';

import 'chart_convert.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'threads.dart';

/// Prepares a chart from another program for the editor.
///
/// Every program shows threads in slightly different colours. Those that
/// this app knows get the ones that it uses, so that they are the same thread
/// as in its own lists. A colour that the file has twice becomes one, and those
/// without a stitch are left out.
Chart chartFromElsewhere(Chart chart) {
  final palette = <ChartColor>[];
  final numbers = <StitchColor, int>{};
  // The new number of every colour, and 0 for bare fabric.
  final changes = [0];
  final usual = _guessBrand(chart.palette);
  final uses = chart.countUses();
  for (final (i, color) in chart.palette.indexed) {
    if (!uses[i + 1].isUsed) {
      changes.add(0);
      continue;
    }
    final known = _known(color, usual);
    changes.add(
      numbers.putIfAbsent(toStitchColor(known), () {
        palette.add(known);
        return palette.length;
      }),
    );
  }
  final cells = chart.cells.sublist(0);
  for (var i = 0; i < cells.length; i++) {
    cells[i] = changes[cells[i]];
  }
  final partStitches = <int, Quarters>{};
  chart.partStitches.forEach((cell, old) {
    final quarters = old.mapped((color) => changes[color]);
    if (quarters.isWhole) {
      // It was divided between two colours that are the same.
      cells[cell] = quarters[topLeft];
    } else {
      partStitches[cell] = quarters;
    }
  });
  return Chart(
    id: chart.id,
    title: chart.title,
    width: chart.width,
    height: chart.height,
    fabric: chart.fabric,
    palette: palette,
    cells: cells,
    partStitches: partStitches,
    backstitches: chart.backstitches.map(
      (line, color) => MapEntry(line, changes[color]),
    ),
    ornaments: chart.ornaments.map(
      (point, o) => MapEntry(point, o.withColor(changes[o.color])),
    ),
    otherOrnaments: chart.otherOrnaments,
    extra: chart.extra,
  );
}

ChartColor _known(ChartColor color, ThreadBrand usual) {
  if (color.threads.length != 1) return color;
  final written = color.threads.single;
  final Thread? thread;
  if (written.brand.isEmpty) {
    final guess = _find(usual, written.code);
    thread = guess != null && _isNear(guess.color, Rgb.fromValue(color.color))
        ? guess
        : null;
  } else {
    final brand = ThreadBrand.values
        .where((b) => b.label == written.brand)
        .firstOrNull;
    thread = brand == null ? null : _find(brand, written.code);
  }
  if (thread == null) return color;
  // A few threads look the same on screen. The colour finds only the first.
  if (StitchColor(thread.color, thread.brand).thread != thread) return color;
  return ChartColor(
    color: thread.color.value,
    threads: [
      ChartThread(
        brand: thread.brand.label,
        code: thread.code,
        name: thread.name,
        strands: written.strands,
      ),
    ],
  );
}

/// Some programs leave out the brand, but patterns rarely mix them. This is the
/// one whose threads have the numbers and the colours in the file.
ThreadBrand _guessBrand(List<ChartColor> palette) {
  int fitting(ThreadBrand brand) => palette.where((color) {
    if (color.threads case [ChartThread(brand: '', :final code)]) {
      final thread = _find(brand, code);
      return thread != null &&
          _isNear(thread.color, Rgb.fromValue(color.color));
    }
    return false;
  }).length;
  // The first is the most common brand, so it wins if others fit as well.
  final counts = {for (final b in ThreadBrand.values) b: fitting(b)};
  return ThreadBrand.values.reduce((a, b) => counts[b]! > counts[a]! ? b : a);
}

/// Whether both could be the same thread, as shown by different programs.
bool _isNear(Rgb a, Rgb b) {
  final (red, green, blue) = (a.r - b.r, a.g - b.g, a.b - b.b);
  return red * red + green * green + blue * blue < 100 * 100;
}

Thread? _find(ThreadBrand brand, String code) => (_byCode[brand] ??= {
  for (final thread in ThreadList.of(brand).threads.reversed)
    _plain(thread.code): thread,
})[_plain(code)];

final _byCode = <ThreadBrand, Map<String, Thread>>{};

/// Programs write `ECRU`, `Blanc` and `01` too.
String _plain(String code) {
  final plain = code.toLowerCase().replaceFirst(RegExp('^0+(?=[0-9])'), '');
  return plain == 'blanc' ? 'white' : plain;
}
