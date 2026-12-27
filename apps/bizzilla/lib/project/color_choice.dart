import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:stitch_engine/stitch_engine.dart';

import 'my_threads.dart';

/// What the user asked for on the colours screen.
class ColorChoice {
  ColorChoice(this._mine);

  final MyThreads _mine;

  /// The threads to use, or null for any colour at all.
  ThreadBrand? brand = ThreadBrand.dmc;

  /// Whether to use every thread of [brand], instead of the best [count].
  bool get usesAll => _all && brand != null;
  set usesAll(bool value) => _all = value;
  bool _all = false;

  /// Whether to use only threads that the user has.
  bool get onlyMine => _onlyMine && brand != null && _mine.hasAny(brand!);
  set onlyMine(bool value) => _onlyMine = value;
  bool _onlyMine = false;

  int count = 80;

  /// How many blends of two threads to add at most. They only use threads that
  /// were chosen anyway.
  int get blends => brand == null ? 0 : _blends;
  set blends(int value) => _blends = value.clamp(0, maxBlends);
  int _blends = 0;

  static const maxBlends = 30;

  ColorMatching matching = ColorMatching.classic;

  ThreadList? get threads => switch (brand) {
    null => null,
    final brand when onlyMine => _mine.listOf(brand),
    final brand => ThreadList.of(brand),
  };

  /// Each has its own list, since each has its own threads.
  final _picked = <(ThreadBrand?, bool), List<Rgb>>{};

  static const maxCount = 450;

  List<Rgb> get picked {
    final picked = _picked[(brand, onlyMine)] ??= [];
    // The user may not have a thread any more.
    if (onlyMine) picked.removeWhere((c) => threads!.withColor(c) == null);
    return picked;
  }

  /// Adds the thread nearest to [color], or the colour itself. Returns the
  /// colour, whether or not it was in the list already.
  Rgb pick(Rgb color) {
    final chosen = threads?.closestTo(color).color ?? color;
    if (!picked.contains(chosen)) picked.add(chosen);
    return chosen;
  }

  bool get isPossible => usesAll || count + picked.length > 0;
}
