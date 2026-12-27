import 'match_colors.dart';
import 'rgb.dart';
import 'thread_data.dart';

enum ThreadBrand {
  dmc('DMC'),
  anchor('Anchor'),
  madeira('Madeira'),
  cosmo('Cosmo');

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
  ThreadList._(this.brand, String csv)
    : threads = _parse(brand, csv),
      _isShort = false;
  ThreadList._of(this.brand, this.threads, {this._isShort = false});

  static final dmc = ThreadList._(ThreadBrand.dmc, dmcCsv);
  static final anchor = ThreadList._(ThreadBrand.anchor, anchorCsv);
  static final madeira = ThreadList._(ThreadBrand.madeira, madeiraCsv);
  static final cosmo = ThreadList._(ThreadBrand.cosmo, cosmoCsv);

  /// The lists in the last version of Cstitch, for opening its projects. It
  /// has no DMC threads 01 to 35, and shows many Anchor threads differently.
  static final cstitchDmc = ThreadList._of(ThreadBrand.dmc, [
    for (final thread in dmc.threads)
      if ((int.tryParse(thread.code) ?? 100) > 35) thread,
  ]);
  static final cstitchAnchor = ThreadList._(
    ThreadBrand.anchor,
    cstitchAnchorCsv,
  );

  /// The list in Cstitch 0.9.5.29 and earlier.
  static final oldDmc = ThreadList._(ThreadBrand.dmc, oldDmcCsv);

  factory ThreadList.of(ThreadBrand brand) => switch (brand) {
    ThreadBrand.dmc => dmc,
    ThreadBrand.anchor => anchor,
    ThreadBrand.madeira => madeira,
    ThreadBrand.cosmo => cosmo,
  };

  /// Only the threads with these [codes], such as those that the user has.
  ThreadList only(Iterable<String> codes) {
    final wanted = codes.toSet();
    return ThreadList._of(brand, isShort: true, [
      for (final thread in threads)
        if (wanted.contains(thread.code)) thread,
    ]);
  }

  /// The thread of [brand] with exactly this colour. Also finds those that
  /// only Cstitch has, or shows in this colour.
  static Thread? find(ThreadBrand brand, Rgb color) =>
      ThreadList.of(brand).withColor(color) ??
      switch (brand) {
        ThreadBrand.dmc => oldDmc.withColor(color),
        ThreadBrand.anchor => cstitchAnchor.withColor(color),
        ThreadBrand.madeira || ThreadBrand.cosmo => null,
      };

  final ThreadBrand brand;
  final List<Thread> threads;

  /// Whether there may be too few threads to look only at similar hues. Red
  /// could become black then, although there is another red.
  final bool _isShort;

  late final List<Rgb> colors = [for (final t in threads) t.color];

  late final _byColor = {for (final t in threads.reversed) t.color: t};
  late final _byCode = {for (final t in threads.reversed) t.code: t};
  late final _byFamily = {
    for (final family in ColorFamily.values) family: _fitting(family),
  };

  /// The first thread with exactly this colour.
  Thread? withColor(Rgb color) => _byColor[color];

  Thread? withCode(String code) => _byCode[code];

  bool has(Thread thread) =>
      thread.brand == brand && withCode(thread.code) != null;

  /// Those whose number starts with [text], or whose name has it.
  Iterable<Thread> search(String text) {
    final wanted = text.trim().toLowerCase();
    return threads.where(
      (thread) =>
          thread.code.toLowerCase().startsWith(wanted) ||
          // Some numbers start with a zero that people leave out.
          thread.code.startsWith('0$wanted') ||
          thread.name.toLowerCase().contains(wanted),
    );
  }

  late final _nearest = NearestColor(colors);

  /// The nearest thread with a similar hue, as Cstitch does it. The hue
  /// matters more than the distance, so another thread may be nearer. In a
  /// part of a list, it's simply the nearest.
  Thread closestTo(Rgb color) {
    if (_isShort) return this.threads[_nearest.indexOf(color)];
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
