import 'dart:async';
import 'dart:ui' as ui;

import 'package:bizzilla_format/bizzilla_format.dart' show SquareRule;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show maxSquareSize;

import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart';
import 'size_calculator.dart';

/// Stage 2: compare versions side by side, and turn one into a pattern.
class CompareScreen extends StatefulWidget {
  const CompareScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _right = ViewPosition();
  final _ownLeft = ViewPosition();
  bool _linked = true;
  bool _showLeft = true;
  bool _holding = false;

  /// How much of the width the left side takes.
  double _share = 0.5;

  ProjectSession get _session => widget.session;
  ViewPosition get _left => _linked ? _right : _ownLeft;

  @override
  void dispose() {
    _right.dispose();
    _ownLeft.dispose();
    super.dispose();
  }

  Future<void> _delete(ProjectImage image) async {
    final delete = await confirm(
      context,
      title: 'Delete this version?',
      message: image.pattern == null
          ? '“${image.label}” will be deleted. Patterns made from it stay.'
          : '“${image.label}” will be deleted, with any changes you made to '
                'it.',
      action: 'Delete',
    );
    if (delete) _session.remove(image);
  }

  void _setLeft(ProjectImage image) {
    _session
      ..left = image
      ..refresh();
  }

  void _setRight(ProjectImage image) {
    _session
      ..right = image
      ..refresh();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => isLowScreen(context)
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _oneAtATime()),
              const VerticalDivider(width: 1),
              SizedBox(
                width: 260,
                child: SingleChildScrollView(child: _PatternBar(_session)),
              ),
            ],
          )
        : Column(
            children: [
              Expanded(
                child: constraints.maxWidth >= 720
                    ? _sideBySide(constraints.maxWidth)
                    : _oneAtATime(),
              ),
              const Divider(height: 1),
              _PatternBar(_session),
            ],
          ),
  );

  Widget _sideBySide(double width) => Column(
    children: [
      Expanded(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_showLeft) ...[
              SizedBox(
                width: (width - 8) * _share,
                child: _pane(_session.left, _setLeft, _left),
              ),
              MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (details) => setState(
                    () => _share = (_share + details.delta.dx / (width - 8))
                        .clamp(0.25, 0.75),
                  ),
                  child: const SizedBox(width: 8, child: VerticalDivider()),
                ),
              ),
            ],
            Expanded(child: _pane(_session.right, _setRight, _right)),
          ],
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(
              _showLeft ? Icons.vertical_split : Icons.vertical_split_outlined,
            ),
            tooltip: _showLeft ? 'Hide the left side' : 'Show the left side',
            onPressed: () => setState(() => _showLeft = !_showLeft),
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'Swap sides',
            onPressed: _swap,
          ),
          IconButton(
            icon: Icon(_linked ? Icons.link : Icons.link_off),
            tooltip: _linked ? 'Move sides separately' : 'Move sides together',
            onPressed: () => setState(() {
              if (_linked) _ownLeft.copy(_right);
              _linked = !_linked;
            }),
          ),
          ZoomButtons(_right),
        ],
      ),
    ],
  );

  void _swap() {
    final left = _session.left;
    _session.left = _session.right;
    _setRight(left);
  }

  Widget _oneAtATime() => Column(
    children: [
      Expanded(
        child: _pane(
          _session.right,
          _setRight,
          _right,
          shown: _holding ? _session.left : null,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                child: Listener(
                  onPointerDown: (_) => setState(() => _holding = true),
                  onPointerUp: (_) => setState(() => _holding = false),
                  onPointerCancel: (_) => setState(() => _holding = false),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'Hold to see: ${_session.left.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            PopupMenuButton<ProjectImage>(
              icon: const Icon(Icons.compare_arrows),
              tooltip: 'Choose what to compare with',
              onSelected: _setLeft,
              itemBuilder: (_) => [
                for (final image in _session.images)
                  PopupMenuItem(value: image, child: Text(image.label)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.fit_screen),
              tooltip: 'Show all',
              onPressed: _right.fit,
            ),
          ],
        ),
      ),
    ],
  );

  /// A list to choose from, above the picture. [shown] replaces the picture
  /// for a moment.
  Widget _pane(
    ProjectImage selected,
    void Function(ProjectImage) onSelected,
    ViewPosition position, {
    ProjectImage? shown,
  }) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: DropdownButton<ProjectImage>(
                value: selected,
                isExpanded: true,
                underline: const SizedBox(),
                items: [
                  for (final image in _session.images)
                    DropdownMenuItem(
                      value: image,
                      child: Text(image.label, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (image) => onSelected(image!),
              ),
            ),
            if (selected != ProjectImage.photo)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete this version',
                onPressed: () => _delete(selected),
              ),
          ],
        ),
      ),
      Expanded(
        child: _VersionView(
          session: _session,
          image: shown ?? selected,
          position: position,
        ),
      ),
    ],
  );
}

/// The picture of one version. Keeps showing the last one until the next is
/// ready.
class _VersionView extends StatefulWidget {
  const _VersionView({
    required this.session,
    required this.image,
    required this.position,
  });

  final ProjectSession session;
  final ProjectImage image;
  final ViewPosition position;

  @override
  State<_VersionView> createState() => _VersionViewState();
}

class _VersionViewState extends State<_VersionView> {
  ProjectImage? _shown;
  ui.Image? _picture;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(_VersionView old) {
    super.didUpdateWidget(old);
    if (widget.image != old.image) unawaited(_load());
  }

  Future<void> _load() async {
    final image = widget.image;
    ui.Image? picture;
    try {
      picture = await widget.session.pictureOf(image);
    } catch (_) {
      // Shown below.
    }
    if (!mounted || image != widget.image) return;
    setState(() {
      _failed = picture == null;
      _shown = image;
      _picture = picture;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final picture = _picture;
    if (_failed) {
      return const Center(child: Text('This version can’t be shown.'));
    }
    if (shown == null || picture == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final photo = widget.session.photo;
    final pattern = shown.pattern;
    return Stack(
      children: [
        Positioned.fill(
          child: PhotoView(
            picture: picture,
            photoSize: Size(photo.width.toDouble(), photo.height.toDouble()),
            // Pixels that didn't fill a whole square aren't in the pattern.
            coveredSize: pattern == null
                ? null
                : Size(
                    (pattern.editor.pattern.width * pattern.squareSize)
                        .toDouble(),
                    (pattern.editor.pattern.height * pattern.squareSize)
                        .toDouble(),
                  ),
            position: widget.position,
            label: shown.label,
          ),
        ),
        if (shown != widget.image) const LinearProgressIndicator(),
      ],
    );
  }
}

/// Makes a pattern from the version on the right.
class _PatternBar extends StatelessWidget {
  const _PatternBar(this.session);

  final ProjectSession session;

  /// The colours to use: those that are shown, or else the latest.
  ProjectImage? get _source {
    for (final image in [
      session.right,
      session.left,
      ...session.images.reversed,
    ]) {
      if (image.colors case final colors? when !colors.hidden) {
        return ProjectImage.colors(colors);
      }
    }
    return null;
  }

  Future<void> _create(BuildContext context, ProjectImage source) =>
      withProgress(context, 'Making the pattern', (progress, canceller) async {
        await session.createPattern(
          source.colors!,
          onProgress: progress,
          canceller: canceller,
        );
        return true;
      });

  Future<void> _calculate(BuildContext context) async {
    final size = await showSizeCalculator(context, session);
    if (size == null) return;
    session
      ..squareSize = size
      ..refresh();
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    if (source == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Go to Colours first, to choose the colours to use.'),
      );
    }
    final size = session.squareSize;
    final photo = session.photo;
    final stitches = StitchedSize.of(photo.width, photo.height, size);
    final fabric = Fabric.load(session.storage);
    void setSize(int value) => session
      ..squareSize = value
      ..refresh();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pattern from ${source.label}'),
              Text(
                stitches.isPossible
                    ? '$stitches stitches, ${fabric.describe(stitches)}'
                    : 'The photo is too small for squares of this size',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                tooltip: 'Smaller squares',
                onPressed: size > 1 ? () => setSize(size - 1) : null,
              ),
              Flexible(child: Text('$size px per stitch')),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Larger squares',
                onPressed: size < maxSquareSize
                    ? () => setSize(size + 1)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.straighten),
                tooltip: 'Size calculator',
                onPressed: () => _calculate(context),
              ),
            ],
          ),
          SegmentedButton<SquareRule>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: SquareRule.median,
                label: Text('Median'),
                tooltip: 'Use the colour nearest to the whole square',
              ),
              ButtonSegment(
                value: SquareRule.mostCommon,
                label: Text('Most common'),
                tooltip: 'Use the colour that covers most of the square',
              ),
            ],
            selected: {session.squareRule},
            onSelectionChanged: (selected) => session
              ..squareRule = selected.single
              ..refresh(),
          ),
          FilledButton(
            onPressed: stitches.isPossible
                ? () => _create(context, source)
                : null,
            child: const Text('Make pattern'),
          ),
        ],
      ),
    );
  }
}
