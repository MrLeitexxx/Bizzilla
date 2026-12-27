import 'dart:math';
import 'dart:ui' show PointMode;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/area_tool.dart';
import '../project/draw_shape.dart';
import '../project/edit_tools.dart';
import '../project/mirroring.dart';
import '../project/session.dart';
import '../project/stitch_kind.dart';
import '../widgets/color_names.dart';
import '../widgets/detail_painter.dart';
import '../widgets/fabric_color.dart';
import '../widgets/grid.dart';
import '../widgets/highlight_button.dart';
import '../widgets/loose_piece.dart';
import '../widgets/ornaments.dart';
import '../widgets/photo_view.dart';
import '../widgets/picture_loader.dart';
import '../widgets/stage.dart';
import '../widgets/stitch_kind_icon.dart';
import 'canvas_size_dialog.dart';
import 'color_chooser.dart';
import 'confetti_screen.dart';
import 'motifs_screen.dart';
import 'rare_colors_dialog.dart';
import 'text_dialog.dart';

/// Keys for the edit screen.
Map<ShortcutActivator, VoidCallback> editShortcuts(ProjectSession session) {
  final tools = session.tools;
  return {
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true): tools.undo,
    const SingleActivator(LogicalKeyboardKey.keyY, control: true): tools.redo,
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true):
        tools.redo,
    const SingleActivator(LogicalKeyboardKey.keyG): () =>
        tools.showGrid = !tools.showGrid,
    const SingleActivator(LogicalKeyboardKey.keyH): () =>
        tools.highlighting = !tools.highlighting,
    const SingleActivator(LogicalKeyboardKey.keyE): () =>
        tools.erasing = !tools.erasing,
    for (final (key, tool) in const [
      (LogicalKeyboardKey.digit1, EditTool.move),
      (LogicalKeyboardKey.digit2, EditTool.draw),
      (LogicalKeyboardKey.digit3, EditTool.fill),
      (LogicalKeyboardKey.digit4, EditTool.replace),
      (LogicalKeyboardKey.digit5, EditTool.detail),
      (LogicalKeyboardKey.digit6, EditTool.select),
    ])
      if (tool != EditTool.detail || !session.project.isBlank)
        SingleActivator(key): () => tools.tool = tool,
    ..._areaShortcuts(tools),
  };
}

/// Selecting works with any tool, and pressing Escape stops everything.
Map<ShortcutActivator, VoidCallback> _areaShortcuts(EditTools tools) {
  final area = tools.area;
  return {
    const SingleActivator(LogicalKeyboardKey.escape): () => tools
      ..clearMarks()
      ..area.cancel(),
    const SingleActivator(LogicalKeyboardKey.keyA, control: true): () {
      if (tools.image == null) return;
      tools.tool = EditTool.select;
      area.selectAll();
    },
    if (tools.tool == EditTool.select) ...{
      const SingleActivator(LogicalKeyboardKey.keyC, control: true): area.copy,
      const SingleActivator(LogicalKeyboardKey.keyX, control: true): area.cut,
      for (final key in const [
        LogicalKeyboardKey.delete,
        LogicalKeyboardKey.backspace,
      ])
        SingleActivator(key): area.erase,
    },
    if (area.piece != null) ...{
      for (final (key, x, y) in const [
        (LogicalKeyboardKey.arrowLeft, -1, 0),
        (LogicalKeyboardKey.arrowRight, 1, 0),
        (LogicalKeyboardKey.arrowUp, 0, -1),
        (LogicalKeyboardKey.arrowDown, 0, 1),
      ])
        SingleActivator(key): () => area.nudge(x, y),
    },
  };
}

/// Stage 3: change the stitches of a pattern.
class EditScreen extends StatefulWidget {
  const EditScreen(this.session, this.stage, {super.key});

  final ProjectSession session;
  final Stage stage;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  bool _showPhoto = false;
  bool get _hasPhoto => !_session.project.isBlank;
  bool _holding = false;

  /// The colour under the mouse.
  final _hovered = ValueNotifier<StitchColor?>(null);

  ProjectSession get _session => widget.session;
  ViewPosition get _position => widget.stage.position;
  EditTools get _tools => _session.tools;
  AreaTool get _area => _tools.area;

  final _pieces = PiecePictures();

  @override
  void initState() {
    super.initState();
    _tools
      ..start()
      ..resized = _position.fit;
  }

  @override
  void dispose() {
    _hovered.dispose();
    _pieces.dispose();
    super.dispose();
  }

  Future<void> _chooseColor([Offset? point]) async {
    final cell = point == null ? _tools.pickedCell : _tools.cellAt(point);
    final color = await chooseColor(
      context,
      _session,
      title: texts.colorToUse,
      current: (point == null ? null : _tools.colorAt(point)) ?? _tools.color,
      cell: cell,
    );
    if (color != null) _tools.color = color;
  }

  Future<void> _changeColor(StitchColor old) async {
    final color = await chooseColor(
      context,
      _session,
      title: texts.replaceNamed(describeColor(old)),
      current: old,
    );
    if (color != null) _tools.replaceColor(old, color);
  }

  Future<void> _replaceRare() async {
    final chosen = await showRareColors(context, _tools.pattern);
    if (chosen != null) _tools.replaceColors(chosen);
  }

  Future<void> _removeConfetti() async {
    final changes = await showConfettiScreen(
      context,
      _tools.pattern,
      fabric: _tools.fabricColor,
      within: _area.piece == null ? _area.cells : null,
    );
    if (changes != null) _tools.paintEach(changes);
  }

  void _paste() {
    final piece = copiedPiece;
    if (piece != null) _hold(piece);
  }

  Future<void> _addText() async {
    final piece = await chooseText(
      context,
      _session.storage,
      _tools.color,
      fabric: _tools.fabricColor,
    );
    if (piece != null) _hold(piece);
  }

  Future<void> _addMotif() async {
    final (piece, center) = await showMotifs(context, _session) ?? (null, null);
    if (piece != null) _hold(piece, center);
  }

  /// Puts [piece] with its middle at [center], or where the user is looking.
  void _hold(Piece piece, [Offset? center]) {
    _tools.tool = EditTool.select;
    _area.hold(piece, center ?? _position.center);
  }

  Future<void> _chooseFabricColor() async {
    final color = await chooseFabricColor(context, _tools.fabricColor);
    if (color != null) _tools.fabricColor = color;
  }

  Future<void> _chooseSize() async {
    final change = await chooseCanvasSize(context, _session, _tools.image!);
    if (change != null) _tools.resize(change);
  }

  Future<void> _chooseGridColor() async {
    final colors = {
      0x000000: texts.black,
      0x808080: texts.grey,
      0xffffff: texts.white,
      0xd32f2f: texts.red,
      0xffc107: texts.yellow,
      0x388e3c: texts.green,
      0x1976d2: texts.blue,
      0xc2185b: texts.pink,
    };
    final color = await showDialog<Rgb>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(texts.gridColor),
        contentPadding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final MapEntry(key: value, value: name) in colors.entries)
                IconButton(
                  tooltip: name,
                  onPressed: () => Navigator.pop(context, Rgb.fromValue(value)),
                  icon: ColorSwatchBox(Rgb.fromValue(value), size: 48),
                ),
            ],
          ),
        ],
      ),
    );
    if (color != null) _tools.gridColor = color;
  }

  void _addDetail() {
    if (_tools.addDetail()) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(texts.alreadyBest)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tools,
    builder: (context, _) {
      final image = _tools.image;
      final canAddDetail =
          _tools.tool == EditTool.detail && _tools.marked.isNotEmpty;
      widget.stage
        ..image = image
        ..images = [
          for (final other in _session.images)
            if (other.pattern != null) other,
        ]
        ..onImage = _tools.open
        ..next = image == null
            ? null
            : canAddDetail
            ? _addDetail
            : _area.piece != null
            ? _area.place
            : null
        ..paste = _paste;
      if (image == null) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(texts.patternFirst),
          ),
        );
      }
      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900 && !isLowScreen(context);
          final controls = _controls(context, wide: wide);
          if (isLowScreen(context)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _patternView(image, touch: true)),
                const VerticalDivider(width: 1),
                SizedBox(
                  width: 280,
                  child: SingleChildScrollView(
                    child: Column(children: [_header(image), controls]),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              _header(image),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (wide && _showPhoto) ...[
                      Expanded(child: _photoView(image)),
                      const VerticalDivider(width: 8),
                    ],
                    Expanded(
                      // Keeps the picture when the photo appears beside it.
                      key: const ValueKey('pattern'),
                      child: _patternView(image, touch: !wide),
                    ),
                    if (wide) ...[
                      const VerticalDivider(width: 1),
                      SizedBox(width: 260, child: _colorList()),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              ControlsBelow(available: constraints.maxHeight, child: controls),
            ],
          );
        },
      );
    },
  );

  Widget _header(ProjectImage image) => Padding(
    padding: const EdgeInsets.only(left: 12),
    child: Row(
      children: [
        Expanded(
          child: DropdownButton<ProjectImage>(
            value: image,
            isExpanded: true,
            underline: const SizedBox(),
            items: [
              for (final other in widget.stage.images)
                DropdownMenuItem(
                  value: other,
                  child: Text(other.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (other) => _tools.open(other!),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.undo),
          tooltip: texts.undo,
          onPressed: _tools.editor.canUndo ? _tools.undo : null,
        ),
        IconButton(
          icon: const Icon(Icons.redo),
          tooltip: texts.redo,
          onPressed: _tools.editor.canRedo ? _tools.redo : null,
        ),
        // There, it's only in the menu.
        if (!isLowScreen(context)) HighlightButton(_tools),
        PopupMenuButton<VoidCallback>(
          icon: const Icon(Icons.tune),
          tooltip: texts.patternOptions,
          onSelected: (action) => action(),
          itemBuilder: (context) => [
            if (isLowScreen(context)) highlightMenuItem(_tools),
            CheckedPopupMenuItem(
              value: () => _tools.showGrid = !_tools.showGrid,
              checked: _tools.showGrid,
              child: Text(texts.showGrid),
            ),
            PopupMenuItem(
              value: _chooseGridColor,
              child: Text(texts.gridColorMenu),
            ),
            PopupMenuItem(
              value: _chooseFabricColor,
              child: Text(texts.fabricColorMenu),
            ),
            PopupMenuItem(
              value: _chooseSize,
              child: Text(texts.canvasSizeMenu),
            ),
          ],
        ),
      ],
    ),
  );

  Size get _size =>
      Size(_tools.pattern.width.toDouble(), _tools.pattern.height.toDouble());

  /// The photo, in squares of the pattern so that both show the same part.
  Widget _photoView(ProjectImage image) {
    final grid = _session.gridOf(image.pattern!);
    final (width, height) = (grid.stitchWidth, grid.stitchHeight);
    final photo =
        Offset(grid.left.toDouble(), grid.top.toDouble()) &
        Size(_session.photo.width / width, _session.photo.height / height);
    return PhotoView(
      picture: _session.photoPicture,
      photoSize: _size,
      covered: photo,
      position: _position,
      label: texts.yourPhoto,
      actions: PhotoActions(
        onPick: (point) {
          // Rows and columns that were added have no photo.
          if (!photo.contains(point)) return;
          _tools.color = StitchColor(
            _session.photoColorAt((point - photo.topLeft).scale(width, height)),
          );
        },
        onChoose: _chooseColor,
      ),
    );
  }

  Widget _patternView(ProjectImage image, {required bool touch}) => Stack(
    children: [
      Positioned.fill(
        child: PictureLoader(
          session: _session,
          image: image,
          highlight: _tools.highlight,
          builder: (_, picture) => PhotoView(
            picture: picture,
            photoSize: _size,
            // Still the old size while the next one loads.
            covered:
                Offset.zero &
                Size(picture.width.toDouble(), picture.height.toDouble()),
            position: _position,
            label: image.label,
            paintOver: _paintOver,
            repaint: Listenable.merge([_tools, _tools.dragged, _pieces]),
            actions: PhotoActions(
              onTap: _tools.tap,
              onDrag: _tools.drags
                  ? (from, to) => _tools.drag(
                      from,
                      to,
                      even: HardwareKeyboard.instance.isShiftPressed,
                    )
                  : null,
              onDragEnd: _tools.endDrag,
              onDragCancel: _tools.cancelDrag,
              onPick: _tools.tool == EditTool.detail
                  ? (point) => _tools.unmark(point, point)
                  : _tools.pickUp,
              onChoose: _chooseColor,
              onRightDrag: _tools.tool == EditTool.detail
                  ? _tools.unmark
                  : null,
              onHover: (point) {
                _hovered.value = point == null ? null : _tools.colorAt(point);
              },
            ),
          ),
        ),
      ),
      if (_holding)
        Positioned.fill(
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: _photoView(image),
          ),
        ),
      if (touch) ...[
        Positioned(
          right: 8,
          bottom: 8,
          child: ZoomButtons(_position, onlyFit: true),
        ),
        if (_hasPhoto)
          Positioned(
            left: 8,
            bottom: 8,
            child: HoldButton(
              label: texts.holdForPhoto,
              isHeld: _holding,
              onChanged: (held) => setState(() => _holding = held),
            ),
          ),
      ],
    ],
  );

  /// Draws unfinished strokes, marks and the grid. One unit is one square.
  void _paintOver(Canvas canvas, Rect visible, double scale) {
    final width = _tools.pattern.width;
    Rect squareOf(int cell) => Rect.fromLTWH(
      (cell % width).toDouble(),
      (cell ~/ width).toDouble(),
      1,
      1,
    );
    final highlight = _tools.highlight;
    final fabric = _tools.fabricColor;
    Color looksOf(StitchColor? color) => colorOnScreen(switch (highlight) {
      final highlight? when color != _tools.color => highlight.fade(
        color?.color ?? fabric,
      ),
      _ => color?.color ?? fabric,
    });
    final paint = Paint()..isAntiAlias = false;
    for (final MapEntry(key: cell, value: color) in _tools.settling.entries) {
      canvas.drawRect(squareOf(cell), paint..color = looksOf(color));
    }
    paint.color = looksOf(_tools.ink);
    for (final cell in _tools.stroke) {
      canvas.drawRect(squareOf(cell), paint);
    }
    final whole = Offset.zero & _size;
    for (final MapEntry(key: y, value: parts) in _tools.shapeStroke.entries) {
      for (final (left, right) in parts) {
        final row = Rect.fromLTRB(left + 0.0, y + 0.0, right + 0.0, y + 1.0);
        if (row.overlaps(whole)) canvas.drawRect(row.intersect(whole), paint);
      }
    }

    final details = _details();
    // A full stitch that is losing a part.
    paint.color = looksOf(null);
    for (final cell in _tools.partStroke.keys) {
      canvas.drawRect(squareOf(cell), paint);
    }
    details.paintParts(canvas, visible);

    final line = Paint()..strokeWidth = min(2 / scale, 0.2);
    for (final cell in _tools.marked) {
      final square = squareOf(cell);
      if (!square.overlaps(visible)) continue;
      final under = _tools.pattern.colorOf(cell)?.color;
      line.color = (under?.intensity ?? 765) > 380
          ? Colors.black
          : Colors.white;
      canvas
        ..drawLine(square.topLeft, square.bottomRight, line)
        ..drawLine(square.topRight, square.bottomLeft, line);
    }

    _paintBareFabric(canvas, visible, scale);
    paintLoosePiece(canvas, _area, _pieces, looksOf(null));
    if (_tools.showGrid) {
      paintGrid(canvas, visible, scale, colorOnScreen(_tools.gridColor));
    }
    // The grid would hide them.
    _paintLines(canvas, visible, scale, details);
    paintSelection(canvas, _area, scale);
    if (_tools.mirrors) paintMiddle(canvas, _tools.symmetry, scale);
  }

  /// The part stitches and lines, with the changes that the user is making.
  DetailPainter _details() {
    final pattern = _tools.pattern;
    final StitchPattern(:width, :palette) = pattern;
    final source = _area.source;
    final ink = _tools.ink;
    // The colour being used may not be in the pattern yet.
    final inkNumber = ink == null ? 0 : palette.length + 1;
    final unchanged =
        source == null &&
        _tools.stroke.isEmpty &&
        _tools.shapeStroke.isEmpty &&
        _tools.partStroke.isEmpty;
    return DetailPainter(
      width: width,
      height: pattern.height,
      partStitches: unchanged
          ? pattern.partStitches
          : {
              for (final MapEntry(key: cell, value: quarters)
                  in pattern.partStitches.entries)
                if (!_tools.isDrawnOn(cell) &&
                    !(source != null &&
                        cell % width >= source.left &&
                        cell % width < source.right &&
                        cell ~/ width >= source.top &&
                        cell ~/ width < source.bottom))
                  cell: quarters,
              for (final MapEntry(key: cell, value: corners)
                  in _tools.partStroke.entries)
                cell: pattern.quartersOf(cell).painted(corners, inkNumber),
            },
      backstitches: pattern.backstitches,
      ornaments: pattern.ornaments,
      colorOf: (color) =>
          color > palette.length ? ink!.color : palette[color - 1].color,
      highlight: _tools.highlight,
    );
  }

  void _paintLines(
    Canvas canvas,
    Rect visible,
    double scale,
    DetailPainter details,
  ) {
    final source = _area.source;
    details.paintLines(
      canvas,
      visible,
      scale,
      except: {
        ..._tools.erasedLines,
        if (source != null)
          for (final line in _tools.pattern.backstitches.keys)
            if (isInside(line, source)) line,
      },
    );
    details.paintOrnaments(
      canvas,
      visible,
      scale,
      except: {
        ..._tools.erasedOrnaments,
        if (source != null)
          for (final place in _tools.pattern.ornaments.keys)
            if (isPointInside(place, source)) place,
      },
    );
    paintLooseLines(canvas, _area, scale);
    for (final place in _tools.ornamentStroke) {
      paintOrnament(
        canvas,
        offsetOf(place),
        _tools.kind.ornament!,
        _tools.color.color,
        scale,
      );
    }
    if (_tools.lineStroke.isEmpty) return;
    final path = Path();
    for (final StitchLine(:x1, :y1, :x2, :y2) in _tools.lineStroke) {
      path
        ..moveTo(x1.toDouble(), y1.toDouble())
        ..lineTo(x2.toDouble(), y2.toDouble());
    }
    paintLinePath(canvas, path, _tools.color.color, scale);
  }

  /// Dots in the squares without a stitch, to tell them from stitches in the
  /// colour of the fabric.
  void _paintBareFabric(Canvas canvas, Rect visible, double scale) {
    if (scale < 6) return;
    final StitchPattern(:width, :height, :cells, :partStitches) =
        _tools.pattern;
    final right = min(visible.right.ceil(), width);
    final bottom = min(visible.bottom.ceil(), height);
    canvas.drawPoints(
      PointMode.points,
      [
        for (var y = max(0, visible.top.floor()); y < bottom; y++)
          for (var x = max(0, visible.left.floor()); x < right; x++)
            if (cells[y * width + x] == 0 &&
                !partStitches.containsKey(y * width + x))
              Offset(x + 0.5, y + 0.5),
      ],
      Paint()
        ..color = _dotColor
        ..strokeWidth = 0.18,
    );
  }

  /// Shows on the fabric, also when it has faded.
  Color get _dotColor {
    final fabric = _tools.fabricColor;
    final looks = _tools.highlight?.fade(fabric) ?? fabric;
    return looks.intensity > 480
        ? const Color(0xffa0a0a0)
        : looks.intensity > 280
        ? const Color(0xff202020)
        : const Color(0xff808080);
  }

  Widget _controls(BuildContext context, {required bool wide}) => Padding(
    padding: const EdgeInsets.all(8),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        // The narrow button takes no extra line on a phone.
        if (wide || isLowScreen(context)) ...[
          _toolButtons(),
          _insertButton(labelled: true),
        ] else
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              Flexible(child: _toolButtons()),
              _insertButton(labelled: false),
            ],
          ),
        switch (_tools.tool) {
          EditTool.detail => _detailControls(),
          EditTool.select => _areaControls(wide: wide),
          _ => _colorControls(context, wide: wide),
        },
        // There is little room on a phone, and this is the first tool.
        if (!wide && _tools.tool == EditTool.move) _tidyButtons(),
        if (wide) ...[
          ZoomButtons(_position),
          if (_hasPhoto)
            IconButton(
              icon: Icon(_showPhoto ? Icons.photo : Icons.photo_outlined),
              tooltip: _showPhoto ? texts.hidePhoto : texts.showPhoto,
              onPressed: () => setState(() => _showPhoto = !_showPhoto),
            ),
        ],
        _hint(),
      ],
    ),
  );

  Widget _toolButtons() => SegmentedButton<EditTool>(
    showSelectedIcon: false,
    segments: [
      for (final (tool, icon) in const [
        (EditTool.move, Icons.pan_tool_outlined),
        (EditTool.select, Icons.highlight_alt),
        (EditTool.draw, Icons.edit_outlined),
        (EditTool.fill, Icons.format_color_fill),
        (EditTool.replace, Icons.find_replace),
        (EditTool.detail, Icons.auto_fix_high),
      ])
        // Detail comes from the photo.
        if (_hasPhoto || tool != EditTool.detail)
          ButtonSegment(
            value: tool,
            icon: Icon(icon, semanticLabel: tool.label),
            tooltip: tool.label,
          ),
    ],
    selected: {_tools.tool},
    onSelectionChanged: (selected) => _tools.tool = selected.single,
  );

  /// What the tool does, or what is under the mouse.
  Widget _hint() {
    // Then everything has faded, so say why.
    final isUnused = _tools.highlightsNothing;
    return SizedBox(
      width: 340,
      child: ListenableBuilder(
        listenable: Listenable.merge([_hovered, _tools.dragged]),
        builder: (context, _) {
          final hovered = _hovered.value;
          final size = _tools.shapeSize;
          final style = Theme.of(context).textTheme.bodySmall;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Always as high as two lines, or the pattern would change
              // its size with the text.
              ExcludeSemantics(child: Text('\n', style: style)),
              Text(
                size != null
                    ? _tools.shape == DrawShape.line
                          ? texts.stitchCount(max(size.x, size.y))
                          : texts.sizeInStitches('${size.x} × ${size.y}')
                    : hovered != null
                    ? describeColor(hovered)
                    : _area.piece != null
                    ? texts.placeHint
                    : isUnused
                    ? texts.highlightUnused
                    : _tools.hint,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: style,
              ),
            ],
          );
        },
      ),
    );
  }

  /// Work on the whole pattern.
  Widget _tidyButtons() => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      OutlinedButton(
        onPressed: _replaceRare,
        child: Text(texts.replaceRareMenu),
      ),
      OutlinedButton(
        onPressed: _removeConfetti,
        child: Text(texts.removeConfettiMenu),
      ),
    ],
  );

  Widget _colorControls(BuildContext context, {required bool wide}) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      if (_tools.tool == EditTool.draw) _kindButtons(wide: wide),
      if (_tools.tool == EditTool.draw) _shapeButton(),
      if (_tools.tool == EditTool.draw || _tools.tool == EditTool.fill)
        _mirrorButton(),
      // The same for every colour, or a long name would move the other
      // controls, and the pattern would change its size.
      SizedBox(
        width: 56 + MediaQuery.textScalerOf(context).scale(wide ? 164 : 80),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: ColorSwatchBox(_tools.color.color, size: 24),
          label: Text(
            describeColor(_tools.color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: _chooseColor,
        ),
      ),
      if (_tools.tool != EditTool.move)
        FilterChip(
          label: Text(texts.eraser),
          selected: _tools.erasing,
          onSelected: (value) => _tools.erasing = value,
        ),
      // A long name must not push the other controls onto another line.
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 24 + MediaQuery.textScalerOf(context).scale(120),
        ),
        child: IntrinsicWidth(
          child: DropdownButton<(ThreadBrand?, {bool mine})>(
            value: (_tools.restriction, mine: _tools.onlyMine),
            isExpanded: true,
            underline: const SizedBox(),
            items: [
              DropdownMenuItem(
                value: (null, mine: false),
                child: Text(texts.anyThread, overflow: TextOverflow.ellipsis),
              ),
              for (final brand in ThreadBrand.values)
                DropdownMenuItem(
                  value: (brand, mine: false),
                  child: Text(
                    texts.brandOnly(brand.label),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              for (final brand in ThreadBrand.values)
                if (_session.storage.myThreads.hasAny(brand))
                  DropdownMenuItem(
                    value: (brand, mine: true),
                    child: Text(
                      texts.myBrand(brand.label),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
            ],
            onChanged: (chosen) =>
                _tools.restrictTo(chosen!.$1, onlyMine: chosen.mine),
          ),
        ),
      ),
    ],
  );

  /// The kinds of stitch side by side, or in a menu where there is no room for
  /// buttons that are large enough for a finger.
  Widget _kindButtons({required bool wide}) {
    final width = 48.0 * StitchKind.values.length;
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < width
          ? _kindMenu()
          : ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: wide ? double.infinity : width,
              ),
              child: SegmentedButton<StitchKind>(
                showSelectedIcon: false,
                segments: [
                  for (final kind in StitchKind.values)
                    ButtonSegment(
                      value: kind,
                      icon: StitchKindIcon(kind),
                      tooltip: kind.label,
                    ),
                ],
                selected: {_tools.kind},
                onSelectionChanged: (selected) => _tools.kind = selected.single,
              ),
            ),
    );
  }

  Widget _kindMenu() => PopupMenuButton<StitchKind>(
    tooltip: texts.stitchNamed(_tools.kind.label),
    initialValue: _tools.kind,
    onSelected: (kind) => _tools.kind = kind,
    itemBuilder: (_) => [
      for (final kind in StitchKind.values)
        PopupMenuItem(
          value: kind,
          child: Row(
            spacing: 12,
            children: [
              ExcludeSemantics(child: StitchKindIcon(kind)),
              Flexible(child: Text(kind.label)),
            ],
          ),
        ),
    ],
    child: _menuButton(ExcludeSemantics(child: StitchKindIcon(_tools.kind))),
  );

  /// What opens a menu, with [icon] for what is chosen.
  static Widget _menuButton(Widget icon, [Color? color]) => SizedBox(
    height: 48,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 8),
        icon,
        Icon(Icons.arrow_drop_down, color: color),
      ],
    ),
  );

  static IconData _iconOf(DrawShape shape) => switch (shape) {
    DrawShape.free => Icons.gesture,
    DrawShape.line => Icons.horizontal_rule,
    DrawShape.rectangle => Icons.rectangle_outlined,
    DrawShape.filledRectangle => Icons.rectangle,
    DrawShape.oval => Icons.circle_outlined,
    DrawShape.filledOval => Icons.circle,
  };

  /// A menu, because six more buttons don't fit on a phone. Shapes consist of
  /// full stitches. For others the button stays, but greyed out, because the
  /// pattern would change its size if it went.
  Widget _shapeButton() {
    final enabled = _tools.kind == StitchKind.full;
    final color = enabled ? null : Theme.of(context).disabledColor;
    return PopupMenuButton<DrawShape>(
      enabled: enabled,
      tooltip: texts.shapeNamed(_tools.shape.label),
      initialValue: _tools.shape,
      onSelected: (shape) => _tools.shape = shape,
      itemBuilder: (_) => [
        for (final shape in DrawShape.values)
          PopupMenuItem(
            value: shape,
            child: Row(
              spacing: 12,
              children: [
                Icon(_iconOf(shape)),
                Flexible(child: Text(shape.label)),
              ],
            ),
          ),
      ],
      child: _menuButton(Icon(_iconOf(_tools.shape), color: color), color),
    );
  }

  static Widget _mirrorIcon(Mirroring mirroring, [Color? color]) =>
      switch (mirroring) {
        Mirroring.none => Icon(Icons.block, color: color),
        Mirroring.sides => Icon(Icons.flip, color: color),
        Mirroring.topAndBottom => RotatedBox(
          quarterTurns: 1,
          child: Icon(Icons.flip, color: color),
        ),
        Mirroring.both => Icon(Icons.border_inner, color: color),
      };

  /// Whether to draw on both sides of a middle, and where that is.
  Widget _mirrorButton() {
    final mirroring = _tools.mirroring;
    final isOn = mirroring != Mirroring.none;
    final scheme = Theme.of(context).colorScheme;
    PopupMenuItem<VoidCallback> item(
      Widget icon,
      String label,
      VoidCallback action, {
      bool? selected,
      bool enabled = true,
    }) => PopupMenuItem(
      value: action,
      enabled: enabled,
      child: Semantics(
        selected: selected,
        child: Row(
          spacing: 12,
          children: [
            icon,
            Expanded(child: Text(label)),
            if (selected ?? false) const Icon(Icons.check),
          ],
        ),
      ),
    );
    return PopupMenuButton<VoidCallback>(
      tooltip: texts.symmetryNamed(mirroring.label),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        for (final way in Mirroring.values)
          item(
            _mirrorIcon(way),
            way.label,
            () => _tools.mirroring = way,
            selected: way == mirroring,
          ),
        const PopupMenuDivider(),
        item(
          const Icon(Icons.open_with),
          texts.moveMiddle,
          _tools.placeMiddle,
          enabled: isOn,
        ),
        item(
          const Icon(Icons.center_focus_strong),
          texts.resetMiddle,
          _tools.resetMiddle,
          enabled: isOn && _tools.isMiddleMoved,
        ),
      ],
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isOn ? scheme.secondaryContainer : null,
          borderRadius: BorderRadius.circular(24),
        ),
        child: isOn
            ? _menuButton(
                _mirrorIcon(mirroring, scheme.onSecondaryContainer),
                scheme.onSecondaryContainer,
              )
            : _menuButton(_mirrorIcon(Mirroring.sides)),
      ),
    );
  }

  Widget _areaControls({required bool wide}) {
    final hasPiece = _area.piece != null;
    final hasArea = hasPiece || _area.area != null;
    IconButton button(IconData icon, String label, VoidCallback? action) =>
        IconButton(icon: Icon(icon), tooltip: label, onPressed: action);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        button(Icons.copy, texts.copy, hasArea ? _area.copy : null),
        button(
          Icons.paste,
          texts.paste,
          copiedPiece == null || hasPiece ? null : _paste,
        ),
        button(
          Icons.flip,
          texts.mirror,
          hasArea ? () => _area.change((piece) => piece.mirrored()) : null,
        ),
        RotatedBox(
          quarterTurns: 1,
          child: button(
            Icons.flip,
            texts.flipOver,
            hasArea ? () => _area.change((piece) => piece.flipped()) : null,
          ),
        ),
        button(
          Icons.rotate_right,
          texts.turnRight,
          hasArea ? () => _area.change((piece) => piece.turned()) : null,
        ),
        button(
          Icons.delete_outline,
          texts.clearArea,
          hasArea ? _area.erase : null,
        ),
        if (hasPiece) ...[
          TextButton(onPressed: _area.cancel, child: Text(texts.cancel)),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(texts.place),
            onPressed: _area.place,
          ),
        ] else if (!wide)
          // Beside the pattern when there is room. It is always here, or the
          // pattern would change its size as soon as something is selected.
          OutlinedButton(
            onPressed: _removeConfetti,
            child: Text(texts.removeConfettiMenu),
          ),
      ],
    );
  }

  /// What can be put in the pattern, whatever the tool is. What was inserted
  /// before has to be placed first.
  Widget _insertButton({required bool labelled}) => MenuAnchor(
    menuChildren: [
      MenuItemButton(
        leadingIcon: const Icon(Icons.text_fields),
        onPressed: _addText,
        child: Text(texts.textMenu),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.filter_vintage_outlined),
        onPressed: _addMotif,
        child: Text(texts.motifsMenu),
      ),
    ],
    builder: (_, menu, _) {
      const icon = Icon(Icons.add);
      final onPressed = _area.piece != null
          ? null
          : menu.isOpen
          ? menu.close
          : menu.open;
      return labelled
          ? OutlinedButton.icon(
              icon: icon,
              label: Text(texts.insert),
              onPressed: onPressed,
            )
          : IconButton.outlined(
              icon: icon,
              tooltip: texts.insert,
              onPressed: onPressed,
            );
    },
  );

  Widget _detailControls() {
    final count = _tools.detailColors;
    final hasMarks = _tools.marked.isNotEmpty;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        IconButton(
          icon: const Icon(Icons.remove),
          tooltip: texts.fewerColors,
          onPressed: count > 1 ? () => _tools.setDetail(count - 1) : null,
        ),
        Text(texts.colorCount(count)),
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: texts.moreColors,
          onPressed: count < 99 ? () => _tools.setDetail(count + 1) : null,
        ),
        FilterChip(
          label: Text(texts.eraseMarks),
          selected: _tools.erasing,
          onSelected: (value) => _tools.erasing = value,
        ),
        TextButton(
          onPressed: hasMarks ? _tools.clearMarks : null,
          child: Text(texts.clear),
        ),
        FilledButton(
          onPressed: hasMarks ? _addDetail : null,
          child: Text(texts.addDetail),
        ),
      ],
    );
  }

  /// The pattern's colours, the most used first.
  Widget _colorList() {
    final uses = _tools.pattern.uses();
    final colors = uses.keys.toList()
      ..sort((a, b) => uses[b]!.stitches - uses[a]!.stitches);
    final top = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(texts.colorCount(colors.length)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: _tidyButtons(),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Leaves room for the colours in a small window or with large text.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: SingleChildScrollView(child: top),
          ),
          Expanded(
            child: Material(
              type: MaterialType.transparency,
              child: ListView.builder(
                itemExtent: 60,
                itemCount: colors.length,
                itemBuilder: (_, i) {
                  final color = colors[i];
                  return ListTile(
                    dense: true,
                    selected: color == _tools.color,
                    leading: ColorSwatchBox(color.color),
                    title: Text(
                      describeColor(color),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      describeUse(uses[color]!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _tools.color = color,
                    trailing: IconButton(
                      icon: const Icon(Icons.swap_horiz),
                      tooltip: texts.replaceThisColor,
                      onPressed: () => _changeColor(color),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
