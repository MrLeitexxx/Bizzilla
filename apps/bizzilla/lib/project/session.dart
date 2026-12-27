import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' hide Fabric;
import 'package:bizzilla_format/bizzilla_format.dart' as format show Fabric;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../photo.dart';
import '../photo_location.dart';
import 'background.dart';
import 'color_choice.dart';
import 'edit_tools.dart';
import 'highlight.dart';
import 'pattern_tools.dart';
import 'project.dart';
import 'stitched_size.dart';
import 'storage.dart';

typedef ChartFabric = format.Fabric;

/// Something that can be shown: the photo, the photo in fewer colours, a
/// pattern that can be edited, or a finished one with symbols.
class ProjectImage {
  const ProjectImage._(this.id, this.colors, this.pattern, [this.finished]);

  static const photo = ProjectImage._('photo', null, null);

  ProjectImage.colors(PhotoColors version) : this._(version.id, version, null);

  ProjectImage.pattern(PhotoColors version, SquaredPattern pattern)
    : this._(pattern.id, version, pattern);

  ProjectImage.finished(
    PhotoColors version,
    SquaredPattern pattern,
    FinishedPattern finished,
  ) : this._(finished.chart.id, version, pattern, finished);

  final String id;

  /// Null for the photo.
  final PhotoColors? colors;

  /// Null for anything but a pattern.
  final SquaredPattern? pattern;

  /// Null for anything but a finished pattern.
  final FinishedPattern? finished;

  /// Says what it is now, since a pattern can change.
  String get label {
    final version = colors, pattern = this.pattern;
    if (version == null) return texts.photo;
    if (pattern == null) return '${version.number}: ${_describe(version)}';
    final number = '${version.number}.${pattern.number}';
    if (finished case FinishedPattern(:final chart, number: final last)) {
      return '$number.$last: ${chart.width} × ${chart.height}, '
          '${texts.colorCount(chart.palette.length)}';
    }
    final StitchPattern(:width, :height) = pattern.editor.pattern;
    return '$number: ${texts.sizeInStitches('$width × $height')}'
        '${_describeDetails(pattern.details)}';
  }

  static String _describe(PhotoColors v) => switch ((v.count, v.brand)) {
    (null, final brand?) when !v.onlyMine =>
      '${texts.allBrandColors(brand)}${_describeBlends(v)}',
    (_, null) => texts.colorCount(v.colors.length),
    (_, final brand?) =>
      '${texts.brandColorCount(v.colors.length - v.blends.length, brand)}'
          '${_describeBlends(v)}'
          '${v.onlyMine ? ', ${texts.fromMyThreads}' : ''}',
  };

  static String _describeBlends(PhotoColors v) =>
      v.blends.isEmpty ? '' : ', ${texts.blendCount(v.blends.length)}';

  static String _describeDetails(PhotoDetails details) => [
    if (details.outlines > 0) ', ${texts.withOutlines}',
    if (details.edges > 0) ', ${texts.withEdges}',
  ].join();

  @override
  bool operator ==(Object other) => other is ProjectImage && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// The project that is open, and what has happened to it since it was saved.
class ProjectSession extends ChangeNotifier {
  ProjectSession._(
    this.project,
    this.photo,
    this.photoPicture,
    this.storage, {
    this.savedPath,
    this.hasChanges = false,
  }) {
    final latest = images.lastOrNull ?? ProjectImage.photo;
    right = latest;
    _pictures[ProjectImage.photo.id] = Future.value(photoPicture);
    choice
      ..brand = switch (storage.get<String>('colorBrand')) {
        null => choice.brand,
        final name => ThreadBrand.values.asNameMap()[name],
      }
      ..usesAll = storage.get<bool>('allColors') ?? false
      ..onlyMine = storage.get<bool>('onlyMyThreads') ?? false
      ..blends = storage.get<int>('blends') ?? 0
      ..count = (storage.get<int>('colorCount') ?? choice.count).clamp(
        0,
        ColorChoice.maxCount,
      );
    if (right.pattern case final pattern?) {
      squareSize = pattern.squareSize;
      if (pattern.exact) {
        final PhotoSquares(:columns, :rows) = pattern.photoSquares;
        exactSize = StitchedSize(columns, rows);
      }
    }
    if (hasChanges) _scheduleCopy();
  }

  /// Starts a project with a new photo. Throws an exception if [file] isn't a
  /// picture that can be read.
  static Future<ProjectSession> fromPhoto(
    Uint8List file,
    String name,
    Storage storage,
  ) async {
    final photo = await decodePhoto(file);
    final title = titleOf(name);
    return ProjectSession._(
      Project(
        // Android's photo picker gives a number, and phones and messaging
        // apps may use a long code, instead of a name that means something.
        title: RegExp(r'^(\d+|[0-9a-fA-F-]{16,})$').hasMatch(title)
            ? texts.myPattern
            : title,
        photoFile: withoutLocation(file),
        photoName: name,
        photoWidth: photo.width,
        photoHeight: photo.height,
      ),
      photo,
      await _pictureOf(photo),
      storage,
    );
  }

  /// The most stitches along a side of a canvas that starts empty.
  static const maxCanvasSide = 2000;

  /// Starts a project without a photo, with an empty pattern to draw on.
  static Future<ProjectSession> blank(
    Storage storage, {
    required String title,
    required StitchedSize size,
    ThreadBrand? brand,
    Rgb fabricColor = const Rgb(255, 255, 255),
  }) async {
    final StitchedSize(:width, :height) = size;
    return _withoutPhoto(
      storage,
      title: title,
      editor: PatternEditor(StitchPattern.empty(width, height)),
      brand: brand,
      fabricColor: fabricColor,
    );
  }

  /// Starts a project from an OXS file, which has no photo either.
  static Future<ProjectSession> _fromOxs(
    Uint8List file,
    String name,
    Storage storage,
    Canceller? canceller,
  ) async {
    final (chart, leftOut) = await readOxs(file, canceller);
    final editor = editorFromChart(chart);
    final title = chart.title.isEmpty ? titleOf(name) : chart.title;
    final brands = {for (final color in editor.pattern.palette) color.brand};
    // From here on, sizes are for the fabric that the pattern is meant for.
    await Fabric.load(storage)
        .withCountPerInch(chart.fabric.countPerInch)
        .save(storage);
    return (await _withoutPhoto(
      storage,
      title: title,
      editor: editor,
      saved: chart.copyWith(title: title),
      brand: brands.length == 1 ? brands.single : null,
      fabricColor: Rgb.fromValue(chart.fabric.color),
      hasChanges: true,
    )).._leftOut = leftOut;
  }

  static Future<ProjectSession> _withoutPhoto(
    Storage storage, {
    required String title,
    required PatternEditor editor,
    Chart? saved,
    ThreadBrand? brand,
    required Rgb fabricColor,
    bool hasChanges = false,
  }) async {
    final StitchPattern(:width, :height) = editor.pattern;
    // The format needs a photo, and so does version 1.0. This one is plain.
    final canvas = await pictureOfStitches(StitchPattern.empty(width, height));
    final data = await canvas.toByteData(format: ui.ImageByteFormat.png);
    final file = data!.buffer.asUint8List();
    final photo = await decodePhoto(file);
    return ProjectSession._(
      Project(
        title: title,
        photoFile: file,
        photoWidth: width,
        photoHeight: height,
        isBlank: true,
        versions: [
          PhotoColors(
            number: 1,
            brand: brand?.label,
            count: 1,
            colors: const [Rgb(255, 255, 255)],
            patterns: [
              SquaredPattern(
                number: 1,
                squareSize: 1,
                rule: SquareRule.median,
                editor: editor,
                saved: saved,
                fabricColor: fabricColor,
              ),
            ],
          ),
        ],
      ),
      photo,
      canvas,
      storage,
      hasChanges: hasChanges,
    );
  }

  /// Opens a `.bizzilla` or Cstitch project, or an OXS file. [savedPath] is
  /// null if it can't be saved where it came from. Throws a [FormatException]
  /// if it's damaged.
  static Future<ProjectSession> fromProject(
    Uint8List file,
    String name,
    Storage storage, {
    String? savedPath,
    bool hasChanges = false,
    OnProgress? onProgress,
    Canceller? canceller,
  }) async {
    final isBizzilla = file.length > 1 && file[0] == 0x50 && file[1] == 0x4b;
    if (isBizzilla) {
      final opened = await runInBackground(_decode(file), canceller: canceller);
      final photo = await decodePhoto(
        opened.photo,
        asCstitch: opened.photoUncorrected,
        size: opened.photoSize,
      );
      return ProjectSession._(
        Project.fromFile(
          opened,
          photoWidth: photo.width,
          photoHeight: photo.height,
        ),
        photo,
        await _pictureOf(photo),
        storage,
        savedPath: savedPath,
        hasChanges: hasChanges,
      );
    }
    if (isOxs(file)) return _fromOxs(file, name, storage, canceller);
    final old = await runInBackground(_decodeCstitch(file));
    final photo = await decodePhoto(old.photo, asCstitch: true);
    final project = await runInBackground(
      _import(old, photo, titleOf(name)),
      onProgress: onProgress,
      canceller: canceller,
    );
    final count = old.photoColorCount;
    return ProjectSession._(
      project,
      photo,
      await _pictureOf(photo),
      storage,
      hasChanges: true,
    ).._photoDiffers = count > 0 && count != photo.countColors();
  }

  final Project project;
  final RgbImage photo;
  final ui.Image photoPicture;
  final Storage storage;

  /// Where the project was last saved, or null if it never was.
  String? savedPath;
  bool hasChanges;
  int _changes = 0;

  /// Whether this device read other colours in the photo of a Cstitch project
  /// than Cstitch did.
  bool get photoDiffers => _photoDiffers;
  bool _photoDiffers = false;

  /// What an OXS file has that can't be shown, and how many of each.
  Map<OxsLeftOut, int> get leftOut => _leftOut;
  Map<OxsLeftOut, int> _leftOut = const {};

  late ColorChoice choice = ColorChoice(storage.myThreads);

  /// The photo as it was before [adjustment], or null if that did nothing.
  ({Uint8List file, bool asCstitch, int width, int height})? _unadjusted;

  /// What was done to the photo since the project was opened.
  PhotoAdjustment get adjustment => _adjustment;
  PhotoAdjustment _adjustment = const PhotoAdjustment();

  // What the compare screen shows.
  ProjectImage left = ProjectImage.photo;
  ProjectImage right = ProjectImage.photo;

  /// How many pixels of the photo each stitch is wide. Setting it ends
  /// [exactSize].
  int get squareSize => _squareSize;
  set squareSize(int value) {
    _squareSize = value;
    _exactSize = null;
  }

  int _squareSize = 6;

  /// The size that the user asked for, whatever number of pixels that takes, or
  /// null to use [squareSize].
  StitchedSize? get exactSize => _exactSize;
  set exactSize(StitchedSize? value) {
    _exactSize = value;
    if (value == null) return;
    // Rounded down, so that these squares are never outside the photo.
    _squareSize = min(
      photo.width ~/ value.width,
      photo.height ~/ value.height,
    ).clamp(1, maxSquareSize);
  }

  StitchedSize? _exactSize;

  /// The size of the next pattern.
  StitchedSize get stitchedSize =>
      _exactSize ?? StitchedSize.of(photo.width, photo.height, _squareSize);

  SquareRule squareRule = SquareRule.median;

  bool _editSeen = false;

  /// Call when the user goes to the edit step.
  void openedEdit() => _editSeen = true;

  /// How many of the four steps can be opened. Each needs what the one before
  /// it makes, and the user passes through Edit once before the pattern.
  int get openSteps {
    final all = images;
    if (project.isBlank) {
      // There is nothing to give symbols to until something is stitched.
      return all.any(
            (image) =>
                image.pattern != null &&
                (image.pattern!.patterns.isNotEmpty ||
                    image.pattern!.editor.pattern.hasStitches),
          )
          ? 4
          : 3;
    }
    final patterns = [for (final image in all) ?image.pattern];
    if (patterns.isEmpty) return all.length > 1 ? 2 : 1;
    final edited = patterns.any(
      (p) => p.patterns.isNotEmpty || p.editor.canUndo || p.editor.canRedo,
    );
    return _editSeen || edited ? 4 : 3;
  }

  late final tools = EditTools(this);
  late final patternTools = PatternTools(this);

  @override
  void dispose() {
    tools.dispose();
    patternTools.dispose();
    super.dispose();
  }

  /// Which pixels of the photo each stitch of [pattern] was made from.
  SquareGrid gridOf(SquaredPattern pattern) {
    final StitchPattern(:width, :height) = pattern.editor.pattern;
    final PhotoSquares(:origin, :columns, :rows, :exact) = pattern.photoSquares;
    final grid = exact
        ? SquareGrid.exact(photo.width, photo.height, columns, rows)
        : SquareGrid.whole(photo.width, photo.height, pattern.squareSize);
    return grid.movedTo(origin.x, origin.y, width, height);
  }

  Rgb photoColorAt(ui.Offset point) =>
      photo[point.dy.floor() * photo.width + point.dx.floor()];

  /// Everything that can be shown, apart from what the user removed.
  List<ProjectImage> get images => [
    ProjectImage.photo,
    for (final v in project.versions) ...[
      if (!v.hidden) ProjectImage.colors(v),
      for (final p in v.patterns)
        if (!p.hidden) ProjectImage.pattern(v, p),
    ],
  ];

  /// Call after changing [choice] or another setting that isn't saved with the
  /// project.
  void refresh() => notifyListeners();

  void rename(String title) {
    project.title = title;
    _changed();
  }

  void _changed() {
    _changes++;
    hasChanges = true;
    _scheduleCopy();
    notifyListeners();
  }

  void _scheduleCopy() => storage.autosave.changed(
    project.id,
    () async => (await _encode()).$1,
    savedPath: savedPath,
  );

  Future<(Uint8List, List<Chart>)> _encode() =>
      runInBackground(_encoding(project));

  /// The contents for a file. Give the result to [markSaved] once written.
  Future<EncodedProject> encode() async {
    final changes = _changes;
    final (bytes, charts) = await _encode();
    return EncodedProject._(bytes, charts, changes);
  }

  Future<void> markSaved(String path, EncodedProject encoded) async {
    savedPath = path;
    project.saved(encoded._charts);
    final upToDate = _changes == encoded._changes;
    await storage.autosave.discard(project.id);
    if (upToDate && _changes == encoded._changes) {
      hasChanges = false;
    } else {
      _scheduleCopy();
    }
    await storage.addRecent(path, project.title);
    storage.onSaved?.call(path, project.title);
    notifyListeners();
  }

  /// The photo that [adjustment] starts from.
  Future<(RgbImage, ui.Image)> photoToAdjust() async {
    final before = _unadjusted;
    if (before == null) return (photo, photoPicture);
    final original = await decodePhoto(
      before.file,
      asCstitch: before.asCstitch,
      size: (width: before.width, height: before.height),
    );
    return (original, await _pictureOf(original));
  }

  /// The same project with [original], from [photoToAdjust], adjusted. If this
  /// one has versions already, which belong to its photo, it's a new project.
  Future<ProjectSession> adjusted(
    RgbImage original,
    PhotoAdjustment adjustment, {
    OnProgress? onProgress,
    Canceller? canceller,
  }) async {
    final before =
        _unadjusted ??
        (
          file: project.photoFile,
          asCstitch: project.photoUncorrected,
          width: photo.width,
          height: photo.height,
        );
    final Uint8List file;
    final RgbImage result;
    if (adjustment.isNone) {
      (file, result) = (before.file, original);
    } else {
      file = await runInBackground(
        _adjusting(original, adjustment, lossless: !_isPhotograph(before.file)),
        onProgress: onProgress,
        canceller: canceller,
      );
      // Reads the file back, to work with the same colours as when the project
      // is opened again.
      result = await decodePhoto(file);
    }
    final isNew = project.versions.isNotEmpty;
    final session = ProjectSession._(
      Project(
        id: isNew ? null : project.id,
        title: project.title,
        photoFile: file,
        photoName: project.photoName,
        photoWidth: result.width,
        photoHeight: result.height,
        photoUncorrected: adjustment.isNone && before.asCstitch,
      ),
      result,
      await _pictureOf(result),
      storage,
      savedPath: isNew ? null : savedPath,
      hasChanges: true,
    );
    return session
      ..choice = choice
      .._adjustment = adjustment
      .._unadjusted = adjustment.isNone ? null : before;
  }

  /// Makes a new version of the photo with the chosen colours.
  Future<void> createColors({
    OnProgress? onProgress,
    Canceller? canceller,
  }) async {
    final brand = choice.brand;
    final count = choice.usesAll ? null : choice.count;
    final matching = choice.matching;
    final picked = count == null ? const <Rgb>[] : [...choice.picked];
    final onlyMine = choice.onlyMine;
    final mine = onlyMine
        ? {for (final thread in choice.threads!.threads) thread.code}
        : null;
    unawaited(storage.set('colorBrand', brand?.name ?? 'any'));
    unawaited(storage.set('allColors', count == null));
    unawaited(storage.set('onlyMyThreads', onlyMine));
    unawaited(storage.set('colorCount', choice.count));
    unawaited(storage.set('blends', choice.blends));
    final (colors, blends, matched, rgba) = await runInBackground(
      _choosing(photo, brand, mine, count, picked, matching, choice.blends),
      onProgress: onProgress,
      canceller: canceller,
    );
    final version = PhotoColors(
      number: nextNumber(project.versions.map((v) => v.number)),
      brand: brand?.label,
      count: count,
      matching: matching,
      picked: picked,
      colors: colors,
      extra: PhotoColors.describe(
        onlyMine: onlyMine,
        threads: colors.length - blends.length,
        blends: blends,
      ),
    );
    _remember(version.id, matched);
    _pictures[version.id] = pictureFromRgba(photo.width, photo.height, rgba);
    project.versions.add(version);
    right = ProjectImage.colors(version);
    _changed();
  }

  /// Which pixels of the photo each stitch of the next pattern is made from.
  SquareGrid get nextGrid => switch (exactSize) {
    null => SquareGrid.whole(photo.width, photo.height, squareSize),
    final exact => SquareGrid.exact(
      photo.width,
      photo.height,
      exact.width,
      exact.height,
    ),
  };

  /// Turns [version] into a pattern with the chosen square size.
  Future<void> createPattern(
    PhotoColors version, {
    OnProgress? onProgress,
    Canceller? canceller,
  }) async {
    final pattern = await squaresOf(
      version,
      onProgress: onProgress,
      canceller: canceller,
    );
    addPattern(version, pattern);
  }

  /// The stitches of the next pattern, without adding it to the project.
  Future<StitchPattern> squaresOf(
    PhotoColors version, {
    OnProgress? onProgress,
    Canceller? canceller,
  }) async {
    final (pattern, matched) = await runInBackground(
      _squaring(
        photo,
        version.colors,
        version.matching,
        _matched[version.id],
        version.threadBrand,
        version.blends,
        nextGrid,
        squareRule,
      ),
      onProgress: onProgress,
      canceller: canceller,
    );
    _remember(version.id, matched);
    return pattern;
  }

  /// Adds [details] of the photo to [plain], which comes from [squaresOf].
  Future<StitchPattern> detailed(
    PhotoColors version,
    StitchPattern plain,
    PhotoDetails details, {
    Canceller? canceller,
  }) => runInBackground(
    _detailing(
      plain,
      photo,
      nextGrid,
      version.colors,
      details,
      version.matching,
      squareRule,
      version.threadBrand,
      version.blends,
    ),
    canceller: canceller,
  );

  /// Adds [pattern], which comes from [squaresOf] or [detailed].
  void addPattern(
    PhotoColors version,
    StitchPattern pattern, [
    PhotoDetails details = const PhotoDetails(),
  ]) {
    final squared = SquaredPattern(
      number: nextNumber(version.patterns.map((p) => p.number)),
      squareSize: squareSize,
      exact: exactSize != null,
      rule: squareRule,
      editor: PatternEditor(pattern),
      fabricColor: project.fabricColor,
      extra: SquaredPattern.describe(details),
    );
    version.patterns.add(squared);
    right = ProjectImage.pattern(version, squared);
    _changed();
  }

  /// The stitches of [pattern] as they are now, without symbols.
  Chart draftOf(SquaredPattern pattern) => chartFromEditor(
    pattern.editor,
    saved: pattern.saved,
    id: pattern.id,
    title: project.title,
    fabricColor: pattern.fabricColor,
  ).$1;

  /// Makes a pattern with symbols from [pattern] as it is now. Colours that
  /// are also in [like] get the same symbols. With [replace], that one is
  /// updated instead of adding another.
  FinishedPattern finish(
    SquaredPattern pattern, {
    FinishedPattern? like,
    bool replace = false,
  }) {
    final chart = makePattern(
      draftOf(pattern),
      previous: like?.chart,
      fabric: _fabric(like?.chart.fabric, pattern.fabricColor),
    );
    if (like != null && replace) {
      like.chart = chart;
      _forget(chart.id);
      _changed();
      return like;
    }
    final finished = FinishedPattern(
      number: nextNumber(pattern.patterns.map((p) => p.number)),
      chart: like == null ? chart : chart.copyWith(id: newId(), revision: 1),
    );
    pattern.patterns.add(finished);
    _changed();
    return finished;
  }

  /// The fabric that the user chose, with everything else from [old].
  ChartFabric _fabric(ChartFabric? old, Rgb color) => ChartFabric(
    name: old?.name ?? const ChartFabric().name,
    countPerInch: Fabric.load(storage).countPerInch,
    color: color.value,
    extra: old?.extra ?? const {},
  );

  void setFabric(FinishedPattern finished, Fabric fabric) {
    unawaited(fabric.save(storage));
    changeChart(
      finished,
      finished.chart.copyWith(
        fabric: _fabric(
          finished.chart.fabric,
          Rgb.fromValue(finished.chart.fabric.color),
        ),
      ),
    );
  }

  /// Puts every pattern of the project on fabric of this colour.
  void setFabricColor(Rgb color) {
    for (final pattern in project.versions.expand((v) => v.patterns)) {
      pattern.fabricColor = color;
      _forget(pattern.id);
      for (final finished in pattern.patterns) {
        final chart = finished.chart;
        finished.chart = chart.copyWith(
          fabric: chart.fabric.withColor(color.value),
        );
        _forget(chart.id);
      }
    }
    _changed();
  }

  void changeChart(FinishedPattern finished, Chart chart) {
    finished.chart = chart;
    _changed();
  }

  void removeFinished(ProjectImage image) {
    project.removeFinished(image.colors!, image.pattern!, image.finished!);
    _forget(image.id);
    _changed();
  }

  void remove(ProjectImage image) {
    final version = image.colors;
    if (version == null) return;
    if (image.pattern case final pattern?) {
      project.removePattern(version, pattern);
    } else {
      project.removeColors(version);
    }
    _forget(image.id);
    final remaining = images;
    if (!remaining.contains(left)) left = ProjectImage.photo;
    if (!remaining.contains(right)) right = remaining.last;
    _changed();
  }

  /// Changes [image] with [change], which returns whether it did anything.
  bool editPattern(
    ProjectImage image,
    bool Function(PatternEditor editor) change,
  ) {
    if (!change(image.pattern!.editor)) return false;
    _forget(image.id);
    _changed();
    return true;
  }

  // Pictures and matched photos can be made again at any time, so only a few
  // are kept in memory.
  final _pictures = <String, Future<ui.Image>>{};

  /// Call after changing what [pictureOf] shows for the image with this ID.
  void _forget(String id) =>
      _pictures.removeWhere((key, _) => key.startsWith(id));

  final _matched = <String, MatchedImage>{};

  void _remember(String id, MatchedImage matched) {
    _matched
      ..remove(id)
      ..[id] = matched;
    if (_matched.length > 2) _matched.remove(_matched.keys.first);
  }

  /// Shows a pattern with one pixel for each stitch.
  Future<ui.Image> pictureOf(ProjectImage image, [Highlight? highlight]) {
    final key = highlight == null ? image.id : '${image.id} $highlight';
    final known = _pictures.remove(key);
    final picture = known ?? _makePicture(image, highlight);
    if (known == null) {
      // Try again next time if it fails, for lack of memory perhaps.
      picture.then<void>((_) {}, onError: (_) => _pictures.remove(key));
    }
    // Put it last, as the most recently used.
    _pictures[key] = picture;
    if (_pictures.length > 4) {
      _pictures.remove(
        _pictures.keys.firstWhere((id) => id != ProjectImage.photo.id),
      );
    }
    return picture;
  }

  Future<ui.Image> _makePicture(
    ProjectImage image,
    Highlight? highlight,
  ) async {
    if (image.finished?.chart case final chart?) {
      final colors = _shown([
        Rgb.fromValue(chart.fabric.color),
        for (final color in chart.palette) Rgb.fromValue(color.color),
      ], highlight);
      return pictureFromRgba(
        chart.width,
        chart.height,
        toRgba(
          chart.cells.length,
          (i) => colors[_behind(chart.partStitches[i]) ?? chart.cells[i]],
        ),
      );
    }
    if (image.pattern case final pattern?) {
      return pictureOfStitches(
        pattern.editor.pattern,
        fabric: pattern.fabricColor,
        highlight: highlight,
      );
    }
    final version = image.colors;
    if (version == null) return photoPicture;
    final (matched, rgba) = await runInBackground(
      _matching(photo, version.colors, version.matching),
    );
    _remember(version.id, matched);
    return pictureFromRgba(photo.width, photo.height, rgba);
  }
}

class EncodedProject {
  EncodedProject._(this.bytes, this._charts, this._changes);
  final Uint8List bytes;
  final List<Chart> _charts;
  final int _changes;
}

/// The colour to put behind part stitches that cover their whole square, so
/// that no fabric shows between them. Null for any others.
int? _behind(Quarters? quarters) {
  if (quarters == null || quarters.colors.contains(0)) return null;
  final stitches = quarters.stitches;
  return stitches
      .firstWhere((stitch) => stitch.isLarge, orElse: () => stitches.first)
      .color;
}

List<Rgb> _shown(List<Rgb> colors, Highlight? highlight) => highlight == null
    ? colors
    : [for (final (i, color) in colors.indexed) highlight.show(i, color)];

/// One pixel for each stitch. The ones in [changes] get another colour.
Future<ui.Image> pictureOfStitches(
  StitchPattern pattern, {
  Rgb fabric = const Rgb(255, 255, 255),
  Highlight? highlight,
  Map<int, StitchColor> changes = const {},
}) {
  final colors = _shown([
    fabric,
    for (final color in pattern.palette) color.color,
  ], highlight);
  return pictureFromRgba(
    pattern.width,
    pattern.height,
    toRgba(
      pattern.cells.length,
      (i) => switch (_behind(pattern.partStitches[i])) {
        final color? => colors[color],
        null => changes[i]?.color ?? colors[pattern.cells[i]],
      },
    ),
  );
}

Future<ui.Image> _pictureOf(RgbImage photo) => pictureFromRgba(
  photo.width,
  photo.height,
  toRgba(photo.pixelCount, (i) => photo[i]),
);

// The work for the background. These are top-level functions so that each task
// refers to nothing but its own values.

BizzillaFile Function(OnProgress) _decode(Uint8List file) =>
    (_) => BizzillaFile.decode(file);

/// Reads a pattern from another program, and says what it had to leave out.
Future<(Chart, Map<OxsLeftOut, int>)> readOxs(
  Uint8List file, [
  Canceller? canceller,
]) async {
  final result = await runInBackground(_decodeOxs(file), canceller: canceller);
  final Chart(:width, :height) = result.$1;
  if (workingSize(width, height) != (width: width, height: height)) {
    throw const TooLargeException();
  }
  return result;
}

(Chart, Map<OxsLeftOut, int>) Function(OnProgress) _decodeOxs(Uint8List file) =>
    (_) {
      final OxsFile(:chart, :leftOut) = decodeOxs(file);
      return (chartFromElsewhere(chart), leftOut);
    };

CstitchProject Function(OnProgress) _decodeCstitch(Uint8List file) =>
    (_) => CstitchProject.parse(file);

/// Whether [file] is of a kind that is meant for photographs. Drawings lose
/// their clean edges in those.
bool _isPhotograph(Uint8List file) {
  final kind = img.findFormatForData(file);
  return kind == img.ImageFormat.jpg ||
      kind == img.ImageFormat.webp ||
      // Such as HEIC.
      kind == img.ImageFormat.invalid;
}

Uint8List Function(OnProgress) _adjusting(
  RgbImage photo,
  PhotoAdjustment adjustment, {
  required bool lossless,
}) => (progress) {
  final adjusted = adjustPhoto(
    photo,
    adjustment,
    onProgress: (p) => progress(p / 2),
  );
  progress(0.5);
  final image = img.Image.fromBytes(
    width: adjusted.width,
    height: adjusted.height,
    bytes: adjusted.bytes.buffer,
    numChannels: 3,
  );
  return lossless ? img.encodePng(image) : img.encodeJpg(image, quality: 95);
};

Project Function(OnProgress) _import(
  CstitchProject project,
  RgbImage photo,
  String title,
) =>
    (progress) =>
        importCstitch(project, photo, title: title, onProgress: progress);

(Uint8List, List<Chart>) Function(OnProgress) _encoding(Project project) =>
    (_) {
      final file = project.toFile();
      return (file.encode(), file.charts);
    };

(List<Rgb>, List<StitchColor> blends, MatchedImage, Uint8List) Function(
  OnProgress,
)
_choosing(
  RgbImage photo,
  ThreadBrand? brand,
  Set<String>? mine,
  int? count,
  List<Rgb> picked,
  ColorMatching matching,
  int blendCount,
) => (progress) {
  final all = brand == null ? null : ThreadList.of(brand);
  final threads = mine == null ? all : all!.only(mine);
  final single = count == null
      ? threads!.colors
      : chooseColors(photo, count, picked: picked, threads: threads);
  progress(0.2);
  final blends = threads == null
      ? const <StitchColor>[]
      : chooseBlends(
          photo,
          single,
          blendCount,
          threads: threads,
          matching: matching,
        );
  final colors = [...single, for (final blend in blends) blend.color];
  progress(0.4);
  final (matched, rgba) = _matching(photo, colors, matching)(
    (p) => progress(0.4 + p * 0.6),
  );
  return (colors, blends, matched, rgba);
};

(MatchedImage, Uint8List) Function(OnProgress) _matching(
  RgbImage photo,
  List<Rgb> colors,
  ColorMatching matching,
) => (progress) {
  final matched = matchColors(
    photo,
    colors,
    matching: matching,
    onProgress: progress,
  );
  return (matched, toRgba(photo.pixelCount, (i) => colors[matched.indexes[i]]));
};

(StitchPattern, MatchedImage) Function(OnProgress) _squaring(
  RgbImage photo,
  List<Rgb> colors,
  ColorMatching matching,
  MatchedImage? known,
  ThreadBrand? brand,
  Map<Rgb, StitchColor> blends,
  SquareGrid grid,
  SquareRule rule,
) => (progress) {
  final matched =
      known ??
      matchColors(
        photo,
        colors,
        matching: matching,
        onProgress: (p) => progress(p / 2),
      );
  final pattern = squareImage(
    photo,
    matched,
    grid,
    method: _methodOf(rule),
    brand: brand,
    blends: blends,
    onProgress: (p) => progress(0.5 + p / 2),
  );
  return (pattern, matched);
};

SquareMethod _methodOf(SquareRule rule) => switch (rule) {
  SquareRule.median => SquareMethod.median,
  SquareRule.mostCommon => SquareMethod.mostCommon,
};

StitchPattern Function(OnProgress) _detailing(
  StitchPattern plain,
  RgbImage photo,
  SquareGrid grid,
  List<Rgb> colors,
  PhotoDetails details,
  ColorMatching matching,
  SquareRule rule,
  ThreadBrand? brand,
  Map<Rgb, StitchColor> blends,
) =>
    (_) => addPhotoDetails(
      plain,
      photo,
      grid,
      colors,
      details,
      matching: matching,
      method: _methodOf(rule),
      brand: brand,
      blends: blends,
    );
