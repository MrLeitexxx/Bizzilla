import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../export/threads_in_use.dart';
import '../project/exports.dart';
import '../project/pattern_tools.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/color_names.dart';
import '../widgets/dialogs.dart';
import '../widgets/fabric_picker.dart';
import '../widgets/grid.dart';
import '../widgets/mini_map.dart';
import '../widgets/pattern_painter.dart';
import '../widgets/photo_view.dart';
import '../widgets/picture_loader.dart';
import '../widgets/symbols.dart';
import 'pdf_dialog.dart';
import 'rare_colors_dialog.dart' show stitchCount;
import 'symbol_chooser.dart';

/// Keys for the pattern screen.
Map<ShortcutActivator, VoidCallback> patternShortcuts(ProjectSession session) {
  final tools = session.patternTools;
  return {
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true): tools.undo,
    const SingleActivator(LogicalKeyboardKey.keyY, control: true): tools.redo,
    const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true):
        tools.redo,
    const SingleActivator(LogicalKeyboardKey.keyG): () =>
        session.tools.showGrid = !session.tools.showGrid,
    const SingleActivator(LogicalKeyboardKey.escape): () => tools.select(null),
  };
}

enum _Export { pdf, oxs, picture }

/// Stage 4: symbols, and files to stitch from.
class PatternScreen extends StatefulWidget {
  const PatternScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<PatternScreen> createState() => _PatternScreenState();
}

class _PatternScreenState extends State<PatternScreen> {
  final _position = ViewPosition();
  final _painter = PatternPainter();
  final _list = ScrollController();

  ProjectSession get _session => widget.session;
  PatternTools get _tools => _session.patternTools;

  static const _rowHeight = 60.0;

  @override
  void initState() {
    super.initState();
    _tools.start();
  }

  @override
  void dispose() {
    _position.dispose();
    _painter.dispose();
    _list.dispose();
    super.dispose();
  }

  void _finish({bool replace = false}) {
    if (_tools.canFinish) return _tools.finish(replace: replace);
    unawaited(
      showMessage(
        context,
        'Too many colours',
        'There are ${StitchSymbol.all.length} symbols, and this pattern has '
            'more colours than that. Use “Replace rare colours” under Edit '
            'first.',
      ),
    );
  }

  Future<void> _changeSymbol(ChartThreadInUse thread) async {
    _tools.select(thread.cell);
    final symbol = await chooseSymbol(context, _tools, thread);
    if (symbol != null) _tools.useSymbol(thread.cell, symbol);
  }

  Future<void> _chooseFabric() async {
    final fabric = await chooseFabric(context, Fabric.load(_session.storage));
    if (fabric != null) _tools.setFabric(fabric);
  }

  Future<void> _remove() async {
    final sure = await confirm(
      context,
      title: 'Delete this pattern?',
      message:
          'This removes its symbols. The stitches stay under Edit, so you can '
          'make a pattern from them again.',
      action: 'Delete',
    );
    if (sure) _tools.remove();
  }

  /// The size when finished. Follows the pattern's fabric, in the unit that
  /// the user chose.
  String _finishedSize() {
    final chart = _tools.chart!;
    final unit = Fabric.load(_session.storage).unit;
    final perInch = chart.fabric.countPerInch.toDouble();
    final fabric = Fabric(
      unit,
      unit == LengthUnit.cm ? perInch / 2.54 : perInch,
    );
    return '${fabric.describe(StitchedSize(chart.width, chart.height))} on '
        'fabric with ${formatNumber(fabric.count)} stitches per ${unit.name}';
  }

  Future<void> _export() async {
    final chosen = await showDialog<_Export>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Export the pattern'),
        children: [
          for (final (value, icon, title, details) in const [
            (
              _Export.pdf,
              Icons.picture_as_pdf_outlined,
              'PDF',
              'To print, or to use in apps such as Pattern Keeper',
            ),
            (
              _Export.oxs,
              Icons.grid_on,
              'OXS',
              'For other cross stitch programs and apps',
            ),
            (
              _Export.picture,
              Icons.image_outlined,
              'PNG picture',
              'One pixel for each stitch',
            ),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(details),
              onTap: () => Navigator.pop(context, value),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              'These files hold only the finished pattern. Your project keeps '
              'the photo, all versions and the undo steps.',
            ),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    final chart = _tools.chart!;
    switch (chosen) {
      case _Export.pdf:
        final options = await choosePdfOptions(
          context,
          _session,
          chart,
          _tools.threads.length,
        );
        if (options == null || !mounted) return;
        await savePdf(context, _session, chart, options, _finishedSize());
      case _Export.oxs:
        await saveOxs(context, _session, chart);
      case _Export.picture:
        await savePicture(context, _session, _tools.image!);
    }
  }

  void _showThreads() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: ListenableBuilder(
          listenable: _tools,
          builder: (_, _) => _threadList(),
        ),
      ),
    );
  }

  void _tap(Offset point) {
    final chart = _tools.chart!;
    final cell = chart.cells[point.dy.floor() * chart.width + point.dx.floor()];
    _tools.select(cell);
    final row = _tools.threads.indexWhere((thread) => thread.cell == cell);
    if (row < 0 || !_list.hasClients) return;
    unawaited(
      _list.animateTo(
        ((row - 2) * _rowHeight).clamp(0, _list.position.maxScrollExtent),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_tools, _session.tools]),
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
      final isFinished = image.finished != null;
      return LayoutBuilder(
        builder: (context, constraints) {
          final low = isLowScreen(context);
          final wide = constraints.maxWidth >= 900 && !low;
          final view = _patternView(image, wide: wide, small: !wide);
          if (low) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: view),
                const VerticalDivider(width: 1),
                SizedBox(
                  width: 280,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _header(image),
                        if (_tools.isOutdated) _outdated(),
                        if (isFinished) _controls(wide: false),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              _header(image),
              if (_tools.isOutdated) _outdated(),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: view),
                    if (wide && isFinished) ...[
                      const VerticalDivider(width: 1),
                      SizedBox(width: 300, child: _threadList(_list)),
                    ],
                  ],
                ),
              ),
              if (isFinished) ...[
                const Divider(height: 1),
                _controls(wide: wide),
              ],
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
              for (final other in _tools.images)
                DropdownMenuItem(
                  value: other,
                  child: Text(other.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (other) => _tools.open(other!),
          ),
        ),
        if (image.finished != null) ...[
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Undo',
            onPressed: _tools.canUndo ? _tools.undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            tooltip: 'Redo',
            onPressed: _tools.canRedo ? _tools.redo : null,
          ),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Icons.tune),
            tooltip: 'Pattern options',
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              CheckedPopupMenuItem(
                value: () => _session.tools.showGrid = !_session.tools.showGrid,
                checked: _session.tools.showGrid,
                child: const Text('Show the grid'),
              ),
              CheckedPopupMenuItem(
                value: () => _tools.showMap = !_tools.showMap,
                checked: _tools.showMap,
                child: const Text('Show the overview'),
              ),
              PopupMenuItem(value: _chooseFabric, child: const Text('Fabric…')),
              PopupMenuItem(value: _remove, child: const Text('Delete…')),
            ],
          ),
        ],
      ],
    ),
  );

  Widget _outdated() => ColoredBox(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          const Text('The stitches have changed since you made this pattern.'),
          TextButton(onPressed: _finish, child: const Text('Keep both')),
          FilledButton(
            onPressed: () => _finish(replace: true),
            child: const Text('Update'),
          ),
        ],
      ),
    ),
  );

  Widget _patternView(
    ProjectImage image, {
    required bool wide,
    required bool small,
  }) => PictureLoader(
    session: _session,
    image: image,
    builder: (shown, picture) {
      final size = Size(picture.width.toDouble(), picture.height.toDouble());
      // While another loads, this is still the old one.
      final chart = shown.finished?.chart;
      return Stack(
        children: [
          Positioned.fill(
            child: PhotoView(
              picture: picture,
              photoSize: size,
              position: _position,
              label: shown.label,
              paintOver: (canvas, visible, scale) =>
                  _paintOver(canvas, visible, scale, shown),
              actions: PhotoActions(
                onTap: chart == null || shown != _tools.image ? null : _tap,
              ),
            ),
          ),
          if (chart != null && _tools.showMap)
            Positioned(
              right: 8,
              top: 8,
              child: MiniMap(
                picture: picture,
                photoSize: size,
                position: _position,
                largest: small ? 110 : 160,
              ),
            ),
          if (chart != null && _tools.view != PatternView.colors)
            Positioned(bottom: 8, left: 8, child: _zoomHint(size)),
          if (small)
            Positioned(
              right: 8,
              bottom: 8,
              child: ZoomButtons(_position, onlyFit: true),
            ),
          if (image.finished == null)
            Positioned(
              left: 16,
              right: 16,
              bottom: small ? 72 : 24,
              child: Center(
                child: FilledButton.icon(
                  icon: const Icon(Icons.grid_on),
                  label: const Text('Make the pattern'),
                  onPressed: _finish,
                ),
              ),
            ),
        ],
      );
    },
  );

  /// Says why there are no symbols when the squares are too small for them.
  Widget _zoomHint(Size size) => ListenableBuilder(
    listenable: _position,
    builder: (_, _) => LayoutBuilder(
      builder: (_, _) => _position.scale >= PatternPainter.smallestScale
          ? const SizedBox()
          : ActionChip(
              avatar: const Icon(Icons.zoom_in),
              label: const Text('Zoom in to the symbols'),
              onPressed: () => _position.zoomTo(20),
            ),
    ),
  );

  void _paintOver(
    Canvas canvas,
    Rect visible,
    double scale,
    ProjectImage shown,
  ) {
    final chart = shown.finished?.chart;
    if (chart != null &&
        _tools.view != PatternView.colors &&
        scale >= PatternPainter.smallestScale) {
      _painter.paint(
        canvas,
        visible,
        chart,
        onColors: _tools.view == PatternView.both,
        selected: shown == _tools.image ? _tools.selected?.cell : null,
        highlight: const Color(0xffffe082),
      );
    }
    if (_session.tools.showGrid) {
      paintGrid(
        canvas,
        visible,
        scale,
        colorOnScreen(_session.tools.gridColor),
      );
    }
  }

  Widget _controls({required bool wide}) {
    final selected = _tools.selected;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          SegmentedButton<PatternView>(
            showSelectedIcon: false,
            segments: [
              for (final view in PatternView.values)
                ButtonSegment(value: view, label: Text(view.label)),
            ],
            selected: {_tools.view},
            onSelectionChanged: (views) => _tools.view = views.single,
          ),
          if (wide) ZoomButtons(_position),
          if (!wide)
            OutlinedButton.icon(
              icon: const Icon(Icons.list),
              label: const Text('Threads'),
              onPressed: _showThreads,
            ),
          if (selected != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: OutlinedButton.icon(
                icon: SymbolBox(_tools.symbolOf(selected.cell), size: 24),
                label: Text(
                  '$selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: () => _changeSymbol(selected),
              ),
            ),
          FilledButton.icon(
            icon: const Icon(Icons.ios_share),
            label: const Text('Export…'),
            onPressed: _export,
          ),
        ],
      ),
    );
  }

  Widget _threadList([ScrollController? controller]) {
    final threads = _tools.threads;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text('${threads.length} colours\n${_finishedSize()}'),
        ),
        Expanded(
          child: Material(
            type: MaterialType.transparency,
            child: ListView.builder(
              controller: controller,
              itemExtent: _rowHeight,
              itemCount: threads.length,
              itemBuilder: (_, i) {
                final thread = threads[i];
                return ListTile(
                  dense: true,
                  selected: thread == _tools.selected,
                  leading: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      SymbolBox(_tools.symbolOf(thread.cell)),
                      ColorSwatchBox(Rgb.fromValue(thread.color)),
                    ],
                  ),
                  title: Text(
                    '$thread',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(stitchCount(thread.count)),
                  onTap: () => _changeSymbol(thread),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
