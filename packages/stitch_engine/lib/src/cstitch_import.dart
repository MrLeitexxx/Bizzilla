import 'package:bizzilla_format/bizzilla_format.dart';

import 'chart_convert.dart';
import 'match_colors.dart';
import 'pattern.dart';
import 'pattern_editor.dart';
import 'rgb.dart';
import 'rgb_image.dart';
import 'square.dart';
import 'square_grid.dart';
import 'symbols.dart';
import 'threads.dart';

/// A Cstitch pattern before and after adding symbols. [finished] holds one
/// chart for each of [CstitchSquareVersion.patterns], or null if that has too
/// many colours.
typedef RebuiltPattern = ({PatternEditor editor, List<Chart?> finished});

/// Remakes one pattern of a Cstitch project, with its undo history and the
/// symbols the user chose.
///
/// [photo] is the project's photo. Its colours must be exactly as stored,
/// without rotation or colour correction. If the number of colours differs
/// from [CstitchProject.photoColorCount], it was read differently and some
/// stitches may get another colour.
RebuiltPattern rebuildCstitchPattern(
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
    SquareGrid.whole(photo.width, photo.height, squareVersion.squareSize),
    method: squareVersion.useMedian
        ? SquareMethod.median
        : SquareMethod.mostCommon,
    brand: brand,
    onProgress: (p) => onProgress?.call(0.5 + p / 2),
  );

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

  bool replay(PatternEditor editor, CstitchEdit edit) {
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

  final finished = [
    for (final made in squareVersion.patterns)
      () {
        // It stays as it was when it was made, whatever changed since.
        final editor = PatternEditor(pattern.copy());
        for (final edit in made.edits) {
          replay(editor, edit);
        }
        final (chart, _) = chartFromEditor(editor);
        return chart.palette.length > StitchSymbol.all.length
            ? null
            : makePattern(_withSymbols(chart, made.symbolChanges));
      }(),
  ];

  final editor = PatternEditor(pattern);
  for (final edit in squareVersion.edits) {
    replay(editor, edit);
  }
  final undone = squareVersion.undoneEdits
      .where((edit) => replay(editor, edit))
      .length;
  for (var i = 0; i < undone; i++) {
    editor.undo();
  }
  return (editor: editor, finished: finished);
}

/// Gives the colours of [chart] the symbols that they had in Cstitch: in the
/// order of its list, starting with the darkest colour, and then as the user
/// changed them. The list depends on the fonts of the computer it ran on, but
/// with recent Windows versions it's complete.
///
/// Colours whose symbol this app lacks, or that another has, don't get one.
Chart _withSymbols(Chart chart, List<({int color, int to})> changes) {
  final order = List.of(chart.palette)
    ..sort((a, b) {
      final (x, y) = (Rgb.fromValue(a.color), Rgb.fromValue(b.color));
      if (x.intensity != y.intensity) return x.intensity - y.intensity;
      return x.r != y.r ? x.r - y.r : x.g - y.g;
    });
  final symbols = {for (final (i, color) in order.indexed) color.color: i};
  for (final change in changes) {
    if (symbols.containsKey(change.color)) symbols[change.color] = change.to;
  }
  final used = <StitchSymbol>{};
  return chart.copyWith(
    palette: [
      for (final color in chart.palette)
        switch (StitchSymbol.ofCstitch(symbols[color.color]!)) {
          final symbol? when used.add(symbol) => color.withSymbol(
            symbol.forChart,
          ),
          _ => color,
        },
    ],
  );
}

/// The colours that [version] was matched with, in Cstitch's own order.
///
/// Cstitch stores the colours it used in random order, but the order of the
/// thread list decides which of two equally good threads wins.
List<Rgb> cstitchColors(CstitchProject project, CstitchColorVersion version) =>
    switch (version.mode) {
      CstitchColorMode.allDmc => _dmcOf(project).colors,
      CstitchColorMode.allAnchor => ThreadList.cstitchAnchor.colors,
      _ => [for (final color in version.colors) Rgb.fromValue(color)],
    };

ThreadList _dmcOf(CstitchProject project) =>
    project.isNewerThan('0.9.5.29') ? ThreadList.cstitchDmc : ThreadList.oldDmc;
