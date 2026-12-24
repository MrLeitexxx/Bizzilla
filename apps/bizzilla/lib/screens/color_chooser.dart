import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../photo.dart';
import '../project/files.dart';
import '../project/session.dart';
import '../widgets/color_names.dart';
import '../widgets/photo_view.dart';

/// Where to choose a colour from.
enum ColorSource {
  square,
  pattern,
  dmc,
  anchor,
  picture,
  free;

  String get label => switch (this) {
    square => texts.fromSquare,
    pattern => texts.fromPattern,
    dmc => texts.fromDmc,
    anchor => texts.fromAnchor,
    picture => texts.fromPicture,
    free => texts.fromFree,
  };
}

/// Lets the user choose a colour for the pattern that is being edited, within
/// the restriction to DMC or Anchor. With [cell], also offers the photo's own
/// colours in that square. Returns null if the user cancels.
Future<StitchColor?> chooseColor(
  BuildContext context,
  ProjectSession session, {
  required StitchColor current,
  required String title,
  int? cell,
}) => showDialog<StitchColor>(
  context: context,
  builder: (_) => _ColorChooser(session, current, title, cell),
);

class _ColorChooser extends StatefulWidget {
  const _ColorChooser(this.session, this.current, this.title, this.cell);

  final ProjectSession session;
  final StitchColor current;
  final String title;
  final int? cell;

  @override
  State<_ColorChooser> createState() => _ColorChooserState();
}

class _ColorChooserState extends State<_ColorChooser> {
  static const _setting = 'colorSource';

  late StitchColor _selected = _session.tools.restrict(widget.current);
  late final List<StitchColor> _squareColors = widget.cell == null
      ? const []
      : _session.tools.photoColors(widget.cell!);
  late final List<StitchColor> _patternColors = {
    for (final color in _session.tools.pattern.stitchCounts().keys)
      _session.tools.restrict(color),
  }.toList();
  late ColorSource _source = _firstSource();
  bool _byNumber = false;
  String _search = '';

  // The picture to choose from, at first the photo.
  late RgbImage _photo = _session.photo;
  late ui.Image _picture = _session.photoPicture;
  late bool _hasPicture = !_session.project.isBlank;
  final _position = ViewPosition();

  ProjectSession get _session => widget.session;
  ThreadBrand? get _restriction => _session.tools.restriction;

  List<ColorSource> get _sources => [
    if (_squareColors.length > 1) ColorSource.square,
    ColorSource.pattern,
    if (_restriction != ThreadBrand.anchor) ColorSource.dmc,
    if (_restriction != ThreadBrand.dmc) ColorSource.anchor,
    ColorSource.picture,
    if (_restriction == null) ColorSource.free,
  ];

  ColorSource _firstSource() {
    if (_sources.contains(ColorSource.square)) return ColorSource.square;
    final last = ColorSource.values.asNameMap()[_session.storage.get(_setting)];
    return _sources.contains(last) ? last! : ColorSource.pattern;
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _select(StitchColor color) =>
      setState(() => _selected = _session.tools.restrict(color));

  void _accept(StitchColor color) {
    if (_source != ColorSource.square) {
      unawaited(_session.storage.set(_setting, _source.name));
    }
    Navigator.pop(context, color);
  }

  Future<void> _openPicture() async {
    final photo = await pickPicture(context);
    if (photo == null) return;
    final picture = await pictureFromRgba(
      photo.width,
      photo.height,
      toRgba(photo.pixelCount, (i) => photo[i]),
    );
    if (!mounted) return;
    setState(() {
      _photo = photo;
      _picture = picture;
      _hasPicture = true;
    });
    _position.fit();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600, maxHeight: 640),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (!isLowScreen(context))
              Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            DropdownButtonFormField<ColorSource>(
              initialValue: _source,
              isExpanded: true,
              decoration: InputDecoration(labelText: texts.chooseFrom),
              items: [
                for (final source in _sources)
                  DropdownMenuItem(value: source, child: Text(source.label)),
              ],
              onChanged: (source) => setState(() {
                _source = source!;
                _search = '';
              }),
            ),
            Expanded(
              child: switch (_source) {
                ColorSource.square => _grid(_squareColors),
                ColorSource.pattern => _grid(_byLikeness(_patternColors)),
                ColorSource.dmc => _threads(ThreadList.dmc),
                ColorSource.anchor => _threads(ThreadList.anchor),
                ColorSource.picture => _pictureView(),
                ColorSource.free => _FreeColor(
                  _selected.color,
                  onChanged: (color) => _select(StitchColor(color)),
                ),
              },
            ),
            Row(
              spacing: 8,
              children: [
                Tooltip(
                  message: texts.now,
                  child: ColorSwatchBox(widget.current.color, size: 32),
                ),
                const Icon(Icons.arrow_forward, size: 16),
                ColorSwatchBox(_selected.color, size: 32),
                Expanded(
                  child: Text(
                    describeColor(_selected),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(texts.cancel),
                ),
                FilledButton(
                  onPressed: () => _accept(_selected),
                  child: Text(texts.use),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  /// The colours most like the current one first.
  List<StitchColor> _byLikeness(Iterable<StitchColor> colors) {
    int distance(StitchColor c) =>
        c.color.classicDistance(widget.current.color);
    return colors.toList()..sort((a, b) => distance(a) - distance(b));
  }

  Widget _threads(ThreadList list) {
    final search = _search.trim().toLowerCase();
    final colors = [
      for (final thread in list.threads)
        if (thread.code.toLowerCase().startsWith(search) ||
            thread.name.toLowerCase().contains(search))
          StitchColor(thread.color, thread.brand),
    ];
    return Column(
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                key: ValueKey(list.brand),
                decoration: InputDecoration(
                  labelText: texts.numberOrName,
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (text) => setState(() => _search = text),
              ),
            ),
            FilterChip(
              label: Text(texts.byNumber),
              selected: _byNumber,
              onSelected: (value) => setState(() => _byNumber = value),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: _grid(_byNumber ? colors : _byLikeness(colors))),
      ],
    );
  }

  Widget _grid(List<StitchColor> colors) {
    if (colors.isEmpty) return Center(child: Text(texts.nothingFound));
    final scheme = Theme.of(context).colorScheme;
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 72,
        mainAxisExtent: 64,
      ),
      itemCount: colors.length,
      itemBuilder: (context, i) {
        final color = colors[i];
        final selected = color.color == _selected.color;
        return Tooltip(
          message: describeColor(color),
          child: Semantics(
            button: true,
            selected: selected,
            label: describeColor(color),
            excludeSemantics: true,
            onTap: () => _select(color),
            child: InkWell(
              onTap: () => _select(color),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    width: 2,
                    color: selected ? scheme.primary : Colors.transparent,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ColorSwatchBox(color.color, size: double.infinity),
                    ),
                    Text(
                      color.thread?.code ?? hexOf(color.color),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pictureView() => !_hasPicture
      ? Center(
          child: OutlinedButton(
            onPressed: _openPicture,
            child: Text(texts.openPicture),
          ),
        )
      : Column(
          children: [
            Expanded(
              child: PhotoView(
                picture: _picture,
                photoSize: Size(
                  _photo.width.toDouble(),
                  _photo.height.toDouble(),
                ),
                position: _position,
                label: texts.pictureToChoose,
                actions: PhotoActions(
                  onTap: (point) => _select(
                    StitchColor(
                      _photo[point.dy.floor() * _photo.width +
                          point.dx.floor()],
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(child: Text(texts.tapTheColor)),
                TextButton(
                  onPressed: _openPicture,
                  child: Text(texts.anotherPicture),
                ),
              ],
            ),
          ],
        );
}

/// Sliders for hue, saturation and brightness, and a field for the number.
class _FreeColor extends StatefulWidget {
  const _FreeColor(this.color, {required this.onChanged});

  final Rgb color;
  final void Function(Rgb color) onChanged;

  @override
  State<_FreeColor> createState() => _FreeColorState();
}

class _FreeColorState extends State<_FreeColor> {
  late HSVColor _color = HSVColor.fromColor(colorOnScreen(widget.color));
  late final _hex = TextEditingController(text: hexOf(widget.color));

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(HSVColor color) {
    setState(() => _color = color);
    final rgb = Rgb.fromValue(color.toColor().toARGB32() & 0xffffff);
    _hex.text = hexOf(rgb);
    widget.onChanged(rgb);
  }

  void _setHex(String text) {
    final digits = text.trim().replaceFirst('#', '');
    final value = int.tryParse(digits, radix: 16);
    if (digits.length != 6 || value == null || value < 0) return;
    final rgb = Rgb.fromValue(value);
    setState(() => _color = HSVColor.fromColor(colorOnScreen(rgb)));
    widget.onChanged(rgb);
  }

  Widget _slider(
    String label,
    double value,
    double max,
    HSVColor Function(double value) change,
  ) => Row(
    children: [
      SizedBox(width: 88, child: Text(label)),
      Expanded(
        child: Slider(
          value: value,
          max: max,
          semanticFormatterCallback: (value) =>
              '$label ${(value * 100 / max).round()}%',
          onChanged: (value) => _set(change(value)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      children: [
        _slider(texts.hue, _color.hue, 360, _color.withHue),
        _slider(texts.saturation, _color.saturation, 1, _color.withSaturation),
        _slider(texts.brightness, _color.value, 1, _color.withValue),
        const SizedBox(height: 8),
        TextField(
          controller: _hex,
          decoration: InputDecoration(labelText: texts.colorNumber),
          onChanged: _setHex,
        ),
      ],
    ),
  );
}
