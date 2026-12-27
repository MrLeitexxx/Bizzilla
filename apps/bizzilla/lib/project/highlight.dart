import 'package:stitch_engine/stitch_engine.dart' show Rgb;

/// Shows one colour of a pattern as it is, while everything else fades.
class Highlight {
  const Highlight(this.color, {this.onDark = false});

  /// Light colours show best on dark, and others on white.
  Highlight.of(int color, Rgb looks)
    : this(color, onDark: looks.intensity > 380);

  /// The position of the colour in the palette plus 1.
  final int color;

  /// Whether the rest fades to dark grey, instead of to white.
  final bool onDark;

  /// How colour number [color], or 0 for the fabric, now looks.
  Rgb show(int color, Rgb looks) => color == this.color ? looks : fade(looks);

  Rgb fade(Rgb looks) {
    final to = onDark ? 0x30 : 0xff;
    int mix(int part) => (part * 0.18 + to * 0.82).round();
    return Rgb(mix(looks.r), mix(looks.g), mix(looks.b));
  }

  @override
  bool operator ==(Object other) =>
      other is Highlight && other.color == color && other.onDark == onDark;

  @override
  int get hashCode => Object.hash(color, onDark);

  @override
  String toString() => '$color${onDark ? ' on dark' : ''}';
}
