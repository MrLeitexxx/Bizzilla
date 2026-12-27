import 'dart:async';
import 'dart:math';

import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../export/threads_in_use.dart';
import '../project/exports.dart';
import '../project/highlight.dart';
import '../project/pattern_tools.dart';
import '../project/session.dart';
import '../project/stitch_kind.dart';
import '../project/stitched_size.dart';
import '../widgets/color_names.dart';
import '../widgets/detail_painter.dart';
import '../widgets/dialogs.dart';
import '../widgets/fabric_color.dart';
import '../widgets/fabric_picker.dart';
import '../widgets/grid.dart';
import '../widgets/highlight_button.dart';
import '../widgets/mini_map.dart';
import '../widgets/pattern_painter.dart';
import '../widgets/photo_view.dart';
import '../widgets/picture_loader.dart';
import '../widgets/stage.dart';
import '../widgets/symbols.dart';
import 'pdf_dialog.dart';
import 'shopping_screen.dart';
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
    const SingleActivator(LogicalKeyboardKey.keyH): () =>
        session.tools.highlighting = !session.tools.highlighting,
    const SingleActivator(LogicalKeyboardKey.escape): () => tools.select(null),
  };
}

enum _Export { pdf, oxs, picture, smallPicture }

/// Stage 4: symbols, and files to stitch from.
class PatternScreen extends StatefulWidget {
  const PatternScreen(this.session, this.stage, {super.key});

  final ProjectSession session;
  final Stage stage;

  @override
  State<PatternScreen> createState() => _PatternScreenState();
}

class _PatternScreenState extends State<PatternScreen> {
  final _painter = PatternPainter();
  final _list = ScrollController();

  ProjectSession get _session => widget.session;
  ViewPosition get _position => widget.stage.position;
  PatternTools get _tools => _session.patternTools;

  /// How many lines of text the thread list needs: more if there are
  /// backstitches, and French knots or beads.
  int get _rowLines =>
      (_textScale > 1.3 ? 2 : 1) +
      (_tools.chart!.backstitches.isEmpty ? 0 : 1) +
      (_tools.chart!.ornaments.isEmpty ? 0 : 1);
  double get _rowHeight => 24 + _textScale * (20 + 16 * _rowLines);
  double get _textScale => MediaQuery.textScalerOf(context).scale(1);

  @override
  void initState() {
    super.initState();
    _tools.start();
  }

  @override
  void dispose() {
    _painter.dispose();
    _list.dispose();
    super.dispose();
  }

  void _finish({bool replace = false}) {
    if (_tools.canFinish) return _tools.finish(replace: replace);
    unawaited(
      showMessage(
        context,
        texts.tooManyColors,
        texts.tooManyColorsMessage(StitchSymbol.all.length),
      ),
    );
  }

  Future<void> _changeSymbol(ChartThreadInUse thread) async {
    _tools.select(thread.cell);
    final symbol = await chooseSymbol(context, _tools, thread);
    if (symbol != null) _tools.useSymbol(thread.cell, symbol);
  }

  Future<void> _chooseFabric() async {
    final chosen = await chooseFabric(
      context,
      Fabric.load(_session.storage),
      Rgb.fromValue(_tools.chart!.fabric.color),
    );
    if (chosen case (final fabric, final color)) {
      _tools.setFabric(fabric, color);
    }
  }

  Future<void> _remove() async {
    final sure = await confirm(
      context,
      title: texts.deleteFinishedQuestion,
      message: texts.deleteFinishedMessage,
      action: texts.delete,
    );
    if (sure) _tools.remove();
  }

  /// The size when finished, on the pattern's own fabric.
  String _finishedSize() {
    final chart = _tools.chart!;
    final size = describeOnFabric(
      _session.storage,
      StitchedSize(chart.width, chart.height),
      chart.fabric.countPerInch.toDouble(),
    );
    final color = Rgb.fromValue(chart.fabric.color);
    return color == const Rgb(255, 255, 255)
        ? size
        : '$size. ${texts.fabricColor}: ${describeFabricColor(color)}';
  }

  Future<void> _export() async {
    final chosen = await showDialog<_Export>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(texts.exportPattern),
        children: [
          for (final (value, icon, title, details) in [
            (
              _Export.pdf,
              Icons.picture_as_pdf_outlined,
              'PDF',
              texts.pdfDetails,
            ),
            (_Export.oxs, Icons.grid_on, 'OXS', texts.oxsDetails),
            (
              _Export.picture,
              Icons.image_outlined,
              texts.sharePicture,
              texts.sharePictureDetails,
            ),
            (
              _Export.smallPicture,
              Icons.photo_size_select_small,
              texts.smallPicture,
              texts.onePixel,
            ),
          ])
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(icon),
              title: Text(title),
              subtitle: Text(details),
              onTap: () => Navigator.pop(context, value),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(texts.exportNote),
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
          _tools.threads.where((thread) => thread.count > 0).length,
        );
        if (options == null || !mounted) return;
        await savePdf(context, _session, chart, options, _finishedSize());
      case _Export.oxs:
        await saveOxs(context, _session, chart);
      case _Export.picture:
        await savePicture(context, _session, _tools.image!);
      case _Export.smallPicture:
        await savePicture(context, _session, _tools.image!, enlarge: false);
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
    final at = point.dy.floor() * chart.width + point.dx.floor();
    final Chart(:backstitches, :ornaments) = chart;
    final cell =
        ornaments[ornamentAt(ornaments.keys, point, ornamentSymbolRadius)]
            ?.color ??
        backstitches[lineAt(backstitches.keys, point, 0.1)] ??
        chart.partStitches[at]?[cornerAt(point)] ??
        chart.cells[at];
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
      widget.stage
        ..image = image
        ..images = _tools.images
        ..onImage = _tools.open
        ..next = image == null
            ? null
            : image.finished == null
            ? _finish
            : _tools.isOutdated
            ? () => _finish(replace: true)
            : _export;
      if (image == null) {
        return Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(texts.patternFirst),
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
                ControlsBelow(
                  available: constraints.maxHeight,
                  child: _controls(wide: wide),
                ),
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
            tooltip: texts.undo,
            onPressed: _tools.canUndo ? _tools.undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.redo),
            tooltip: texts.redo,
            onPressed: _tools.canRedo ? _tools.redo : null,
          ),
          if (!isLowScreen(context)) HighlightButton(_session.tools),
          PopupMenuButton<VoidCallback>(
            icon: const Icon(Icons.tune),
            tooltip: texts.patternOptions,
            onSelected: (action) => action(),
            itemBuilder: (context) => [
              if (isLowScreen(context)) highlightMenuItem(_session.tools),
              CheckedPopupMenuItem(
                value: () => _session.tools.showGrid = !_session.tools.showGrid,
                checked: _session.tools.showGrid,
                child: Text(texts.showGrid),
              ),
              CheckedPopupMenuItem(
                value: () => _tools.showMap = !_tools.showMap,
                checked: _tools.showMap,
                child: Text(texts.showOverview),
              ),
              PopupMenuItem(
                value: _chooseFabric,
                child: Text(texts.fabricMenu),
              ),
              PopupMenuItem(value: _remove, child: Text(texts.deleteMenu)),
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
          Text(texts.outdated),
          TextButton(onPressed: _finish, child: Text(texts.keepBoth)),
          FilledButton(
            onPressed: () => _finish(replace: true),
            child: Text(texts.update),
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
    highlight: _tools.highlight,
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
          if (chart != null &&
              _session.tools.highlighting &&
              _tools.selected == null)
            Positioned(
              left: 8,
              top: 8,
              // Beside the overview.
              right: (small ? 110 : 160) + 16,
              child: Align(
                alignment: Alignment.topLeft,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(texts.highlightHint),
                  ),
                ),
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
                  label: Text(texts.makeThePattern),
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
              label: Text(texts.zoomToSymbols),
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
    var highlight = shown == _tools.image ? _tools.highlight : null;
    final showsSymbols =
        chart != null &&
        _tools.view != PatternView.colors &&
        scale >= PatternPainter.smallestScale;
    // The symbols are on white, whatever the colour.
    if (showsSymbols && highlight != null && _tools.view != PatternView.both) {
      highlight = Highlight(highlight.color);
    }
    final details = DetailPainter.ofImage(shown, highlight);
    final selected = shown == _tools.image ? _tools.selected?.cell : null;
    const mark = Color(0xffffe082);
    if (showsSymbols) {
      _painter.paint(
        canvas,
        visible,
        chart,
        onColors: _tools.view == PatternView.both,
        selected: selected,
        mark: mark,
        highlight: highlight,
      );
    } else {
      details?.paintParts(canvas, visible);
    }
    if (_session.tools.showGrid) {
      paintGrid(
        canvas,
        visible,
        scale,
        colorOnScreen(_session.tools.gridColor),
      );
    }
    // The grid would hide them.
    details?.paintLines(canvas, visible, scale);
    if (showsSymbols) {
      _painter.paintOrnaments(canvas, visible, selected: selected, mark: mark);
    } else {
      details?.paintOrnaments(canvas, visible, scale);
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
              label: Text(texts.threads),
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
            label: Text(texts.exportMenu),
            onPressed: _export,
          ),
        ],
      ),
    );
  }

  Widget _threadList([ScrollController? controller]) {
    final threads = _tools.threads;
    final perInch = _tools.chart!.fabric.countPerInch.toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            '${texts.colorCount(threads.length)}\n${_finishedSize()}',
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: TextButton.icon(
            icon: const Icon(Icons.shopping_cart_outlined),
            label: Text(texts.shoppingList),
            onPressed: () => unawaited(
              showShoppingList(context, _session, _tools.finished!),
            ),
          ),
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
                  subtitle: Text(
                    [
                      describeUse(thread.use),
                      // Beads aren't made of thread.
                      if (threadFor(thread.use) case final needed
                          when needed > 0)
                        if (skeinsFor(needed / thread.threadCount, perInch)
                            case final skeins)
                          thread.threadCount > 1
                              ? texts.skeinsOfEach(skeins)
                              : texts.skeinCount(skeins),
                    ].join(', '),
                    maxLines: max(2, _rowLines),
                    overflow: TextOverflow.ellipsis,
                  ),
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
