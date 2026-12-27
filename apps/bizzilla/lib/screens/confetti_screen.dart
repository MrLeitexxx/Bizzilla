import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/background.dart';
import '../project/session.dart';
import '../widgets/detail_painter.dart';
import '../widgets/photo_view.dart';

/// Shows [pattern] without its single stitches and small groups. Returns the
/// new colours, or null if the user cancels.
Future<Map<int, StitchColor>?> showConfettiScreen(
  BuildContext context,
  StitchPattern pattern, {
  required Rgb fabric,
  Set<int>? within,
}) => Navigator.push(
  context,
  MaterialPageRoute<Map<int, StitchColor>>(
    fullscreenDialog: true,
    builder: (_) => ConfettiScreen(pattern, fabric: fabric, within: within),
  ),
);

class ConfettiScreen extends StatefulWidget {
  const ConfettiScreen(
    this.pattern, {
    super.key,
    required this.fabric,
    this.within,
  });

  final StitchPattern pattern;
  final Rgb fabric;

  /// The only squares that may change, or null for all.
  final Set<int>? within;

  @override
  State<ConfettiScreen> createState() => _ConfettiScreenState();
}

class _ConfettiScreenState extends State<ConfettiScreen> {
  static const _most = 10;

  final _position = ViewPosition();
  int _largest = 1;
  bool _keepDetails = true;
  bool _holding = false;

  /// Null while it's being worked out.
  Map<int, StitchColor>? _changes;
  ui.Image? _before, _after;
  Canceller? _working;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  @override
  void dispose() {
    _working?.cancel();
    _position.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final before = await pictureOfStitches(
      widget.pattern,
      fabric: widget.fabric,
    );
    if (!mounted) return;
    setState(() => _before = before);
    await _find();
  }

  Future<void> _find() async {
    _working?.cancel();
    final working = _working = Canceller();
    setState(() => _changes = null);
    try {
      final changes = await runInBackground(
        _finding(widget.pattern, _largest, _keepDetails, widget.within),
        canceller: working,
      );
      final after = await pictureOfStitches(
        widget.pattern,
        fabric: widget.fabric,
        changes: changes,
      );
      if (!mounted || working != _working) return;
      setState(() {
        _changes = changes;
        _after = after;
      });
    } on Cancelled {
      // The user chose something else in the meantime.
    }
  }

  @override
  Widget build(BuildContext context) {
    final changes = _changes;
    return Scaffold(
      appBar: AppBar(
        title: Text(texts.removeConfetti),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton(
              onPressed: changes == null || changes.isEmpty
                  ? null
                  : () => Navigator.pop(context, changes),
              child: Text(texts.removeAction),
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
  }

  Widget _preview() {
    final picture = _holding ? _before : _after ?? _before;
    if (picture == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final StitchPattern(:width, :height) = widget.pattern;
    return Stack(
      children: [
        Positioned.fill(
          child: PhotoView(
            picture: picture,
            photoSize: Size(width.toDouble(), height.toDouble()),
            position: _position,
            label: _holding ? texts.before : texts.removeConfetti,
            paintOver: widget.pattern.hasDetails
                ? DetailPainter.of(widget.pattern).paint
                : null,
          ),
        ),
        if (_changes == null) const LinearProgressIndicator(),
        Positioned(
          left: 8,
          bottom: 8,
          child: HoldButton(
            label: texts.holdToSee(texts.before),
            isHeld: _holding,
            onChanged: (held) => setState(() => _holding = held),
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

  Widget _controls(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(texts.confettiExplained),
        if (widget.within != null) ...[
          const SizedBox(height: 8),
          Text(texts.onlySelected),
        ],
        const SizedBox(height: 12),
        Text(texts.confettiUpTo(_largest)),
        Slider(
          value: _largest.toDouble(),
          min: 1,
          max: _most.toDouble(),
          divisions: _most - 1,
          label: '$_largest',
          semanticFormatterCallback: (value) =>
              texts.confettiUpTo(value.round()),
          onChanged: (value) {
            if (value.round() == _largest) return;
            _largest = value.round();
            unawaited(_find());
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(texts.keepDetails),
          subtitle: Text(texts.keepDetailsHint),
          value: _keepDetails,
          onChanged: (value) {
            _keepDetails = value;
            unawaited(_find());
          },
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(switch (_changes?.length) {
            null => texts.looking,
            0 => texts.nothingToReplace,
            final count => texts.stitchesChange(count),
          }, style: Theme.of(context).textTheme.titleSmall),
        ),
      ],
    ),
  );
}

// Top-level, so that it refers to nothing but its own values.
Map<int, StitchColor> Function(OnProgress) _finding(
  StitchPattern pattern,
  int largest,
  bool keepDetails,
  Set<int>? within,
) =>
    (_) => removeConfetti(
      pattern,
      largest,
      keepDetails: keepDetails,
      within: within,
    );
