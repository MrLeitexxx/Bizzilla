import 'package:bizzilla_format/bizzilla_format.dart' show SquareRule;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show maxSquareSize;

import '../l10n/texts.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/detail_painter.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart';
import '../widgets/picture_loader.dart';
import '../widgets/stage.dart';
import 'outlines_screen.dart';
import 'size_calculator.dart';

/// Stage 2: compare versions side by side, and turn one into a pattern.
class CompareScreen extends StatefulWidget {
  const CompareScreen(this.session, this.stage, {super.key});

  final ProjectSession session;
  final Stage stage;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _ownLeft = ViewPosition();
  bool _linked = true;
  bool _showLeft = true;
  bool _holding = false;

  /// How much of the width the left side takes.
  double _share = 0.5;

  ProjectSession get _session => widget.session;
  ViewPosition get _right => widget.stage.position;
  ViewPosition get _left => _linked ? _right : _ownLeft;

  @override
  void dispose() {
    _ownLeft.dispose();
    super.dispose();
  }

  Future<void> _delete(ProjectImage image) async {
    final delete = await confirm(
      context,
      title: texts.deleteVersionQuestion,
      message: image.pattern == null
          ? texts.deleteColorsMessage(image.label)
          : texts.deletePatternMessage(image.label),
      action: texts.delete,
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
  Widget build(BuildContext context) {
    widget.stage
      ..image = _session.right
      ..images = _session.images
      ..onImage = _setRight;
    return _layout();
  }

  Widget _layout() => LayoutBuilder(
    builder: (context, constraints) => isLowScreen(context)
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _oneAtATime()),
              const VerticalDivider(width: 1),
              SizedBox(
                width: 260,
                child: SingleChildScrollView(
                  child: _PatternBar(_session, widget.stage),
                ),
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
              ControlsBelow(
                available: constraints.maxHeight,
                child: _PatternBar(_session, widget.stage),
              ),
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
            tooltip: _showLeft ? texts.hideLeft : texts.showLeft,
            onPressed: () => setState(() => _showLeft = !_showLeft),
          ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: texts.swapSides,
            onPressed: _swap,
          ),
          IconButton(
            icon: Icon(_linked ? Icons.link : Icons.link_off),
            tooltip: _linked ? texts.moveSeparately : texts.moveTogether,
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
              child: HoldButton(
                label: texts.holdToSee(_session.left.label),
                isHeld: _holding,
                onChanged: (held) => setState(() => _holding = held),
              ),
            ),
            PopupMenuButton<ProjectImage>(
              icon: const Icon(Icons.compare_arrows),
              tooltip: texts.chooseComparison,
              onSelected: _setLeft,
              itemBuilder: (_) => [
                for (final image in _session.images)
                  PopupMenuItem(value: image, child: Text(image.label)),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.fit_screen),
              tooltip: texts.showAll,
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
                tooltip: texts.deleteVersion,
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

/// The picture of one version, in pixels of the photo.
class _VersionView extends StatelessWidget {
  const _VersionView({
    required this.session,
    required this.image,
    required this.position,
  });

  final ProjectSession session;
  final ProjectImage image;
  final ViewPosition position;

  Rect get _photo =>
      Offset.zero &
      Size(session.photo.width.toDouble(), session.photo.height.toDouble());

  /// Pixels that didn't fill a whole square aren't in the pattern.
  Rect _covered(ProjectImage image) => switch (image.pattern) {
    final pattern? => coveredBy(session.gridOf(pattern)),
    null => _photo,
  };

  @override
  Widget build(BuildContext context) => PictureLoader(
    session: session,
    image: image,
    builder: (shown, picture) {
      // Both pictures are in the same place, with room for the larger one.
      final all = _covered(session.left)
          .expandToInclude(_covered(session.right))
          .expandToInclude(_photo);
      final covered = _covered(shown).shift(-all.topLeft);
      return PhotoView(
        picture: picture,
        photoSize: all.size,
        covered: covered,
        position: position,
        label: shown.label,
        paintOver: switch (DetailPainter.ofImage(shown)) {
          final details? => (canvas, visible, scale) => details.paintOnPhoto(
            canvas,
            visible,
            scale,
            covered,
          ),
          null => null,
        },
      );
    },
  );
}

/// Makes a pattern from the version on the right.
class _PatternBar extends StatelessWidget {
  const _PatternBar(this.session, this.stage);

  final ProjectSession session;
  final Stage stage;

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
      withProgress(context, texts.makingPattern, (progress, canceller) async {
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
      ..exactSize = size
      ..refresh();
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    if (source == null) {
      stage.next = null;
      return Padding(
        padding: EdgeInsets.all(16),
        child: Text(texts.colorsFirst),
      );
    }
    final size = session.squareSize;
    final exact = session.exactSize;
    final stitches = session.stitchedSize;
    // With an exact size, these go to the nearest whole numbers.
    final isWhole = exact == null || session.photo.width == exact.width * size;
    final fabric = Fabric.load(session.storage);
    final next = stage.next = stitches.isPossible
        ? () => _create(context, source)
        : null;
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
              Text(texts.patternFrom(source.label)),
              Text(
                stitches.isPossible
                    ? texts.stitchesAndSize(
                        '$stitches',
                        fabric.describe(stitches),
                      )
                    : texts.photoTooSmall,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                tooltip: texts.smallerSquares,
                onPressed: !isWhole
                    ? () => setSize(size)
                    : size > 1
                    ? () => setSize(size - 1)
                    : null,
              ),
              Flexible(
                child: Text(
                  texts.pixelsPerStitch(
                    isWhole
                        ? '$size'
                        : formatNumber(session.photo.width / exact.width),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: texts.largerSquares,
                onPressed: size < maxSquareSize
                    ? () => setSize(size + 1)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.straighten),
                tooltip: texts.sizeCalculator,
                onPressed: () => _calculate(context),
              ),
            ],
          ),
          SegmentedButton<SquareRule>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: SquareRule.median,
                label: Text(texts.median),
                tooltip: texts.medianHint,
              ),
              ButtonSegment(
                value: SquareRule.mostCommon,
                label: Text(texts.mostCommon),
                tooltip: texts.mostCommonHint,
              ),
            ],
            selected: {session.squareRule},
            onSelectionChanged: (selected) => session
              ..squareRule = selected.single
              ..refresh(),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              // First, so that it's on screen on a phone held sideways.
              FilledButton(onPressed: next, child: Text(texts.makePattern)),
              OutlinedButton(
                onPressed: next == null
                    ? null
                    : () =>
                          showOutlinesScreen(context, session, source.colors!),
                child: Text(texts.outlinesAndEdgesMenu),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
