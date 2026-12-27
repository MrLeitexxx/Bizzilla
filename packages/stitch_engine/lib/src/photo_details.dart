import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart'
    show ColorMatching, Quarters;

import 'match_colors.dart';
import 'outlines.dart';
import 'pattern.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'slanted_edges.dart';
import 'square.dart';
import 'square_grid.dart';
import 'stitch_pixels.dart';
import 'threads.dart';

/// Which details to look for in a photo. Each is 0 for none, or from 1 for
/// only the clearest up to [strongest].
class PhotoDetails {
  const PhotoDetails({this.outlines = 0, this.edges = 0});

  static const strongest = 5;

  /// Thin dark lines, which become backstitches.
  final int outlines;

  /// Slanted edges, which become three-quarter and quarter stitches.
  final int edges;

  /// With fewer pixels per stitch than this, there is nothing to find.
  static const fewestPixels = 4;

  bool get isNone => outlines == 0 && edges == 0;

  @override
  bool operator ==(Object other) =>
      other is PhotoDetails &&
      other.outlines == outlines &&
      other.edges == edges;

  @override
  int get hashCode => Object.hash(outlines, edges);
}

/// Adds backstitches and part stitches to [plain], which [squareImage] made
/// from [photo], [grid], and the same [colors] and other settings. Squares
/// without such details stay exactly as they are.
StitchPattern addPhotoDetails(
  StitchPattern plain,
  RgbImage photo,
  SquareGrid grid,
  List<Rgb> colors,
  PhotoDetails details, {
  ColorMatching matching = ColorMatching.classic,
  SquareMethod method = SquareMethod.median,
  ThreadBrand? brand,
  Map<Rgb, StitchColor> blends = const {},
  OnProgress? onProgress,
}) {
  if (grid.columns != plain.width || grid.rows != plain.height) {
    throw ArgumentError('The squares belong to another pattern');
  }
  if (details.isNone ||
      grid.stitchWidth < PhotoDetails.fewestPixels ||
      grid.stitchHeight < PhotoDetails.fewestPixels) {
    return plain.copy();
  }
  var pixels = StitchPixels.of(photo, grid);
  onProgress?.call(0.2);
  final outlines = details.outlines == 0
      ? null
      : findOutlines(pixels, details.outlines);
  onProgress?.call(0.6);
  if (outlines != null) {
    pixels = StitchPixels(
      outlines.without,
      pixels.side,
      pixels.columns,
      pixels.rows,
    );
  }

  final palette = [...plain.palette];
  final numbers = {
    for (final (i, color) in palette.indexed) color.color: i + 1,
  };
  int numberOf(Rgb color) => numbers.putIfAbsent(color, () {
    palette.add(blends[color] ?? StitchColor(color, brand));
    return palette.length;
  });

  final cells = Uint16List.fromList(plain.cells);
  final matched = matchColors(pixels.image, colors, matching: matching);
  onProgress?.call(0.8);
  if (outlines != null && outlines.touched.isNotEmpty) {
    // The colours beside a line, now that it's no longer in the way.
    final beside = squareImage(
      pixels.image,
      matched,
      pixels.grid,
      method: method,
    );
    for (final cell in outlines.touched) {
      cells[cell] = numberOf(beside.colorOf(cell)!.color);
    }
  }
  final partStitches = <int, Quarters>{};
  if (details.edges > 0) {
    findSlantedEdges(
      pixels,
      matched,
      (cell) => palette[cells[cell] - 1].color,
      details.edges,
      outlines: outlines?.lines.keys ?? const [],
    ).forEach(
      (cell, quarters) => partStitches[cell] = quarters.mapped(
        (color) => numberOf(colors[color - 1]),
      ),
    );
    for (final cell in partStitches.keys) {
      cells[cell] = 0;
    }
  }
  final nearest = switch (matching) {
    ColorMatching.classic => NearestColor(colors).indexOf,
    ColorMatching.natural => NaturalNearestColor(colors).indexOf,
  };
  final threads = <Rgb, int>{};
  return StitchPattern(
    plain.width,
    plain.height,
    palette,
    cells,
    partStitches: partStitches,
    backstitches: {
      ...?outlines?.lines.map(
        (line, color) =>
            MapEntry(line, threads[color] ??= numberOf(colors[nearest(color)])),
      ),
    },
  );
}
