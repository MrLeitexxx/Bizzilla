import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/background.dart';
import '../project/project.dart';
import '../project/session.dart';
import '../widgets/detail_painter.dart';
import '../widgets/photo_view.dart';

/// Shows the next pattern of [version] with backstitches and part stitches
/// that follow the photo, and makes it if the user wants to.
Future<void> showOutlinesScreen(
  BuildContext context,
  ProjectSession session,
  PhotoColors version,
) => Navigator.push(
  context,
  MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => OutlinesScreen(session, version),
  ),
);

class OutlinesScreen extends StatefulWidget {
  const OutlinesScreen(this.session, this.version, {super.key});

  final ProjectSession session;
  final PhotoColors version;

  @override
  State<OutlinesScreen> createState() => _OutlinesScreenState();
}

/// What the user holds a button to see.
enum _Held { photo, plain }

typedef _Result = ({StitchPattern pattern, ui.Image picture});

class _OutlinesScreenState extends State<OutlinesScreen> {
  /// With fewer pixels per stitch than this, most details are too small.
  static const _goodPixels = 5;

  final _position = ViewPosition();
  late final _grid = _session.nextGrid;

  // Whether to look for each, and how hard.
  late bool _outlines, _edges;
  late int _outlineStrength, _edgeStrength;
  _Held? _held;

  _Result? _plain;

  /// What was found before, so that switching back is immediate.
  final _known = <PhotoDetails, _Result>{};

  /// What is on screen. An older one while the next is being worked out.
  _Result? _shown;
  bool _ready = false;
  bool _failed = false;
  Canceller? _working;

  ProjectSession get _session => widget.session;

  PhotoDetails get _details => PhotoDetails(
    outlines: _outlines ? _outlineStrength : 0,
    edges: _edges ? _edgeStrength : 0,
  );

  @override
  void initState() {
    super.initState();
    final storage = _session.storage;
    int strength(String name) =>
        (storage.get<int>(name) ?? 3).clamp(1, PhotoDetails.strongest);
    _outlines = storage.get<bool>('outlines') ?? true;
    _edges = storage.get<bool>('edges') ?? true;
    _outlineStrength = strength('outlineStrength');
    _edgeStrength = strength('edgeStrength');
    unawaited(_find());
  }

  @override
  void dispose() {
    _working?.cancel();
    _position.dispose();
    super.dispose();
  }

  Future<_Result> _resultOf(StitchPattern pattern) async => (
    pattern: pattern,
    picture: await pictureOfStitches(
      pattern,
      fabric: _session.project.fabricColor,
    ),
  );

  Future<void> _find() async {
    _working?.cancel();
    final working = _working = Canceller();
    final details = _details;
    setState(() {
      _ready = false;
      _failed = false;
    });
    try {
      final plain = _plain ??= await _resultOf(
        await _session.squaresOf(widget.version, canceller: working),
      );
      final result = details.isNone
          ? plain
          : _known[details] ??
                await _resultOf(
                  await _session.detailed(
                    widget.version,
                    plain.pattern,
                    details,
                    canceller: working,
                  ),
                );
      if (!mounted || working != _working) return;
      if (_known.length > 8) _known.remove(_known.keys.first);
      _known[details] = result;
      setState(() {
        _shown = result;
        _ready = true;
      });
    } on Cancelled {
      // The user chose something else in the meantime.
    } catch (_) {
      // Perhaps there isn't enough memory.
      if (mounted && working == _working) setState(() => _failed = true);
    }
  }

  void _change(VoidCallback change) {
    final before = _details;
    setState(change);
    if (_details != before) unawaited(_find());
  }

  void _make() {
    final storage = _session.storage;
    unawaited(storage.set('outlines', _outlines));
    unawaited(storage.set('edges', _edges));
    unawaited(storage.set('outlineStrength', _outlineStrength));
    unawaited(storage.set('edgeStrength', _edgeStrength));
    _session.addPattern(widget.version, _shown!.pattern, _details);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(texts.outlinesAndEdges),
      actions: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 12),
          child: ConstrainedBox(
            // Leaves room for the title if the text is large.
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width / 2,
            ),
            child: FilledButton(
              onPressed: _ready ? _make : null,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(texts.makePattern),
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 720 || isLowScreen(context)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: isLowScreen(context) ? 300 : 340,
                  child: SingleChildScrollView(child: _controls(context)),
                ),
                Expanded(child: _preview()),
              ],
            );
          }
          return Column(
            children: [
              Expanded(child: _preview()),
              ControlsBelow(
                available: constraints.maxHeight,
                child: _controls(context),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _preview() {
    final shown = switch (_held) {
      _Held.photo => null,
      _Held.plain => _plain,
      null => _shown ?? _plain,
    };
    if (shown == null && _held != _Held.photo) {
      return Center(
        child: _failed
            ? Text(texts.cantShow)
            : const CircularProgressIndicator(),
      );
    }
    final photo = _session.photo;
    final details = shown == null || !shown.pattern.hasDetails
        ? null
        : DetailPainter.of(shown.pattern);
    return Stack(
      children: [
        Positioned.fill(
          child: PhotoView(
            picture: shown?.picture ?? _session.photoPicture,
            photoSize: Size(photo.width.toDouble(), photo.height.toDouble()),
            coveredSize: shown == null
                ? null
                : Size(
                    _grid.coveredWidth.toDouble(),
                    _grid.coveredHeight.toDouble(),
                  ),
            position: _position,
            label: switch (_held) {
              _Held.photo => texts.photo,
              _Held.plain => texts.withoutDetails,
              null => texts.outlinesAndEdges,
            },
            paintOver: details == null
                ? null
                : (canvas, visible, scale) =>
                      details.paintOnPhoto(canvas, visible, scale, _grid),
          ),
        ),
        if (!_ready && !_failed) const LinearProgressIndicator(),
        Positioned(
          left: 8,
          bottom: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _holdButton(_Held.photo, texts.photo),
              _holdButton(_Held.plain, texts.withoutDetails),
            ],
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: ZoomButtons(_position, onlyFit: true),
        ),
      ],
    );
  }

  Widget _holdButton(_Held what, String label) => HoldButton(
    label: texts.holdToSee(label),
    isHeld: _held == what,
    onChanged: (held) => setState(() => _held = held ? what : null),
  );

  Widget _controls(BuildContext context) {
    final small = _grid.stitchWidth < _grid.stitchHeight
        ? _grid.stitchWidth
        : _grid.stitchHeight;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              _failed
                  ? texts.cantShow
                  : !_ready
                  ? texts.looking
                  : texts.detailsFound(
                      _shown!.pattern.backstitches.length,
                      _shown!.pattern.partStitches.length,
                    ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (small < _goodPixels) ...[
            const SizedBox(height: 8),
            Text(
              small < PhotoDetails.fewestPixels
                  ? texts.tooFewPixels
                  : texts.fewPixels,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          _choice(
            title: texts.findOutlines,
            hint: texts.findOutlinesHint,
            isOn: _outlines,
            onSwitch: (value) => _outlines = value,
            strength: _outlineStrength,
            onStrength: (value) => _outlineStrength = value,
          ),
          _choice(
            title: texts.smoothEdges,
            hint: texts.smoothEdgesHint,
            isOn: _edges,
            onSwitch: (value) => _edges = value,
            strength: _edgeStrength,
            onStrength: (value) => _edgeStrength = value,
          ),
          const SizedBox(height: 8),
          Text(
            texts.detailsExplained,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  /// A switch, and below it how much to look for. That keeps its place when
  /// it's off, so that nothing else moves.
  Widget _choice({
    required String title,
    required String hint,
    required bool isOn,
    required void Function(bool value) onSwitch,
    required int strength,
    required void Function(int value) onStrength,
  }) {
    String describe(double value) =>
        texts.strengthOf(value.round(), PhotoDetails.strongest);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(title),
          subtitle: Text(hint),
          value: isOn,
          onChanged: (value) => _change(() => onSwitch(value)),
        ),
        Row(
          children: [
            ExcludeSemantics(child: Text(texts.fewer)),
            Expanded(
              child: Slider(
                value: strength.toDouble(),
                min: 1,
                max: PhotoDetails.strongest.toDouble(),
                divisions: PhotoDetails.strongest - 1,
                label: '$strength',
                semanticFormatterCallback: (value) =>
                    '$title, ${describe(value)}',
                onChanged: isOn
                    ? (value) => _change(() => onStrength(value.round()))
                    : null,
              ),
            ),
            ExcludeSemantics(child: Text(texts.more)),
          ],
        ),
      ],
    );
  }
}
