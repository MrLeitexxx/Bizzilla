import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

enum ColorMode {
  countDmc(ThreadBrand.dmc),
  countAnchor(ThreadBrand.anchor),
  countFree(null),
  allDmc(ThreadBrand.dmc),
  allAnchor(ThreadBrand.anchor);

  const ColorMode(this.brand);
  final ThreadBrand? brand;

  String get label => switch (this) {
    countDmc => texts.countDmc,
    countAnchor => texts.countAnchor,
    countFree => texts.countFree,
    allDmc => texts.allDmc,
    allAnchor => texts.allAnchor,
  };

  bool get usesAll => this == allDmc || this == allAnchor;
  ThreadList? get threads => brand == null ? null : ThreadList.of(brand!);
}

/// What the user asked for on the colours screen.
class ColorChoice {
  ColorMode mode = ColorMode.countDmc;
  int count = 80;
  ColorMatching matching = ColorMatching.classic;

  /// Each mode has its own list, since each has its own threads.
  final _picked = <ColorMode, List<Rgb>>{};

  static const maxCount = 450;

  List<Rgb> get picked => _picked[mode] ??= [];

  /// Adds the thread nearest to [color], or the colour itself. Returns the
  /// colour, whether or not it was in the list already.
  Rgb pick(Rgb color) {
    final chosen = mode.threads?.closestTo(color).color ?? color;
    if (!picked.contains(chosen)) picked.add(chosen);
    return chosen;
  }

  bool get isPossible => mode.usesAll || count + picked.length > 0;
}
