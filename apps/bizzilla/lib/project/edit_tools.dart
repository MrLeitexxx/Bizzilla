import 'dart:math';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import 'area_tool.dart';
import 'draw_shape.dart';
import 'highlight.dart';
import 'mirroring.dart';
import 'session.dart';
import 'stitch_kind.dart';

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

  /// What the draw tool makes, or takes out.
  StitchKind get kind => _kind;
  set kind(StitchKind value) => _update(() => _kind = value);
  StitchKind _kind = StitchKind.full;

  /// What dragging draws, when [kind] is a full stitch.
  DrawShape get shape => _shape;
  set shape(DrawShape value) => _update(() => _shape = value);
  DrawShape _shape = DrawShape.free;

  /// Whether what the user draws or fills also appears mirrored.
  Mirroring get mirroring => _mirroring;
  set mirroring(Mirroring value) => _update(() {
    _mirroring = value;
    _placingMiddle = false;
  });
  Mirroring _mirroring = Mirroring.none;

  /// Twice the position of the middle to mirror at, so that it can also lie in
  /// the middle of a square. Null for the middle of the pattern.
  Point<int>? _middle;
  Point<int>? _middleBefore;

  bool get isMiddleMoved => _middle != null;
  void resetMiddle() => _update(() => _middle = null);

  /// Whether the next tap or drag moves the middle, instead of drawing.
  bool get placingMiddle => _placingMiddle;
  bool _placingMiddle = false;
  void placeMiddle() => _update(() => _placingMiddle = true);

  void _moveMiddle(Offset point) {
    int nearest(double at, int side) =>
        (at * 2).round().clamp(1, max(1, side * 2 - 1));
    _middle = Point(
      nearest(point.dx, pattern.width),
      nearest(point.dy, pattern.height),
    );
  }

  Symmetry get symmetry {
    final StitchPattern(:width, :height) = pattern;
    final middle = _middle ?? Point(width, height);
    return Symmetry(
      width,
      height,
      x: _mirroring.hasSides ? middle.x : null,
      y: _mirroring.hasTopAndBottom ? middle.y : null,
    );
  }

  /// Whether the tool draws on both sides of a middle.
  bool get mirrors =>
      _mirroring != Mirroring.none &&
      (_tool == EditTool.draw || _tool == EditTool.fill);

  /// The squares marked for detail.
  final marked = <int>{};

  /// The squares drawn on so far, while the user is still dragging.
  final stroke = <int>{};

  /// The shape that the user is drawing, and how many squares it spans.
  StitchRows shapeStroke = const {};
  Point<int>? shapeSize;

  /// The same for part stitches, with the corners that they cover.
  final partStroke = <int, int>{};

  /// The backstitches that the user is drawing, or taking out.
  var lineStroke = const <StitchLine>{};
  final erasedLines = <StitchLine>{};

  /// Where the user is putting a French knot or a bead, or taking them out.
  var ornamentStroke = const <StitchPoint>{};
  final erasedOrnaments = <StitchPoint>{};

  /// Where the drag started that draws a line or part stitches.
  Offset? _start;

  /// Changes with every movement of a drag, when only the picture needs to be
  /// drawn again.
  final dragged = ValueNotifier(0);

  /// Squares that have changed but aren't in the picture yet.
  final settling = <int, StitchColor?>{};

  /// How to use the tool, as it's set now.
  String get hint => _placingMiddle
      ? texts.middleHint
      : _tool != EditTool.draw
      ? _tool.hint
      : _kind == StitchKind.full
      ? (_shape == DrawShape.free ? _tool.hint : texts.shapeHint)
      : _kind.isPart
      ? texts.partHint
      : _kind.ornament != null
      ? (_erasing ? texts.eraseOrnamentHint : texts.ornamentHint)
      : _erasing
      ? texts.eraseLineHint
      : texts.lineHint;

  EditTool get tool => _tool;
  set tool(EditTool value) => _update(() {
    if (value == _tool) return;
    _erasing = false;
    _placingMiddle = false;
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

  /// Whether everything but one colour fades.
  bool get highlighting => _highlighting;
  set highlighting(bool value) => _update(() => _highlighting = value);
  bool _highlighting = false;

  /// Makes everything but [color] fade, if the user asked for that.
  Highlight? get highlight {
    if (!_highlighting || _image == null) return null;
    // A colour that isn't in the pattern yet becomes the next one.
    final palette = pattern.palette;
    final at = palette.indexOf(_color);
    return Highlight.of(at < 0 ? palette.length + 1 : at + 1, _color.color);
  }

  /// Whether the user highlights a colour that no stitch has.
  bool get highlightsNothing =>
      _highlighting && !pattern.uses().containsKey(_color);

  /// The fabric under the pattern.
  Rgb get fabricColor => _image!.pattern!.fabricColor;
  set fabricColor(Rgb value) => _update(() => _session.setFabricColor(value));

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

  /// The only brand of threads to use, or null for any colour.
  ThreadBrand? get restriction => _restriction;
  set restriction(ThreadBrand? value) => restrictTo(value);

  /// Whether to use only those threads of it that the user has.
  bool get onlyMine =>
      _onlyMine &&
      _restriction != null &&
      _session.storage.myThreads.hasAny(_restriction!);
  bool _onlyMine = false;

  void restrictTo(ThreadBrand? brand, {bool onlyMine = false}) => _update(() {
    _restriction = brand;
    _onlyMine = onlyMine;
    _color = restrict(_color);
  });

  /// The only threads to use, or null for any colour.
  ThreadList? get allowed => switch (_restriction) {
    null => null,
    final brand when onlyMine => _session.storage.myThreads.listOf(brand),
    final brand => ThreadList.of(brand),
  };

  /// The nearest colour that the restriction allows.
  StitchColor restrict(StitchColor color) {
    final threads = allowed;
    if (threads == null) return color;
    if (color.brand == threads.brand &&
        (!onlyMine || threads.withColor(color.color) != null)) {
      return color;
    }
    // A blend of threads that are all allowed.
    if (threadsOfBlend(color)?.every(threads.has) ?? false) return color;
    return StitchColor(threads.closestTo(color.color).color, threads.brand);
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
    _forgetPlaces();
    if (image == null) return;
    final brand = image.colors!.threadBrand;
    _restriction = brand;
    _onlyMine = image.colors!.onlyMine;
    final counts = [
      for (final MapEntry(:key, value: use) in pattern.uses().entries)
        (color: key, count: use.stitches),
    ];
    _color = restrict(
      counts.isEmpty
          ? _color
          : counts.reduce((a, b) => b.count > a.count ? b : a).color,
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

  /// The colour of the stitch at a position: a knot, a bead or a backstitch,
  /// or else what is in that corner of the square.
  StitchColor? colorAt(Offset point) {
    final cell = cellAt(point);
    if (cell == null) return null;
    final StitchPattern(:backstitches, :ornaments) = pattern;
    final color =
        ornaments[ornamentAt(ornaments.keys, point, ornamentRadius)]?.color ??
        backstitches[lineAt(backstitches.keys, point, 0.1)] ??
        pattern.quartersOf(cell)[cornerAt(point)];
    return color == 0 ? null : pattern.palette[color - 1];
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
    if (_placingMiddle) {
      return _update(() {
        _moveMiddle(point);
        _placingMiddle = false;
      });
    }
    final cell = cellAt(point);
    if (cell == null) return;
    switch (_tool) {
      case EditTool.move:
        break;
      case EditTool.select:
        if (area.piece == null) area.clear();
      case EditTool.draw:
        _tapDraw(point, cell);
      case EditTool.fill:
        _edit((editor) => editor.fillAll(symmetry.cells([cell]), ink));
      case EditTool.replace:
        if (colorAt(point) case final old?) replaceColor(old, ink);
      case EditTool.detail:
        mark([cell], remove: erasing);
    }
  }

  void _tapDraw(Offset point, int cell) {
    if (_kind.isPart) {
      final corners = symmetry.parts({cell: _kind.cornersAt(point)});
      _paint(corners.keys, (editor) => editor.paintParts(corners, ink));
    } else if (_kind == StitchKind.full) {
      _edit((editor) => editor.paint(symmetry.cells([cell]), ink));
    } else if (_kind.ornament case final kind?) {
      if (_erasing) {
        final place = _ornamentNear(point);
        if (place == null) return;
        final places = symmetry.points([place]);
        _edit((editor) => editor.removeOrnaments(places));
      } else {
        _putOrnaments(symmetry.points([_placeAt(point)]), kind);
      }
    } else if (_erasing) {
      final line = lineAt(pattern.backstitches.keys, point, _lineReach);
      if (line == null) return;
      final lines = symmetry.lines([line]);
      _edit((editor) => editor.drawLines(lines, null));
    }
  }

  StitchPoint _placeAt(Offset point) =>
      ornamentPlace(point, pattern.width, pattern.height);

  /// The eraser takes the knot or bead that a tap would replace.
  StitchPoint? _ornamentNear(Offset point) =>
      ornamentAt(pattern.ornaments.keys, point, 0.4);

  void _putOrnaments(Iterable<StitchPoint> places, OrnamentKind kind) =>
      _edit((editor) => editor.putOrnaments(places, kind, _color));

  /// How far from a line the eraser still takes it, in squares.
  static const _lineReach = 0.35;

  void _dragDraw(Offset from, Offset to, {required bool even}) {
    final start = _start ??= from;
    if (_kind == StitchKind.full && _shape != DrawShape.free) {
      Point<int> square(Offset point) =>
          Point(point.dx.floor(), point.dy.floor());
      final first = square(start);
      final last = even ? _shape.evenEnd(first, square(to)) : square(to);
      shapeStroke = symmetry.rows(_shape.between(first, last));
      shapeSize = Point(
        (last.x - first.x).abs() + 1,
        (last.y - first.y).abs() + 1,
      );
    } else if (_kind == StitchKind.full) {
      stroke.addAll(symmetry.cells(_between(from, to)));
    } else if (_kind.isPart) {
      // They all face the same way as the first.
      final corners = _kind.cornersAt(start);
      final drawn = symmetry.parts({
        for (final cell in _between(from, to)) cell: corners,
      });
      drawn.forEach((cell, corners) {
        partStroke[cell] = (partStroke[cell] ?? 0) | corners;
      });
    } else if (_erasing) {
      final steps = max(1, ((to - from).distance * 4).ceil());
      for (var i = 0; i <= steps; i++) {
        final point = Offset.lerp(from, to, i / steps)!;
        if (_kind == StitchKind.line) {
          final line = lineAt(pattern.backstitches.keys, point, _lineReach);
          if (line != null) erasedLines.addAll(symmetry.lines([line]));
        } else if (_ornamentNear(point) case final place?) {
          erasedOrnaments.addAll(symmetry.points([place]));
        }
      }
    } else if (_kind.ornament != null) {
      // Goes along until the user lets go.
      ornamentStroke = symmetry.points([_placeAt(to)]);
    } else {
      Point<int> corner(Offset point) => Point(
        point.dx.round().clamp(0, pattern.width),
        point.dy.round().clamp(0, pattern.height),
      );
      lineStroke = symmetry.lines(linesBetween(corner(start), corner(to)));
    }
  }

  void _clearStroke() {
    _start = null;
    stroke.clear();
    shapeStroke = const {};
    shapeSize = null;
    partStroke.clear();
    lineStroke = const {};
    erasedLines.clear();
    ornamentStroke = const {};
    erasedOrnaments.clear();
  }

  /// Whether dragging draws, rather than moves the picture.
  bool get drags =>
      _placingMiddle ||
      switch (_tool) {
        EditTool.select || EditTool.draw || EditTool.detail => true,
        _ => false,
      };

  /// The marks before the current drag, in case it's cancelled.
  Set<int>? _markedBefore;

  /// With [even], shapes are as wide as they are tall.
  void drag(Offset from, Offset to, {bool even = false}) {
    if (_placingMiddle) {
      if (_start == null) {
        _start = from;
        _middleBefore = _middle;
      }
      _moveMiddle(to);
    } else if (_tool == EditTool.select) {
      area.drag(from, to);
    } else if (_tool == EditTool.detail) {
      _markedBefore ??= {...marked};
      _mark(_between(from, to), remove: erasing);
    } else {
      _dragDraw(from, to, even: even);
    }
    dragged.value++;
  }

  void endDrag() {
    if (_placingMiddle) {
      return _update(() {
        _placingMiddle = false;
        _start = null;
      });
    }
    area.endDrag();
    _markedBefore = null;
    final color = ink;
    if (stroke.isNotEmpty || shapeStroke.isNotEmpty) {
      final cells = [...stroke, ..._shapeCells()];
      _clearStroke();
      paintEach({for (final cell in cells) cell: color});
    } else if (partStroke.isNotEmpty) {
      final corners = {...partStroke};
      _clearStroke();
      _paint(corners.keys, (editor) => editor.paintParts(corners, color));
    } else if (ornamentStroke.isNotEmpty) {
      final places = ornamentStroke;
      _clearStroke();
      _putOrnaments(places, _kind.ornament!);
      notifyListeners();
    } else if (erasedOrnaments.isNotEmpty) {
      final places = [...erasedOrnaments];
      _clearStroke();
      _edit((editor) => editor.removeOrnaments(places));
      notifyListeners();
    } else {
      final lines = _erasing ? {...erasedLines} : lineStroke;
      _clearStroke();
      if (lines.isNotEmpty) {
        _edit((editor) => editor.drawLines(lines, color));
      }
      notifyListeners();
    }
  }

  /// Whether the user is drawing over square number [cell].
  bool isDrawnOn(int cell) =>
      stroke.contains(cell) ||
      (shapeStroke[cell ~/ pattern.width]?.any(
            (part) =>
                cell % pattern.width >= part.$1 &&
                cell % pattern.width < part.$2,
          ) ??
          false);

  /// The squares of the shape that are on the pattern.
  Iterable<int> _shapeCells() sync* {
    final StitchPattern(:width, :height) = pattern;
    for (final MapEntry(key: y, value: parts) in shapeStroke.entries) {
      if (y < 0 || y >= height) continue;
      for (final (left, right) in parts) {
        for (var x = max(0, left); x < min(width, right); x++) {
          yield y * width + x;
        }
      }
    }
  }

  void cancelDrag() => _update(() {
    if (_placingMiddle && _start != null) _middle = _middleBefore;
    area.cancelDrag();
    _clearStroke();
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
    final found = colorAt(point);
    if (found == null) return;
    color = found;
    _pickedCell = cell;
  }

  /// Gives the marked squares more suitable colours.
  bool addDetail() {
    final grid = _session.gridOf(_image!.pattern!);
    final changed = _edit(
      (editor) => editor.addDetail(
        _session.photo,
        grid,
        marked,
        detailColors,
        threads: allowed,
      ),
    );
    clearMarks();
    return changed;
  }

  bool replaceColor(StitchColor from, StitchColor? to) =>
      replaceColors({from: to});

  bool replaceColors(Map<StitchColor, StitchColor?> replacements) =>
      _edit((editor) => editor.replaceColors(replacements));

  void paintEach(Map<int, StitchColor?> colors) =>
      _paint(colors.keys, (editor) => editor.paintEach(colors));

  /// Puts loose stitches in the pattern, in one step.
  void place(Piece piece, Point<int> corner, {Rectangle<int>? from}) {
    final (width, height) = (pattern.width, pattern.height);
    Iterable<int> cellsIn(Rectangle<int> area) sync* {
      for (var y = max(0, area.top); y < min(height, area.bottom); y++) {
        for (var x = max(0, area.left); x < min(width, area.right); x++) {
          yield y * width + x;
        }
      }
    }

    _paint({
      if (from != null) ...cellsIn(from),
      ...cellsIn(Rectangle(corner.x, corner.y, piece.width, piece.height)),
    }, (editor) => editor.place(piece, corner.x, corner.y, from: from));
  }

  /// Changes stitches in [cells], and shows them until the new picture is
  /// ready.
  void _paint(Iterable<int> cells, bool Function(PatternEditor editor) change) {
    if (_edit(change)) {
      // Drawing very many one by one takes longer than the picture.
      if (cells.length <= 20000) {
        settling.addAll({
          for (final cell in cells) cell: pattern.colorOf(cell),
        });
      }
      notifyListeners();
      _session.pictureOf(_image!, highlight).whenComplete(() {
        // Unless the user drew something else in the meantime.
        cells.forEach(settling.remove);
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

  bool _edit(bool Function(PatternEditor editor) change) {
    if (_image == null) return false;
    final before = pattern;
    final changed = _session.editPattern(_image!, change);
    // Undoing and redoing may do that too.
    if (!identical(pattern, before)) {
      area.clear();
      _forgetPlaces();
      resized?.call();
      notifyListeners();
    }
    return changed;
  }

  /// Adds rows and columns at the sides of the pattern, or cuts them off.
  void resize(CanvasChange change) => _edit((editor) => editor.resize(change));

  /// Called when the size of the pattern has changed.
  VoidCallback? resized;

  /// Forgets every square, when they are about to become others.
  void _forgetPlaces() {
    marked.clear();
    _clearStroke();
    settling.clear();
    _middle = null;
    _placingMiddle = false;
    _pickedCell = null;
  }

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
