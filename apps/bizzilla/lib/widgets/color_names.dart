import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

Color colorOnScreen(Rgb color) =>
    Color.fromARGB(255, color.r, color.g, color.b);

String hexOf(Rgb color) =>
    '#${color.value.toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// A thread's number and name, or else the number of the colour itself.
String describeColor(StitchColor color) => switch (color.thread) {
  final thread? => '$thread ${thread.name}'.trimRight(),
  null when color.otherThreads.length > 1 => describeBlend(color),
  null when color.otherThreads.isNotEmpty => color.otherName,
  null => hexOf(color.color),
};

/// Such as `DMC 310 + 321`. All names would be too long.
String describeBlend(StitchColor blend) => [
  for (final (i, thread) in blend.otherThreads.indexed)
    i > 0 && thread.brand == blend.otherThreads.first.brand
        ? thread.code
        : thread.number,
].join(' + ');

/// Such as `120 stitches, 14 backstitches, 3 French knots`.
String describeUse(ColorUse use) => [
  if (use.stitches > 0 || !use.isUsed) texts.stitchCount(use.stitches),
  if (use.lines > 0) texts.backstitchCount(use.lines),
  if (use.knots > 0) texts.knotCount(use.knots),
  if (use.beads > 0) texts.beadCount(use.beads),
].join(', ');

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
