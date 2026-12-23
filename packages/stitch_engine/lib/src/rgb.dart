/// A colour, with each part from 0 to 255.
extension type const Rgb._(int value) {
  const Rgb(int r, int g, int b)
    : assert(r >= 0 && r <= 255),
      assert(g >= 0 && g <= 255),
      assert(b >= 0 && b <= 255),
      value = r << 16 | g << 8 | b;

  /// The colour written as `0xRRGGBB`.
  const Rgb.fromValue(this.value) : assert(value >= 0 && value <= 0xffffff);

  int get r => value >> 16;
  int get g => value >> 8 & 0xff;
  int get b => value & 0xff;

  /// Red, green and blue added together.
  int get intensity => r + g + b;

  /// How different two colours are, measured as Cstitch does: the sum of the
  /// differences in red, green and blue. From 0 (the same) to 765.
  int classicDistance(Rgb other) =>
      (r - other.r).abs() + (g - other.g).abs() + (b - other.b).abs();

  ColorFamily get family {
    if ((r - g).abs() < 12 && (g - b).abs() < 12 && (r - b).abs() < 12) {
      return ColorFamily.gray;
    }
    if (g > r) {
      if (b > g) return ColorFamily.bgr;
      return b > r ? ColorFamily.gbr : ColorFamily.grb;
    }
    if (b > r) return ColorFamily.brg;
    return b > g ? ColorFamily.rbg : ColorFamily.rgb;
  }

  /// Whether this can stand in for a colour of [family]. Unlike [Rgb.family],
  /// a colour with equal parts belongs to several families.
  bool fits(ColorFamily family) => switch (family) {
    ColorFamily.gray => this.family == ColorFamily.gray,
    ColorFamily.rgb => r >= g && g >= b,
    ColorFamily.rbg => r >= b && b >= g,
    ColorFamily.grb => g >= r && r >= b,
    ColorFamily.gbr => g >= b && b >= r,
    ColorFamily.bgr => b >= g && g >= r,
    ColorFamily.brg => b >= r && r >= g,
  };
}

/// A rough hue: gray, or which of red, green and blue is strongest, then next.
enum ColorFamily { gray, rgb, rbg, grb, gbr, bgr, brg }
