import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

Color colorOnScreen(Rgb color) =>
    Color.fromARGB(255, color.r, color.g, color.b);

String hexOf(Rgb color) =>
    '#${color.value.toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// A thread's number and name, or else the colour's own number.
String describeColor(StitchColor color) => switch (color.thread) {
  final thread? => '$thread ${thread.name}'.trimRight(),
  null => hexOf(color.color),
};

/// A small square of the colour.
class ColorSwatchBox extends StatelessWidget {
  const ColorSwatchBox(this.color, {super.key, this.size = 28});

  final Rgb color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: colorOnScreen(color),
      border: Border.all(color: Theme.of(context).colorScheme.outline),
      borderRadius: BorderRadius.circular(4),
    ),
  );
}
