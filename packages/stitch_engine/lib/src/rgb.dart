/// A colour, with each part from 0 to 255.
extension type const Rgb._(int value) {
  const Rgb(int r, int g, int b)
    : assert(r >= 0 && r <= 255),
      assert(g >= 0 && g <= 255),
      assert(b >= 0 && b <= 255),
      value = r << 16 | g << 8 | b;

  int get r => value >> 16;
  int get g => value >> 8 & 0xff;
  int get b => value & 0xff;

  /// How different two colours are, measured as Cstitch does: the sum of the
  /// differences in red, green and blue. From 0 (the same) to 765.
  int classicDistance(Rgb other) =>
      (r - other.r).abs() + (g - other.g).abs() + (b - other.b).abs();
}
