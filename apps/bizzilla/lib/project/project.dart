import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../photo_location.dart';

/// A project that is open. It holds only data, so that it can be sent to a
/// background task.
class Project {
  Project({
    String? id,
    this.title = '',
    required this.photoFile,
    this.photoName = '',
    required this.photoWidth,
    required this.photoHeight,
    this.photoUncorrected = false,
    this.isBlank = false,
    List<PhotoColors>? versions,
  }) : id = id ?? newId(),
       versions = versions ?? [];

  final String id;
  String title;

  /// The photo file that the versions are made from.
  final Uint8List photoFile;
  final String photoName;

  /// The size at which the photo is used, which may be less than its own.
  final int photoWidth, photoHeight;
  final bool photoUncorrected;

  /// Whether it started without a photo. The photo is then plain, with a pixel
  /// for each stitch.
  final bool isBlank;
  final List<PhotoColors> versions;

  /// Version 1.0 doesn't know this field, and keeps it.
  static const _blank = 'blankCanvas';

  /// Parts of the file that this version of the app doesn't use.
  BizzillaFile? _opened;

  /// [photoWidth] and [photoHeight] are used if the file doesn't say.
  factory Project.fromFile(
    BizzillaFile file, {
    required int photoWidth,
    required int photoHeight,
  }) {
    final charts = {for (final chart in file.charts) chart.id: chart};
    return Project(
      id: file.id,
      title: file.title,
      photoFile: withoutLocation(file.photo),
      photoName: file.photoName,
      photoWidth: file.photoSize?.width ?? photoWidth,
      photoHeight: file.photoSize?.height ?? photoHeight,
      photoUncorrected: file.photoUncorrected,
      isBlank: file.projectExtra[_blank] == true,
      versions: [
        for (final v in file.colorVersions)
          PhotoColors(
            id: v.id,
            number: v.number,
            hidden: v.hidden,
            brand: v.brand,
            count: v.count,
            matching: v.matching,
            picked: [for (final c in v.picked) Rgb.fromValue(c)],
            colors: [for (final c in v.colors) Rgb.fromValue(c)],
            extra: v.extra,
            patterns: [
              for (final s in v.squareVersions)
                if (PhotoSquares.read(s.extra, photoWidth, photoHeight)
                    case final photoSquares)
                  SquaredPattern(
                    id: s.id,
                    number: s.number,
                    hidden: s.hidden,
                    squareSize: s.squareSize,
                    exact: photoSquares?.exact ?? s.exact,
                    photoSquares: photoSquares,
                    rule: s.rule,
                    editor: editorFromChart(
                      charts[s.chartId]!,
                      file.histories[s.chartId],
                      photoSquares?.origin ?? const Point(0, 0),
                    ),
                    saved: charts[s.chartId],
                    patterns: [
                      for (final p in s.patterns)
                        FinishedPattern(
                          number: p.number,
                          chart: charts[p.chartId]!,
                          saved: charts[p.chartId],
                          extra: p.extra,
                        ),
                    ],
                    extra: PhotoSquares.without(s.extra),
                  ),
            ],
          ),
      ],
    ).._opened = file;
  }

  /// Everything as it is now, ready to be written.
  BizzillaFile toFile() {
    final charts = <Chart>[];
    final histories = <String, ChartHistory>{};
    for (final pattern in versions.expand((v) => v.patterns)) {
      final (chart, history) = chartFromEditor(
        pattern.editor,
        saved: pattern.saved,
        id: pattern.id,
        title: title,
        fabricColor: pattern.fabricColor,
      );
      charts.add(chart);
      histories[chart.id] = history;
      for (final finished in pattern.patterns) {
        final named = finished.chart.copyWith(title: title);
        final saved = finished.saved;
        charts.add(saved == null ? named : named.revisedFrom(saved));
      }
    }
    return BizzillaFile(
      id: id,
      title: title,
      photo: photoFile,
      photoName: photoName,
      photoSize: (width: photoWidth, height: photoHeight),
      photoUncorrected: photoUncorrected,
      preview: _opened?.preview,
      charts: charts,
      histories: histories,
      colorVersions: [
        for (final v in versions)
          ColorVersion(
            id: v.id,
            number: v.number,
            hidden: v.hidden,
            brand: v.brand,
            count: v.count,
            matching: v.matching,
            picked: [for (final c in v.picked) c.value],
            colors: [for (final c in v.colors) c.value],
            extra: v.extra,
            squareVersions: [
              for (final p in v.patterns)
                SquareVersion(
                  id: p.id,
                  number: p.number,
                  hidden: p.hidden,
                  squareSize: p.squareSize,
                  exact: p.isResized ? _seemsExact(p) : p.exact,
                  rule: p.rule,
                  chartId: p.saved?.id ?? p.id,
                  patterns: [
                    for (final f in p.patterns)
                      PatternVersion(
                        number: f.number,
                        chartId: f.chart.id,
                        extra: f.extra,
                      ),
                  ],
                  extra: {
                    ...p.extra,
                    if (p.isResized) ...p.photoSquares.toExtra(),
                  },
                ),
            ],
          ),
      ],
      manifestExtra: _opened?.manifestExtra ?? const {},
      projectExtra: {...?_opened?.projectExtra, if (isBlank) _blank: true},
      otherFiles: _opened?.otherFiles ?? const {},
    );
  }

  /// What to tell older versions about a pattern whose size has changed. They
  /// don't know [PhotoSquares], and divide the whole photo into its squares.
  bool _seemsExact(SquaredPattern p) {
    final StitchPattern(:width, :height) = p.editor.pattern;
    return !isBlank && width <= photoWidth && height <= photoHeight;
  }

  /// The fabric for the next pattern: that of the last one.
  Rgb get fabricColor =>
      versions.expand((v) => v.patterns).lastOrNull?.fabricColor ??
      const Rgb(255, 255, 255);

  /// Remembers what was saved, so that charts keep their revision until they
  /// change again.
  void saved(List<Chart> charts) {
    final byId = {for (final chart in charts) chart.id: chart};
    for (final pattern in versions.expand((v) => v.patterns)) {
      pattern.saved = byId[pattern.saved?.id ?? pattern.id] ?? pattern.saved;
      for (final finished in pattern.patterns) {
        finished.saved = byId[finished.chart.id] ?? finished.saved;
      }
    }
  }

  /// Removes [version] from view. It stays in the project for as long as it
  /// has patterns that were made from it.
  void removeColors(PhotoColors version) {
    if (version.patterns.isEmpty) {
      versions.remove(version);
    } else {
      version.hidden = true;
    }
  }

  void removePattern(PhotoColors version, SquaredPattern pattern) {
    if (pattern.patterns.isEmpty) {
      version.patterns.remove(pattern);
    } else {
      pattern.hidden = true;
    }
    if (version.hidden && version.patterns.isEmpty) versions.remove(version);
  }

  void removeFinished(
    PhotoColors version,
    SquaredPattern pattern,
    FinishedPattern finished,
  ) {
    pattern.patterns.remove(finished);
    if (pattern.hidden) removePattern(version, pattern);
  }
}

/// The next number after the highest of [numbers].
int nextNumber(Iterable<int> numbers) =>
    numbers.fold(0, (highest, n) => n > highest ? n : highest) + 1;

/// The photo in fewer colours, and the patterns made from that.
class PhotoColors {
  PhotoColors({
    String? id,
    required this.number,
    this.hidden = false,
    this.brand,
    this.count,
    this.matching = ColorMatching.classic,
    this.picked = const [],
    required this.colors,
    List<SquaredPattern>? patterns,
    this.extra = const {},
  }) : id = id ?? newId(),
       patterns = patterns ?? [];

  final String id;
  final int number;
  bool hidden;
  final String? brand;

  /// The number of colours asked for, or null for all threads of [brand].
  final int? count;
  final ColorMatching matching;
  final List<Rgb> picked;

  /// The order matters: if two are equally near, the first one wins.
  final List<Rgb> colors;
  final List<SquaredPattern> patterns;
  final Map<String, Object?> extra;

  ThreadBrand? get threadBrand =>
      ThreadBrand.values.where((b) => b.label == brand).firstOrNull;

  /// Whether only threads were used that the user had then.
  bool get onlyMine => extra[_onlyMine] == true;

  /// Older versions don't know this field, and keep it.
  static const _onlyMine = 'onlyMyThreads', _blends = 'blends';

  /// The [colors] that are blends of two threads of [brand].
  late final Map<Rgb, StitchColor> blends = {
    if ((extra[_blends], threadBrand) case (
      final Map<String, Object?> saved,
      final brand?,
    ))
      for (final MapEntry(key: place, value: codes) in saved.entries)
        if ((int.tryParse(place), codes)
            case (final at?, [final String a, final String b])
            when at >= 0 && at < colors.length)
          if ((
                ThreadList.of(brand).withCode(a),
                ThreadList.of(brand).withCode(b),
              )
              case (final a?, final b?))
            colors[at]: StitchColor(
              colors[at],
              null,
              blendOf(a, b).otherThreads,
            ),
  };

  /// For [extra]. The [blends] come after the first [threads] colours.
  static Map<String, Object?> describe({
    required bool onlyMine,
    int threads = 0,
    List<StitchColor> blends = const [],
  }) => {
    if (onlyMine) _onlyMine: true,
    if (blends.isNotEmpty)
      _blends: {
        for (final (i, blend) in blends.indexed)
          '${threads + i}': [
            for (final thread in blend.otherThreads) thread.code,
          ],
      },
  };
}

/// A pattern without symbols, which the user can edit.
///
/// [photoSquares] is only needed if the size of the pattern has changed since
/// it was made.
class SquaredPattern {
  SquaredPattern({
    String? id,
    required this.number,
    this.hidden = false,
    required this.squareSize,
    this.exact = false,
    required this.rule,
    required this.editor,
    PhotoSquares? photoSquares,
    this.saved,
    Rgb? fabricColor,
    List<FinishedPattern>? patterns,
    this.extra = const {},
  }) : id = id ?? newId(),
       fabricColor =
           fabricColor ??
           Rgb.fromValue((saved?.fabric ?? const Fabric()).color),
       _columns = photoSquares?.columns ?? editor.pattern.width,
       _rows = photoSquares?.rows ?? editor.pattern.height,
       patterns = patterns ?? [];

  final String id;
  final int number;
  bool hidden;

  /// In pixels of the photo. Rounded down if [exact].
  final int squareSize;

  /// Whether the stitches divide the whole photo evenly, rather than in squares
  /// of [squareSize].
  final bool exact;
  final SquareRule rule;
  final PatternEditor editor;

  /// How many stitches the photo was divided into.
  final int _columns, _rows;

  /// The part of the pattern that was made from the photo.
  PhotoSquares get photoSquares =>
      PhotoSquares(editor.origin, _columns, _rows, exact: exact);

  /// Whether that is not simply all of it.
  bool get isResized =>
      editor.origin != const Point(0, 0) ||
      editor.pattern.width != _columns ||
      editor.pattern.height != _rows;

  /// Shows where nothing is stitched.
  Rgb fabricColor;

  /// The chart as it was last saved.
  Chart? saved;
  final List<FinishedPattern> patterns;
  final Map<String, Object?> extra;

  /// Which details of the photo were added when it was made.
  PhotoDetails get details => switch (extra[_details]) {
    {'outlines': final int outlines, 'edges': final int edges} => PhotoDetails(
      outlines: outlines,
      edges: edges,
    ),
    _ => const PhotoDetails(),
  };

  /// Older versions don't know this field, and keep it.
  static const _details = 'photoDetails';

  /// For [extra].
  static Map<String, Object?> describe(PhotoDetails details) => {
    if (!details.isNone)
      _details: {'outlines': details.outlines, 'edges': details.edges},
  };
}

/// Where the photo is on a pattern whose size has changed.
class PhotoSquares {
  const PhotoSquares(
    this.origin,
    this.columns,
    this.rows, {
    required this.exact,
  });

  /// The first square of the photo. May be outside the pattern.
  final Point<int> origin;

  /// How many stitches the photo was divided into.
  final int columns, rows;

  /// As in [SquaredPattern.exact].
  final bool exact;

  /// Older versions don't know this field, and keep it.
  static const _field = 'photoSquares';

  Map<String, Object?> toExtra() => {
    _field: {
      'left': origin.x,
      'top': origin.y,
      'columns': columns,
      'rows': rows,
      'exact': exact,
    },
  };

  static Map<String, Object?> without(Map<String, Object?> extra) =>
      extra.containsKey(_field) ? ({...extra}..remove(_field)) : extra;

  /// Null if [extra] has none, or none that is possible with such a photo.
  static PhotoSquares? read(
    Map<String, Object?> extra,
    int photoWidth,
    int photoHeight,
  ) => switch (extra[_field]) {
    {
      'left': final int left,
      'top': final int top,
      'columns': final int columns,
      'rows': final int rows,
      'exact': final bool exact,
    }
        when columns >= 1 &&
            rows >= 1 &&
            columns <= photoWidth &&
            rows <= photoHeight =>
      PhotoSquares(Point(left, top), columns, rows, exact: exact),
    _ => null,
  };
}

/// A pattern with symbols, ready to stitch. It stays as it is when the
/// [SquaredPattern] it was made from changes.
class FinishedPattern {
  FinishedPattern({
    required this.number,
    required this.chart,
    this.saved,
    this.extra = const {},
  });

  final int number;
  Chart chart;

  /// The chart as it was last saved.
  Chart? saved;
  final Map<String, Object?> extra;
}

/// Remakes a Cstitch project, with every version, edit, undo step and symbol.
Project importCstitch(
  CstitchProject project,
  RgbImage photo, {
  String title = '',
  OnProgress? onProgress,
}) {
  final total = project.colorVersions.fold(
    0,
    (sum, v) => sum + v.squareVersions.length,
  );
  var finished = 0;
  SquaredPattern rebuild(CstitchColorVersion v, CstitchSquareVersion s) {
    final rebuilt = rebuildCstitchPattern(
      project,
      photo,
      v,
      s,
      onProgress: (p) => onProgress?.call((finished + p) / total),
    );
    finished++;
    return SquaredPattern(
      number: s.index,
      hidden: s.hidden,
      squareSize: s.squareSize,
      rule: s.useMedian ? SquareRule.median : SquareRule.mostCommon,
      editor: rebuilt.editor,
      patterns: [
        for (final (i, chart) in rebuilt.finished.indexed)
          if (chart != null)
            FinishedPattern(number: s.patterns[i].index, chart: chart),
      ],
    );
  }

  return Project(
    title: title,
    photoFile: withoutLocation(project.photo),
    photoWidth: photo.width,
    photoHeight: photo.height,
    photoUncorrected: true,
    versions: [
      for (final v in project.colorVersions)
        PhotoColors(
          number: v.index,
          hidden: v.hidden,
          brand: switch (v.mode) {
            CstitchColorMode.countToDmc || CstitchColorMode.allDmc => 'DMC',
            CstitchColorMode.countToAnchor ||
            CstitchColorMode.allAnchor => 'Anchor',
            CstitchColorMode.count => null,
          },
          count: switch (v.mode) {
            CstitchColorMode.allDmc || CstitchColorMode.allAnchor => null,
            _ => v.colors.length,
          },
          colors: cstitchColors(project, v),
          patterns: [for (final s in v.squareVersions) rebuild(v, s)],
        ),
    ],
  );
}
