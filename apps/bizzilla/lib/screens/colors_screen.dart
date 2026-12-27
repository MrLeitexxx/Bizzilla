import 'package:bizzilla_format/bizzilla_format.dart' show ColorMatching;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb, ThreadBrand;

import '../l10n/texts.dart';
import '../project/color_choice.dart';
import '../project/session.dart';
import '../widgets/color_names.dart';
import '../widgets/dialogs.dart';
import '../widgets/photo_view.dart';
import '../widgets/stage.dart';
import 'my_threads_screen.dart';

/// Stage 1: choose how many colours to use, and which.
class ColorsScreen extends StatefulWidget {
  const ColorsScreen(
    this.session,
    this.stage, {
    super.key,
    required this.onCreated,
    required this.onAdjust,
  });

  final ProjectSession session;
  final Stage stage;
  final VoidCallback onCreated;

  /// Lets the user crop and adjust the photo.
  final VoidCallback onAdjust;

  @override
  State<ColorsScreen> createState() => _ColorsScreenState();
}

class _ColorsScreenState extends State<ColorsScreen> {
  late final _count = TextEditingController(text: '${_choice.count}');
  bool _countIsValid = true;

  ProjectSession get _session => widget.session;
  ViewPosition get _position => widget.stage.position;
  ColorChoice get _choice => _session.choice;

  @override
  void dispose() {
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
    final done = await withProgress(context, texts.choosingColors, (
      progress,
      canceller,
    ) async {
      await _session.createColors(onProgress: progress, canceller: canceller);
      return true;
    });
    if (done != null && mounted) widget.onCreated();
  }

  Future<void> _editMine() async {
    await showMyThreads(context, _session.storage, _choice.brand);
    if (mounted) setState(() {});
  }

  Future<void> _setOnlyMine(bool value) async {
    setState(() => _choice.onlyMine = value);
    // There must be some to choose from.
    if (value && !_choice.onlyMine) await _editMine();
  }

  VoidCallback? get _next =>
      _choice.isPossible && (_countIsValid || _choice.usesAll) ? _create : null;

  @override
  Widget build(BuildContext context) {
    widget.stage
      ..image = ProjectImage.photo
      ..next = _next;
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
            label: texts.yourPhoto,
            actions: PhotoActions(
              onTap: _choice.usesAll
                  ? null
                  : (point) => setState(
                      () => _choice.pick(_session.photoColorAt(point)),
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
                  child: _panel(context),
                ),
                Expanded(child: photo),
              ],
            )
          : Column(
              children: [
                Expanded(flex: 4, child: photo),
                Expanded(flex: 5, child: _panel(context)),
              ],
            ),
    );
  }

  /// The button to go on always shows, unless that leaves little room for the
  /// options.
  Widget _panel(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final next = FilledButton(onPressed: _next, child: Text(texts.create));
      final hasRoom = constraints.maxHeight >= 300;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: _options(context, hasRoom ? null : next),
            ),
          ),
          if (hasRoom)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: next,
            ),
        ],
      );
    },
  );

  Widget _options(BuildContext context, Widget? next) {
    final brand = _choice.brand;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.crop_rotate),
            label: Text(texts.adjustPhotoButton),
            onPressed: widget.onAdjust,
          ),
          DropdownButtonFormField<ThreadBrand?>(
            initialValue: brand,
            isExpanded: true,
            decoration: InputDecoration(labelText: texts.colorsToUse),
            items: [
              for (final brand in ThreadBrand.values)
                DropdownMenuItem(
                  value: brand,
                  child: Text(texts.brandThreads(brand.label)),
                ),
              DropdownMenuItem(child: Text(texts.fromFree)),
            ],
            onChanged: (brand) => setState(() => _choice.brand = brand),
          ),
          if (brand != null)
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(texts.onlyMyThreads),
                    subtitle: Text(
                      texts.haveThreads(
                        _session.storage.myThreads.listOf(brand).threads.length,
                        brand.label,
                      ),
                    ),
                    value: _choice.onlyMine,
                    onChanged: _setOnlyMine,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.checklist),
                  tooltip: texts.myThreads,
                  onPressed: _editMine,
                ),
              ],
            ),
          if (brand != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _choice.onlyMine
                    ? texts.useAllMine(brand.label)
                    : texts.useAllColors(brand.label),
              ),
              value: _choice.usesAll,
              onChanged: (all) => setState(() => _choice.usesAll = all),
            ),
          if (!_choice.usesAll)
            TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: texts.numberOfColors,
                errorText: _countIsValid
                    ? null
                    : texts.numberUpTo('${ColorChoice.maxCount}'),
              ),
              onChanged: _setCount,
            ),
          if (brand != null) _blends(context),
          SegmentedButton<ColorMatching>(
            segments: [
              ButtonSegment(
                value: ColorMatching.classic,
                label: Text(texts.classic),
              ),
              ButtonSegment(
                value: ColorMatching.natural,
                label: Text(texts.natural),
              ),
            ],
            selected: {_choice.matching},
            onSelectionChanged: (selected) =>
                setState(() => _choice.matching = selected.single),
          ),
          Text(
            _choice.matching == ColorMatching.classic
                ? texts.classicHint
                : texts.naturalHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (!_choice.usesAll) _picked(context),
          ?next,
        ],
      ),
    );
  }

  Widget _blends(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(texts.blendsUpTo(_choice.blends)),
      Slider(
        value: _choice.blends.toDouble(),
        max: ColorChoice.maxBlends.toDouble(),
        divisions: ColorChoice.maxBlends,
        label: '${_choice.blends}',
        semanticFormatterCallback: (value) => texts.blendsUpTo(value.round()),
        onChanged: (value) => setState(() => _choice.blends = value.round()),
      ),
      Text(texts.blendsHint, style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  Widget _picked(BuildContext context) {
    final picked = _choice.picked;
    if (picked.isEmpty) {
      return Text(texts.pickHint);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(texts.pickedColors(picked.length))),
            TextButton(
              onPressed: () => setState(picked.clear),
              child: Text(texts.clear),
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
                deleteButtonTooltipMessage: texts.remove,
                onDeleted: () => setState(() => picked.remove(color)),
              ),
          ],
        ),
      ],
    );
  }

  String _nameOf(Rgb color) =>
      _choice.threads?.withColor(color)?.code ?? hexOf(color);
}
