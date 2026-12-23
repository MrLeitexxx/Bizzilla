import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../project/edit_tools.dart';
import '../project/session.dart';
import '../widgets/color_names.dart';
import '../widgets/photo_view.dart';
import '../widgets/picture_loader.dart';
import 'color_chooser.dart';
import 'rare_colors_dialog.dart';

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
    const SingleActivator(LogicalKeyboardKey.escape): tools.clearMarks,
    for (final (key, tool) in const [
      (LogicalKeyboardKey.digit1, EditTool.move),
      (LogicalKeyboardKey.digit2, EditTool.draw),
      (LogicalKeyboardKey.digit3, EditTool.fill),
      (LogicalKeyboardKey.digit4, EditTool.replace),
      (LogicalKeyboardKey.digit5, EditTool.detail),
    ])
      SingleActivator(key): () => tools.tool = tool,
  };
}

/// Stage 3: change the stitches of a pattern.
class EditScreen extends StatefulWidget {
  const EditScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _position = ViewPosition();
  bool _showPhoto = false;
  bool _holding = false;

  /// The colour under the mouse.
  final _hovered = ValueNotifier<StitchColor?>(null);

  ProjectSession get _session => widget.session;
  EditTools get _tools => _session.tools;

  @override
  void initState() {
    super.initState();
    _tools.start();
  }

  @override
  void dispose() {
    _position.dispose();
    _hovered.dispose();
    super.dispose();
  }

  Future<void> _chooseColor([Offset? point]) async {
    final cell = point == null ? _tools.pickedCell : _tools.cellAt(point);
    final color = await chooseColor(
      context,
      _session,
      title: 'Colour to use',
      current:
          (cell == null ? null : _tools.pattern.colorOf(cell)) ?? _tools.color,
      cell: cell,
    );
    if (color != null) _tools.color = color;
  }

  Future<void> _changeColor(StitchColor old) async {
    final color = await chooseColor(
      context,
      _session,
      title: 'Replace ${describeColor(old)}',
      current: old,
    );
    if (color != null) _tools.replaceColor(old, color);
  }

  Future<void> _replaceRare() async {
    final chosen = await showRareColors(context, _tools.pattern);
    if (chosen != null) _tools.replaceColors(chosen);
  }

  Future<void> _chooseGridColor() async {
    const colors = [
      0x000000, 0x808080, 0xffffff, 0xd32f2f, //
      0xffc107, 0x388e3c, 0x1976d2, 0xc2185b,
    ];
    final color = await showDialog<Rgb>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Grid colour'),
        contentPadding: const EdgeInsets.all(24),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final value in colors)
                InkWell(
                  onTap: () => Navigator.pop(context, Rgb.fromValue(value)),
                  child: ColorSwatchBox(Rgb.fromValue(value), size: 48),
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('These squares already fit the photo best')),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tools,
    builder: (context, _) {
      final image = _tools.image;
      if (image == null) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Make a pattern under Compare first.'),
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
              controls,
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
              for (final other in _session.images)
                if (other.pattern != null)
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
          tooltip: 'Undo',
          onPressed: _tools.editor.canUndo ? _tools.undo : null,
        ),
        IconButton(
          icon: const Icon(Icons.redo),
          tooltip: 'Redo',
          onPressed: _tools.editor.canRedo ? _tools.redo : null,
        ),
        PopupMenuButton<VoidCallback>(
          icon: const Icon(Icons.tune),
          tooltip: 'Pattern options',
          onSelected: (action) => action(),
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
              value: () => _tools.showGrid = !_tools.showGrid,
              checked: _tools.showGrid,
              child: const Text('Show the grid'),
            ),
            PopupMenuItem(
              value: _chooseGridColor,
              child: const Text('Grid colour…'),
            ),
            PopupMenuItem(
              value: _replaceRare,
              child: const Text('Replace rare colours…'),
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
    final squareSize = image.pattern!.squareSize;
    return PhotoView(
      picture: _session.photoPicture,
      photoSize: _size,
      coveredSize:
          Size(
            _session.photo.width.toDouble(),
            _session.photo.height.toDouble(),
          ) /
          squareSize.toDouble(),
      position: _position,
      label: 'Your photo',
      actions: PhotoActions(
        onPick: (point) => _tools.color = StitchColor(
          _session.photoColorAt(point * squareSize.toDouble()),
        ),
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
          builder: (_, picture) => PhotoView(
            picture: picture,
            photoSize: _size,
            position: _position,
            label: image.label,
            paintOver: _paintOver,
            repaint: Listenable.merge([_tools, _tools.dragged]),
            actions: PhotoActions(
              onTap: _tools.tap,
              onDrag: _tools.drags ? _tools.drag : null,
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
                final cell = point == null ? null : _tools.cellAt(point);
                _hovered.value = cell == null
                    ? null
                    : _tools.pattern.colorOf(cell);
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
        Positioned(
          left: 8,
          bottom: 8,
          child: Listener(
            onPointerDown: (_) => setState(() => _holding = true),
            onPointerUp: (_) => setState(() => _holding = false),
            onPointerCancel: (_) => setState(() => _holding = false),
            child: const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('Hold to see the photo'),
              ),
            ),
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
    final paint = Paint()..isAntiAlias = false;
    for (final MapEntry(key: cell, value: color) in _tools.settling.entries) {
      canvas.drawRect(
        squareOf(cell),
        paint..color = colorOnScreen(color.color),
      );
    }
    paint.color = colorOnScreen(_tools.color.color);
    for (final cell in _tools.stroke) {
      canvas.drawRect(squareOf(cell), paint);
    }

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

    // Lines that are closer together would hide the pattern.
    if (!_tools.showGrid || visible.isEmpty) return;
    final grid = Paint()
      ..color = colorOnScreen(_tools.gridColor)
      ..isAntiAlias = false;
    for (final (step, thickness) in [
      if (scale >= 8) (1, 1.0),
      if (scale >= 1.5) (10, 2.0),
    ]) {
      grid.strokeWidth = thickness / scale;
      final left = (visible.left / step).ceil() * step;
      for (var x = left; x <= visible.right; x += step) {
        canvas.drawLine(
          Offset(x.toDouble(), visible.top),
          Offset(x.toDouble(), visible.bottom),
          grid,
        );
      }
      final top = (visible.top / step).ceil() * step;
      for (var y = top; y <= visible.bottom; y += step) {
        canvas.drawLine(
          Offset(visible.left, y.toDouble()),
          Offset(visible.right, y.toDouble()),
          grid,
        );
      }
    }
  }

  Widget _controls(BuildContext context, {required bool wide}) => Padding(
    padding: const EdgeInsets.all(8),
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        SegmentedButton<EditTool>(
          showSelectedIcon: false,
          segments: [
            for (final (tool, icon) in const [
              (EditTool.move, Icons.pan_tool_outlined),
              (EditTool.draw, Icons.edit_outlined),
              (EditTool.fill, Icons.format_color_fill),
              (EditTool.replace, Icons.find_replace),
              (EditTool.detail, Icons.auto_fix_high),
            ])
              ButtonSegment(
                value: tool,
                icon: Icon(icon, semanticLabel: tool.label),
                tooltip: tool.label,
              ),
          ],
          selected: {_tools.tool},
          onSelectionChanged: (selected) => _tools.tool = selected.single,
        ),
        if (_tools.tool == EditTool.detail)
          _detailControls()
        else
          _colorControls(),
        if (wide) ...[
          ZoomButtons(_position),
          IconButton(
            icon: Icon(_showPhoto ? Icons.photo : Icons.photo_outlined),
            tooltip: _showPhoto ? 'Hide the photo' : 'Show the photo',
            onPressed: () => setState(() => _showPhoto = !_showPhoto),
          ),
        ],
        SizedBox(
          width: 340,
          child: ValueListenableBuilder(
            valueListenable: _hovered,
            builder: (context, hovered, _) => Text(
              hovered == null ? _tools.tool.hint : describeColor(hovered),
              textAlign: TextAlign.center,
              maxLines: 2,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _colorControls() => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    children: [
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: OutlinedButton.icon(
          icon: ColorSwatchBox(_tools.color.color, size: 24),
          label: Text(
            describeColor(_tools.color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onPressed: _chooseColor,
        ),
      ),
      DropdownButton<ThreadBrand?>(
        value: _tools.restriction,
        underline: const SizedBox(),
        items: [
          const DropdownMenuItem(child: Text('Any thread')),
          for (final brand in ThreadBrand.values)
            DropdownMenuItem(value: brand, child: Text('${brand.label} only')),
        ],
        onChanged: (brand) => _tools.restriction = brand,
      ),
    ],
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
          tooltip: 'Fewer colours',
          onPressed: count > 1
              ? () => _tools.setDetail(colors: count - 1)
              : null,
        ),
        Text(count == 1 ? '1 colour' : '$count colours'),
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: 'More colours',
          onPressed: count < 99
              ? () => _tools.setDetail(colors: count + 1)
              : null,
        ),
        FilterChip(
          label: const Text('Erase marks'),
          selected: _tools.erasing,
          onSelected: (value) => _tools.setDetail(erasing: value),
        ),
        TextButton(
          onPressed: hasMarks ? _tools.clearMarks : null,
          child: const Text('Clear'),
        ),
        FilledButton(
          onPressed: hasMarks ? _addDetail : null,
          child: const Text('Add detail'),
        ),
      ],
    );
  }

  /// The pattern's colours, the most used first.
  Widget _colorList() {
    final counts = _tools.pattern.stitchCounts();
    final colors = counts.keys.toList()
      ..sort((a, b) => counts[b]! - counts[a]!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text('${colors.length} colours'),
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
                  subtitle: Text(stitchCount(counts[color]!)),
                  onTap: () => _tools.color = color,
                  trailing: IconButton(
                    icon: const Icon(Icons.swap_horiz),
                    tooltip: 'Replace this colour',
                    onPressed: () => _changeColor(color),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
