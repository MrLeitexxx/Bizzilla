import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

void main() {
  const black = Rgb(0, 0, 0);
  const white = Rgb(255, 255, 255);

  test('keeps the three parts of a colour', () {
    const lemon = Rgb(253, 237, 84);
    expect((lemon.r, lemon.g, lemon.b), (253, 237, 84));
  });

  test('measures the classic distance both ways', () {
    expect(black.classicDistance(black), 0);
    expect(black.classicDistance(white), 765);
    expect(const Rgb(10, 20, 30).classicDistance(const Rgb(13, 15, 30)), 8);
    expect(const Rgb(13, 15, 30).classicDistance(const Rgb(10, 20, 30)), 8);
  });
}
