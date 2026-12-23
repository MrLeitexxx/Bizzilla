import 'package:bizzilla_format/bizzilla_format.dart';

import 'match_colors.dart';
import 'pattern.dart';
import 'pattern_editor.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'square.dart';
import 'threads.dart';

/// Remakes one pattern of a Cstitch project, with its undo history.
///
/// [photo] is the project's photo. Its colours must be exactly as stored,
/// without rotation or colour correction. If the number of colours differs
/// from [CstitchProject.photoColorCount], it was read differently and some
/// stitches may get another colour.
PatternEditor rebuildCstitchPattern(
  CstitchProject project,
  RgbImage photo,
  CstitchColorVersion colorVersion,
  CstitchSquareVersion squareVersion, {
  OnProgress? onProgress,
}) {
  final brand = switch (colorVersion.mode) {
    CstitchColorMode.countToDmc || CstitchColorMode.allDmc => ThreadBrand.dmc,
    CstitchColorMode.countToAnchor ||
    CstitchColorMode.allAnchor => ThreadBrand.anchor,
    CstitchColorMode.count => null,
  };
  final colors = cstitchColors(project, colorVersion);
  if (colors.isEmpty) throw const FormatException('The project has no colours');

  final pattern = squareImage(
    photo,
    matchColors(photo, colors, onProgress: (p) => onProgress?.call(p / 2)),
    squareVersion.squareSize,
    method: squareVersion.useMedian
        ? SquareMethod.median
        : SquareMethod.mostCommon,
    brand: brand,
    onProgress: (p) => onProgress?.call(0.5 + p / 2),
  );

  final editor = PatternEditor(pattern);
  StitchColor colorOf(CstitchColor c) {
    final color = Rgb.fromValue(c.color);
    return StitchColor(color, switch (c.maker) {
      'd' => ThreadBrand.dmc,
      'a' => ThreadBrand.anchor,
      // Early versions didn't store the maker.
      _
          when !project.isNewerThan('0.9.2.16') &&
              _dmcOf(project).withColor(color) != null =>
        ThreadBrand.dmc,
      _ => null,
    });
  }

  bool replay(CstitchEdit edit) {
    final colors = <int, StitchColor>{};
    for (final change in edit.changes) {
      final color = colorOf(change.to);
      for (final (x, y) in change.squares) {
        if (x >= pattern.width || y >= pattern.height) {
          throw FormatException('Square $x, $y is outside the pattern');
        }
        colors[pattern.cellAt(x, y)] = color;
      }
    }
    return editor.paintEach(colors);
  }

  squareVersion.edits.forEach(replay);
  final undone = squareVersion.undoneEdits.where(replay).length;
  for (var i = 0; i < undone; i++) {
    editor.undo();
  }
  return editor;
}

/// The colours that [version] was matched with, in Cstitch's own order.
///
/// Cstitch stores the colours it used in random order, but the order of the
/// thread list decides which of two equally good threads wins.
List<Rgb> cstitchColors(CstitchProject project, CstitchColorVersion version) =>
    switch (version.mode) {
      CstitchColorMode.allDmc => _dmcOf(project).colors,
      CstitchColorMode.allAnchor => ThreadList.anchor.colors,
      _ => [for (final color in version.colors) Rgb.fromValue(color)],
    };

ThreadList _dmcOf(CstitchProject project) =>
    project.isNewerThan('0.9.5.29') ? ThreadList.dmc : ThreadList.oldDmc;
