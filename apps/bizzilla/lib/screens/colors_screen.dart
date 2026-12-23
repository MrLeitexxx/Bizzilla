import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb;

import '../project/color_choice.dart';
import '../project/session.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart';

/// Stage 1: choose how many colours to use, and which.
class ColorsScreen extends StatefulWidget {
  const ColorsScreen(this.session, {super.key, required this.onCreated});

  final ProjectSession session;
  final VoidCallback onCreated;

  @override
  State<ColorsScreen> createState() => _ColorsScreenState();
}

class _ColorsScreenState extends State<ColorsScreen> {
  final _position = ViewPosition();
  late final _count = TextEditingController(text: '${_choice.count}');
  bool _countIsValid = true;

  ProjectSession get _session => widget.session;
  ColorChoice get _choice => _session.choice;

  @override
  void dispose() {
    _position.dispose();
    _count.dispose();
    super.dispose();
  }

  void _setCount(String text) {
    final count = int.tryParse(text);
    setState(() {
      _countIsValid = count != null && count <= ColorChoice.maxCount;
      if (_countIsValid) _choice.count = count!;
    });
  }

  Future<void> _create() async {
    final done = await withProgress(context, 'Choosing the colours', (
      progress,
      canceller,
    ) async {
      await _session.createColors(onProgress: progress, canceller: canceller);
      return true;
    });
    if (done != null && mounted) widget.onCreated();
  }

  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.sizeOf(context).shortestSide < 600;
    final photo = Stack(
      children: [
        Positioned.fill(
          child: PhotoView(
            picture: _session.photoPicture,
            photoSize: Size(
              _session.photo.width.toDouble(),
              _session.photo.height.toDouble(),
            ),
            position: _position,
            label: 'Your photo',
            onTapPhoto: _choice.mode.usesAll
                ? null
                : (x, y) => setState(
                    () => _choice.pick(
                      _session.photo[y * _session.photo.width + x],
                    ),
                  ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: ZoomButtons(_position, onlyFit: small),
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) =>
          constraints.maxWidth >= 720 || isLowScreen(context)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: isLowScreen(context) ? 300 : 340,
                  child: SingleChildScrollView(child: _options(context)),
                ),
                Expanded(child: photo),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 4, child: photo),
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(child: _options(context)),
                ),
              ],
            ),
    );
  }

  Widget _options(BuildContext context) {
    final mode = _choice.mode;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          DropdownButtonFormField<ColorMode>(
            initialValue: mode,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Colours to use'),
            items: [
              for (final mode in ColorMode.values)
                DropdownMenuItem(value: mode, child: Text(mode.label)),
            ],
            onChanged: (mode) => setState(() => _choice.mode = mode!),
          ),
          if (!mode.usesAll)
            TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Number of colours',
                errorText: _countIsValid
                    ? null
                    : 'Enter a number up to ${ColorChoice.maxCount}',
              ),
              onChanged: _setCount,
            ),
          SegmentedButton<ColorMatching>(
            segments: const [
              ButtonSegment(
                value: ColorMatching.classic,
                label: Text('Classic'),
              ),
              ButtonSegment(
                value: ColorMatching.natural,
                label: Text('Natural'),
              ),
            ],
            selected: {_choice.matching},
            onSelectionChanged: (selected) =>
                setState(() => _choice.matching = selected.single),
          ),
          Text(
            _choice.matching == ColorMatching.classic
                ? 'Matches colours the way Cstitch does.'
                : 'Matches colours the way the eye sees them.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (!mode.usesAll) _picked(context),
          FilledButton(
            onPressed: _choice.isPossible && (_countIsValid || mode.usesAll)
                ? _create
                : null,
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Widget _picked(BuildContext context) {
    final picked = _choice.picked;
    if (picked.isEmpty) {
      return const Text(
        'To make sure a colour is used, tap it in the photo. '
        'It’s added to the number above.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Colours you picked (${picked.length})')),
            TextButton(
              onPressed: () => setState(picked.clear),
              child: const Text('Clear'),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final color in picked)
              InputChip(
                avatar: CircleAvatar(backgroundColor: colorOnScreen(color)),
                label: Text(_nameOf(color)),
                deleteButtonTooltipMessage: 'Remove',
                onDeleted: () => setState(() => picked.remove(color)),
              ),
          ],
        ),
      ],
    );
  }

  String _nameOf(Rgb color) =>
      _choice.mode.threads?.withColor(color)?.code ??
      '#${color.value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

Color colorOnScreen(Rgb color) =>
    Color.fromARGB(255, color.r, color.g, color.b);
