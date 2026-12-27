import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:stitch_engine/stitch_engine.dart';

/// What the user asked for on the colours screen.
class ColorChoice {
  /// The threads to use, or null for any colour at all.
  ThreadBrand? brand = ThreadBrand.dmc;

  /// Whether to use every thread of [brand], instead of the best [count].
  bool get usesAll => _all && brand != null;
  set usesAll(bool value) => _all = value;
  bool _all = false;

  int count = 80;
  ColorMatching matching = ColorMatching.classic;

  ThreadList? get threads => brand == null ? null : ThreadList.of(brand!);

  /// Each brand has its own list, since each has its own threads.
  final _picked = <ThreadBrand?, List<Rgb>>{};

  static const maxCount = 450;

  List<Rgb> get picked => _picked[brand] ??= [];

  /// Adds the thread nearest to [color], or the colour itself. Returns the
  /// colour, whether or not it was in the list already.
  Rgb pick(Rgb color) {
    final chosen = threads?.closestTo(color).color ?? color;
    if (!picked.contains(chosen)) picked.add(chosen);
    return chosen;
  }

  bool get isPossible => usesAll || count + picked.length > 0;
}
