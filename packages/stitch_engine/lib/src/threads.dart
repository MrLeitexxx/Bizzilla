import 'match_colors.dart';
import 'rgb.dart';
import 'thread_data.dart';

enum ThreadBrand {
  dmc('DMC'),
  anchor('Anchor');

  const ThreadBrand(this.label);

  /// The name as printed on the thread, the same in every language.
  final String label;
}

class Thread {
  const Thread(this.brand, this.code, this.name, this.color);

  final ThreadBrand brand;

  /// Usually a number, but not always, such as `B5200`.
  final String code;

  /// Empty if the list has no names.
  final String name;

  /// How the thread looks on screen, approximately.
  final Rgb color;

  /// The form that other programs recognise, such as `DMC 310`.
  @override
  String toString() => '${brand.label} $code';
}

/// A maker's threads. The order matters: when two threads match a colour
/// equally well, the first one wins.
class ThreadList {
  ThreadList._(this.brand, String csv) : threads = _parse(brand, csv);

  static final dmc = ThreadList._(ThreadBrand.dmc, dmcCsv);
  static final anchor = ThreadList._(ThreadBrand.anchor, anchorCsv);

  /// The list in Cstitch 0.9.5.29 and earlier, for opening its projects.
  static final oldDmc = ThreadList._(ThreadBrand.dmc, oldDmcCsv);

  factory ThreadList.of(ThreadBrand brand) => switch (brand) {
    ThreadBrand.dmc => dmc,
    ThreadBrand.anchor => anchor,
  };

  final ThreadBrand brand;
  final List<Thread> threads;

  late final List<Rgb> colors = [for (final t in threads) t.color];

  late final _byColor = {for (final t in threads.reversed) t.color: t};
  late final _byCode = {for (final t in threads.reversed) t.code: t};
  late final _byFamily = {
    for (final family in ColorFamily.values) family: _fitting(family),
  };

  /// The first thread with exactly this colour.
  Thread? withColor(Rgb color) => _byColor[color];

  Thread? withCode(String code) => _byCode[code];

  /// The nearest thread with a similar hue, as Cstitch does it. The hue
  /// matters more than the distance, so another thread may be nearer.
  Thread closestTo(Rgb color) {
    final (threads, nearest) = _byFamily[color.family]!;
    return threads[nearest.indexOf(color)];
  }

  /// Darkest first. Cstitch searches in that order, which decides ties.
  (List<Thread>, NearestColor) _fitting(ColorFamily family) {
    final fitting = threads.indexed
        .where((t) => t.$2.color.fits(family))
        .toList();
    fitting.sort((a, b) {
      final byIntensity = a.$2.color.intensity - b.$2.color.intensity;
      return byIntensity != 0 ? byIntensity : a.$1 - b.$1;
    });
    return (
      [for (final (_, thread) in fitting) thread],
      NearestColor([for (final (_, thread) in fitting) thread.color]),
    );
  }

  static List<Thread> _parse(ThreadBrand brand, String csv) => [
    for (final line in csv.trim().split('\n').skip(1))
      if (line.split(',') case [final code, final name, final color])
        Thread(brand, code, name, Rgb.fromValue(int.parse(color, radix: 16))),
  ];
}
