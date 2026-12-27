import 'dart:math';
import 'dart:ui' show PlatformDispatcher;

import '../l10n/texts.dart';
import '../project/storage.dart';

enum PaperSize {
  a4('A4', 595.28, 841.89),
  letter('Letter', 612, 792);

  const PaperSize(this.label, this.width, this.height);
  final String label;

  /// In points, of which there are 72 in an inch.
  final double width, height;
}

enum PageDirection {
  portrait,
  landscape,
  automatic;

  String get label => switch (this) {
    portrait => texts.portrait,
    landscape => texts.landscape,
    automatic => texts.fewestPages,
  };
}

enum ChartColoring {
  none,
  border,
  behind;

  String get label => switch (this) {
    none => texts.symbolsOnly,
    border => texts.coloredEdges,
    behind => texts.colorsBehind,
  };
}

/// What the user wants in the PDF.
class PdfOptions {
  const PdfOptions({
    this.title = '',
    this.patternBy = '',
    this.photoBy = '',
    this.notes = '',
    this.paper = PaperSize.a4,
    this.direction = PageDirection.portrait,
    this.across = 60,
    this.boldEvery = 10,
    this.coloring = ChartColoring.none,
    this.includePhoto = true,
    this.includeMap = true,
  });

  /// The same as last time, apart from the texts about this photo.
  factory PdfOptions.load(Storage storage, {required String title}) {
    const usual = PdfOptions();
    T choice<T extends Enum>(String key, List<T> values, T otherwise) =>
        values.asNameMap()[storage.get<String>(key)] ?? otherwise;
    final country = PlatformDispatcher.instance.locale.countryCode;
    return PdfOptions(
      title: title,
      patternBy: storage.get('pdfPatternBy') ?? '',
      paper: choice(
        'pdfPaper',
        PaperSize.values,
        const {'US', 'CA', 'MX'}.contains(country)
            ? PaperSize.letter
            : PaperSize.a4,
      ),
      direction: choice('pdfDirection', PageDirection.values, usual.direction),
      across: (storage.get<int>('pdfAcross') ?? usual.across).clamp(
        minAcross,
        maxAcross,
      ),
      boldEvery: (storage.get<int>('pdfBoldEvery') ?? usual.boldEvery).clamp(
        minBold,
        maxBold,
      ),
      coloring: choice('pdfColoring', ChartColoring.values, usual.coloring),
      includePhoto: storage.get('pdfPhoto') ?? true,
      includeMap: storage.get('pdfMap') ?? true,
    );
  }

  void save(Storage storage) {
    for (final (key, value) in [
      ('pdfPatternBy', patternBy),
      ('pdfPaper', paper.name),
      ('pdfDirection', direction.name),
      ('pdfAcross', across),
      ('pdfBoldEvery', boldEvery),
      ('pdfColoring', coloring.name),
      ('pdfPhoto', includePhoto),
      ('pdfMap', includeMap),
    ]) {
      storage.set(key, value);
    }
  }

  static const minAcross = 30, maxAcross = 150;
  static const minBold = 5, maxBold = 99;

  final String title, patternBy, photoBy;

  /// Such as a licence.
  final String notes;
  final PaperSize paper;
  final PageDirection direction;

  /// The number of stitches side by side on a page.
  final int across;

  /// The number of stitches between thick lines.
  final int boldEvery;
  final ChartColoring coloring;
  final bool includePhoto;
  final bool includeMap;

  PdfOptions copyWith({
    String? title,
    String? patternBy,
    String? photoBy,
    String? notes,
    PaperSize? paper,
    PageDirection? direction,
    int? across,
    int? boldEvery,
    ChartColoring? coloring,
    bool? includePhoto,
    bool? includeMap,
  }) => PdfOptions(
    title: title ?? this.title,
    patternBy: patternBy ?? this.patternBy,
    photoBy: photoBy ?? this.photoBy,
    notes: notes ?? this.notes,
    paper: paper ?? this.paper,
    direction: direction ?? this.direction,
    across: across ?? this.across,
    boldEvery: boldEvery ?? this.boldEvery,
    coloring: coloring ?? this.coloring,
    includePhoto: includePhoto ?? this.includePhoto,
    includeMap: includeMap ?? this.includeMap,
  );
}

/// Where everything goes in the PDF. All lengths are in points.
class PdfLayout {
  PdfLayout._(
    this.options,
    this.width,
    this.height,
    this.colorCount, {
    required this.lineColorCount,
    required this.ornamentCount,
    required this.landscape,
  });

  /// For a chart of [width] by [height] stitches.
  factory PdfLayout(
    PdfOptions options,
    int width,
    int height,
    int colorCount, {
    int lineColorCount = 0,
    int ornamentCount = 0,
  }) {
    PdfLayout turned({required bool landscape}) => PdfLayout._(
      options,
      width,
      height,
      colorCount,
      lineColorCount: lineColorCount,
      ornamentCount: ornamentCount,
      landscape: landscape,
    );
    switch (options.direction) {
      case PageDirection.portrait:
        return turned(landscape: false);
      case PageDirection.landscape:
        return turned(landscape: true);
      case PageDirection.automatic:
        final portrait = turned(landscape: false);
        final landscape = turned(landscape: true);
        return landscape.chartPages.length < portrait.chartPages.length
            ? landscape
            : portrait;
    }
  }

  final PdfOptions options;
  final int width, height;

  /// How many colours the stitches have, and the backstitches.
  final int colorCount, lineColorCount;

  /// How many different French knots and beads there are.
  final int ornamentCount;
  final bool landscape;

  static const margin = 36.0;

  /// Room for the row numbers, and for the title and column numbers.
  static const chartLeft = 24.0, chartTop = 30.0;
  static const footer = 20.0;
  static const threadRow = 13.0, threadTop = 40.0;

  double get pageWidth =>
      landscape ? options.paper.height : options.paper.width;
  double get pageHeight =>
      landscape ? options.paper.width : options.paper.height;

  double get _chartWidth => pageWidth - 2 * margin - chartLeft;
  double get _chartHeight => pageHeight - 2 * margin - chartTop - footer;

  /// The width of a square. Small charts don't get huge squares.
  late final double square = min(
    16,
    _chartWidth / min(options.across, max(width, PdfOptions.minAcross)),
  );
  double get squareInMillimetres => square / 72 * 25.4;

  late final int columnsPerPage = min(
    width,
    (_chartWidth / square + 0.001).floor(),
  );

  /// Ends pages at a thick line if that costs little space.
  late final int rowsPerPage = () {
    final fitting = (_chartHeight / square).floor();
    if (height <= fitting) return height;
    final rounded = fitting - fitting % options.boldEvery;
    return rounded >= fitting * 0.8 ? rounded : fitting;
  }();

  /// The part of the chart on each page, from left to right and then down.
  late final List<ChartPart> chartPages = [
    for (var y = 0; y < height; y += rowsPerPage)
      for (var x = 0; x < width; x += columnsPerPage)
        ChartPart(
          x,
          y,
          min(columnsPerPage, width - x),
          min(rowsPerPage, height - y),
        ),
  ];

  late final int threadsPerPage =
      (pageHeight - 2 * margin - threadTop - footer) ~/ threadRow;
  late final int threadPages = (colorCount / threadsPerPage).ceil();
  late final int backstitchPages = (lineColorCount / threadsPerPage).ceil();
  late final int ornamentPages = (ornamentCount / threadsPerPage).ceil();

  bool get hasMap => options.includeMap && chartPages.length > 1;

  /// The pages before the chart: the title, the picture, the threads and the
  /// map.
  int get firstPages =>
      2 + threadPages + backstitchPages + ornamentPages + (hasMap ? 1 : 0);
  int get pageCount => firstPages + chartPages.length;
}

class ChartPart {
  const ChartPart(this.left, this.top, this.columns, this.rows);
  final int left, top, columns, rows;
}
