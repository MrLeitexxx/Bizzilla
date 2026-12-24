import 'dart:math';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import 'area_tool.dart';
import 'session.dart';

enum EditTool {
  move,
  select,
  draw,
  fill,
  replace,
  detail;

  String get label => switch (this) {
    move => texts.toolMove,
    select => texts.toolSelect,
    draw => texts.toolDraw,
    fill => texts.toolFill,
    replace => texts.replace,
    detail => texts.toolDetail,
  };

  String get hint => switch (this) {
    move => texts.toolMoveHint,
    select => texts.toolSelectHint,
    draw => texts.toolDrawHint,
    fill => texts.toolFillHint,
    replace => texts.toolReplaceHint,
    detail => texts.toolDetailHint,
  };
}

/// The tools of the edit screen, and the pattern they work on.
class EditTools extends ChangeNotifier {
  EditTools(this._session)
    : _showGrid = _session.storage.get<bool>('showGrid') ?? true,
      _gridColor = Rgb.fromValue(
        (_session.storage.get<int>('gridColor') ?? 0x808080) & 0xffffff,
      );

  final ProjectSession _session;

  ProjectImage? _image;
  EditTool _tool = EditTool.move;
  StitchColor _color = const StitchColor(Rgb(0, 0, 0));
  ThreadBrand? _restriction;
  bool _showGrid;
  Rgb _gridColor;
  int detailColors = 8;

  /// Whether the tools take stitches out instead of adding them. For the detail
  /// tool, that's marks.
  bool get erasing => _erasing;
  set erasing(bool value) => _update(() => _erasing = value);
  bool _erasing = false;

  /// What to draw, fill and replace with. Null is bare fabric.
  StitchColor? get ink => _erasing ? null : _color;

  /// The squares marked for detail.
  final marked = <int>{};

  /// The squares drawn on so far, while the user is still dragging.
  final stroke = <int>{};

  /// Changes with every movement of a drag, when only the picture needs to be
  /// drawn again.
  final dragged = ValueNotifier(0);

  /// Squares that have changed but aren't in the picture yet.
  final settling = <int, StitchColor?>{};

  EditTool get tool => _tool;
  set tool(EditTool value) => _update(() {
    if (value == _tool) return;
    _erasing = false;
    area
      ..place()
      ..clear();
    _tool = value;
  });

  bool get showGrid => _showGrid;
  set showGrid(bool value) {
    _update(() => _showGrid = value);
    _session.storage.set('showGrid', value);
  }

  Rgb get gridColor => _gridColor;
  set gridColor(Rgb value) {
    _update(() => _gridColor = value);
    _session.storage.set('gridColor', value.value);
  }

  /// The colour to draw, fill and replace with.
  StitchColor get color => _color;
  set color(StitchColor value) => _update(() {
    if (_tool != EditTool.detail) _erasing = false;
    _color = restrict(value);
    _pickedCell = null;
  });

  /// The square the colour was picked up from, if it was. The colour chooser
  /// then offers the photo's colours in that square too.
  int? get pickedCell => _pickedCell;
  int? _pickedCell;

  /// The only threads to use, or null for any colour.
  ThreadBrand? get restriction => _restriction;
  set restriction(ThreadBrand? value) => _update(() {
    _restriction = value;
    _color = restrict(_color);
  });

  /// The nearest colour that the restriction allows.
  StitchColor restrict(StitchColor color) {
    final brand = _restriction;
    if (brand == null || color.brand == brand) return color;
    return StitchColor(
      ThreadList.of(brand).closestTo(color.color).color,
      brand,
    );
  }

  void _update(void Function() change) {
    change();
    notifyListeners();
  }

  /// For [area], which works on behalf of these tools.
  void update(void Function() change) => _update(change);
  bool edit(bool Function(PatternEditor editor) change) => _edit(change);

  /// The area that is selected, and what is moving around above the pattern.
  late final area = AreaTool(this);

  void setDetail(int colors) => _update(() => detailColors = colors);

  /// The pattern to edit: the last one that was, unless the user has looked at
  /// another since. Null if there are none.
  ProjectImage? get image => _image;

  void start() {
    final patterns = _session.images.where((i) => i.pattern != null);
    if (_session.right.pattern != null) {
      _open(_session.right);
    } else if (!patterns.contains(_image)) {
      _open(patterns.lastOrNull);
    }
  }

  void open(ProjectImage image) {
    _open(image);
    _session
      ..right = image
      ..refresh();
  }

  void _open(ProjectImage? image) {
    if (image == _image) return;
    if (_image != null) area.clear();
    _image = image;
    marked.clear();
    stroke.clear();
    settling.clear();
    _pickedCell = null;
    if (image == null) return;
    final brand = image.colors!.threadBrand;
    _restriction = brand;
    final counts = editor.pattern.stitchCounts().entries;
    _color = restrict(
      counts.isEmpty
          ? _color
          : counts.reduce((a, b) => b.value > a.value ? b : a).key,
    );
  }

  PatternEditor get editor => _image!.pattern!.editor;
  StitchPattern get pattern => editor.pattern;

  /// The square at a position, or null if that is outside the pattern.
  int? cellAt(Offset point) {
    final (x, y) = (point.dx.floor(), point.dy.floor());
    if (x < 0 || y < 0 || x >= pattern.width || y >= pattern.height) {
      return null;
    }
    return y * pattern.width + x;
  }

  /// The squares on the way between two positions, without gaps.
  Iterable<int> _between(Offset from, Offset to) sync* {
    final steps = max((to.dx - from.dx).abs(), (to.dy - from.dy).abs()).ceil();
    for (var i = 0; i <= steps; i++) {
      final cell = cellAt(steps == 0 ? to : Offset.lerp(from, to, i / steps)!);
      if (cell != null) yield cell;
    }
  }

  void tap(Offset point) {
    final cell = cellAt(point);
    if (cell == null) return;
    switch (_tool) {
      case EditTool.move:
        break;
      case EditTool.select:
        if (area.piece == null) area.clear();
      case EditTool.draw:
        _edit((editor) => editor.paint([cell], ink));
      case EditTool.fill:
        _edit((editor) => editor.fill(cell, ink));
      case EditTool.replace:
        if (pattern.colorOf(cell) case final old?) replaceColor(old, ink);
      case EditTool.detail:
        mark([cell], remove: erasing);
    }
  }

  /// Whether dragging draws, rather than moves the picture.
  bool get drags => switch (_tool) {
    EditTool.select || EditTool.draw || EditTool.detail => true,
    _ => false,
  };

  /// The marks before the current drag, in case it's cancelled.
  Set<int>? _markedBefore;

  void drag(Offset from, Offset to) {
    if (_tool == EditTool.select) {
      area.drag(from, to);
    } else if (_tool == EditTool.detail) {
      _markedBefore ??= {...marked};
      _mark(_between(from, to), remove: erasing);
    } else {
      stroke.addAll(_between(from, to));
    }
    dragged.value++;
  }

  void endDrag() {
    area.endDrag();
    _markedBefore = null;
    if (stroke.isEmpty) return notifyListeners();
    final cells = [...stroke];
    stroke.clear();
    final color = ink;
    paintEach({for (final cell in cells) cell: color});
  }

  void cancelDrag() => _update(() {
    area.cancelDrag();
    stroke.clear();
    if (_markedBefore case final before?) {
      marked
        ..clear()
        ..addAll(before);
    }
    _markedBefore = null;
  });

  void _mark(Iterable<int> cells, {required bool remove}) =>
      remove ? marked.removeAll(cells) : marked.addAll(cells);

  void mark(Iterable<int> cells, {bool remove = false}) =>
      _update(() => _mark(cells, remove: remove));

  void unmark(Offset from, Offset to) => mark(_between(from, to), remove: true);

  void clearMarks() => _update(marked.clear);

  void pickUp(Offset point) {
    final cell = cellAt(point);
    final found = cell == null ? null : pattern.colorOf(cell);
    if (found == null) return;
    color = found;
    _pickedCell = cell;
  }

  /// Gives the marked squares more suitable colours.
  bool addDetail() {
    final grid = _session.gridOf(_image!.pattern!);
    final brand = _restriction;
    final changed = _edit(
      (editor) => editor.addDetail(
        _session.photo,
        grid,
        marked,
        detailColors,
        threads: brand == null ? null : ThreadList.of(brand),
      ),
    );
    clearMarks();
    return changed;
  }

  bool replaceColor(StitchColor from, StitchColor? to) =>
      replaceColors({from: to});

  bool replaceColors(Map<StitchColor, StitchColor?> replacements) =>
      _edit((editor) => editor.replaceColors(replacements));

  /// Changes stitches, and shows them until the new picture is ready.
  void paintEach(Map<int, StitchColor?> colors) {
    // Drawing very many one by one takes longer than the picture.
    if (colors.length <= 20000) settling.addAll(colors);
    if (_edit((editor) => editor.paintEach(colors))) {
      _session.pictureOf(_image!).whenComplete(() {
        // Unless the user drew something else in the meantime.
        colors.keys.forEach(settling.remove);
        if (hasListeners) notifyListeners();
      }).ignore();
    } else {
      _update(settling.clear);
    }
  }

  /// While stitches are moving, that is what undo stops.
  void undo() {
    if (area.piece != null) return area.cancel();
    _edit((editor) => editor.undo());
  }

  void redo() => _edit((editor) => editor.redo());

  bool _edit(bool Function(PatternEditor editor) change) =>
      _image != null && _session.editPattern(_image!, change);

  /// The photo's colours in one square, the most common first.
  List<StitchColor> photoColors(int cell) {
    final photo = _session.photo;
    final square = _session.gridOf(_image!.pattern!).pixelsOf(cell);
    final counts = <Rgb, int>{};
    for (var y = square.top; y < square.bottom; y++) {
      for (var x = square.left; x < square.right; x++) {
        counts.update(
          photo[y * photo.width + x],
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
    }
    final colors = counts.keys.toList()
      ..sort((a, b) => counts[b]! - counts[a]!);
    return {for (final color in colors) restrict(StitchColor(color))}.toList();
  }
}
