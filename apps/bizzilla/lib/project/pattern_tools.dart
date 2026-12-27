import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../export/threads_in_use.dart';
import 'highlight.dart';
import 'project.dart';
import 'session.dart';
import 'stitched_size.dart' as size;

enum PatternView {
  symbols,
  colors,
  both;

  String get label => switch (this) {
    symbols => texts.viewSymbols,
    colors => texts.stageColors,
    both => texts.viewBoth,
  };
}

/// What the pattern screen shows, and what the user can do there.
class PatternTools extends ChangeNotifier {
  PatternTools(this._session)
    : _showMap = _session.storage.get<bool>('showMiniMap') ?? true;

  final ProjectSession _session;

  ProjectImage? _image;
  PatternView _view = PatternView.symbols;
  bool _showMap;
  int? _selected;

  // Not saved, unlike the undo steps of the stitches.
  final _undo = <String, List<Chart>>{};
  final _redo = <String, List<Chart>>{};

  /// A finished pattern, or one that has no symbols yet. Null if there are
  /// none.
  ProjectImage? get image => _image;
  FinishedPattern? get finished => _image?.finished;
  Chart? get chart => finished?.chart;

  /// Whether the stitches have changed since the pattern was made.
  bool get isOutdated => _isOutdated;
  bool _isOutdated = false;

  List<ChartThreadInUse> _threads = const [];
  List<StitchSymbol> _symbols = const [];

  /// The colours of [chart], in order of their numbers.
  List<ChartThreadInUse> get threads => _threads;
  StitchSymbol symbolOf(int cell) => _symbols[cell - 1];

  PatternView get view => _view;
  set view(PatternView value) {
    _view = value;
    notifyListeners();
  }

  bool get showMap => _showMap;
  set showMap(bool value) {
    _showMap = value;
    _session.storage.set('showMiniMap', value);
    notifyListeners();
  }

  /// The colour that the user pointed at, as the squares refer to it.
  ChartThreadInUse? get selected =>
      _threads.where((thread) => thread.cell == _selected).firstOrNull;

  /// Makes everything but the selected colour fade, if the user asked for that.
  Highlight? get highlight => switch (selected) {
    final thread? when _session.tools.highlighting => Highlight.of(
      thread.cell,
      Rgb.fromValue(thread.color),
    ),
    _ => null,
  };

  void select(int? cell) {
    _selected = cell == 0 ? null : cell;
    notifyListeners();
  }

  /// All finished patterns, and those that can be finished.
  List<ProjectImage> get images => [
    for (final version in _session.project.versions)
      for (final pattern in version.patterns)
        if (pattern.patterns.isNotEmpty)
          for (final finished in pattern.patterns)
            ProjectImage.finished(version, pattern, finished)
        else if (!pattern.hidden)
          ProjectImage.pattern(version, pattern),
  ];

  /// Shows the pattern that the user worked on last.
  void start() {
    final all = images;
    final worked = _session.right.pattern;
    final current = all.where((image) => image == _image).firstOrNull;
    if (current != null && (worked == null || current.pattern == worked)) {
      _open(current);
    } else {
      _open(
        all.where((image) => image.pattern == worked).lastOrNull ??
            all.lastOrNull,
      );
    }
  }

  void open(ProjectImage image) {
    _open(image);
    if (!image.pattern!.hidden) {
      _session
        ..right = ProjectImage.pattern(image.colors!, image.pattern!)
        ..refresh();
    }
    notifyListeners();
  }

  void _open(ProjectImage? image) {
    if (image != _image) _selected = null;
    _image = image;
    final chart = image?.finished?.chart;
    _isOutdated =
        chart != null &&
        !sameStitches(_session.draftOf(image!.pattern!), chart);
    _load();
  }

  void _load() {
    final chart = this.chart;
    _threads = chart == null ? const [] : threadsInUse(chart);
    _symbols = chart == null ? const [] : symbolsOf(chart);
  }

  /// Whether there are symbols for all colours.
  bool get canFinish =>
      _image!.pattern!.editor.pattern.uses().length <= StitchSymbol.all.length;

  /// Gives the stitches symbols. With [replace], that updates the pattern on
  /// screen; otherwise it makes another. Colours keep their symbols either
  /// way.
  void finish({bool replace = false}) {
    final image = _image!;
    final finished = _session.finish(
      image.pattern!,
      like: image.finished,
      replace: replace,
    );
    if (replace) {
      _undo.remove(finished.chart.id);
      _redo.remove(finished.chart.id);
      _selected = null;
    }
    _open(ProjectImage.finished(image.colors!, image.pattern!, finished));
    notifyListeners();
  }

  void remove() {
    final pattern = _image!.pattern!;
    _session.removeFinished(_image!);
    final all = images;
    _open(
      all.where((image) => image.pattern == pattern).lastOrNull ??
          all.lastOrNull,
    );
    notifyListeners();
  }

  void setFabric(size.Fabric fabric, Rgb color) {
    _session.setFabric(finished!, fabric);
    if (color.value != chart!.fabric.color) _session.setFabricColor(color);
    notifyListeners();
  }

  void useSymbol(int cell, StitchSymbol symbol) {
    final chart = this.chart!;
    if (symbolOf(cell) == symbol) return;
    (_undo[chart.id] ??= []).add(chart);
    _redo.remove(chart.id);
    _show(changeSymbol(chart, cell - 1, symbol));
  }

  bool get canUndo => _undo[chart?.id]?.isNotEmpty ?? false;
  bool get canRedo => _redo[chart?.id]?.isNotEmpty ?? false;

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(Map<String, List<Chart>> from, Map<String, List<Chart>> to) {
    final chart = this.chart;
    final steps = from[chart?.id];
    if (chart == null || steps == null || steps.isEmpty) return;
    (to[chart.id] ??= []).add(chart);
    // Only the symbols: the fabric may have changed since.
    _show(chart.copyWith(palette: steps.removeLast().palette));
  }

  void _show(Chart chart) {
    _session.changeChart(finished!, chart);
    _load();
    notifyListeners();
  }
}
