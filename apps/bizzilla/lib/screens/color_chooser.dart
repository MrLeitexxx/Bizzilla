import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../photo.dart';
import '../project/files.dart';
import '../project/session.dart';
import '../widgets/color_names.dart';
import '../widgets/free_color.dart';
import '../widgets/photo_view.dart';

/// Where to choose a colour from.
enum ColorSource {
  square,
  pattern,
  mine,
  dmc(ThreadBrand.dmc),
  anchor(ThreadBrand.anchor),
  madeira(ThreadBrand.madeira),
  cosmo(ThreadBrand.cosmo),
  blend,
  picture,
  free;

  const ColorSource([this.brand]);

  /// Whose threads to choose from, if any.
  final ThreadBrand? brand;

  String get label => switch (this) {
    square => texts.fromSquare,
    pattern => texts.fromPattern,
    mine => texts.myThreads,
    dmc || anchor || madeira || cosmo => texts.brandThreads(brand!.label),
    blend => texts.fromBlend,
    picture => texts.fromPicture,
    free => texts.fromFree,
  };
}

/// Lets the user choose a colour for the pattern that is being edited, within
/// the restriction to one brand. With [cell], also offers the photo's own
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
    for (final color in _session.tools.pattern.uses().keys)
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
    if (_mine.isNotEmpty) ColorSource.mine,
    if (!_session.tools.onlyMine)
      for (final source in ColorSource.values)
        if (source.brand case final brand?
            when brand == (_restriction ?? brand))
          source,
    if (_blendThreads.threads.length > 1) ColorSource.blend,
    ColorSource.picture,
    if (_restriction == null) ColorSource.free,
  ];

  /// The threads that the user has, as far as the restriction allows them.
  late final _mine = [
    for (final brand in ThreadBrand.values)
      if (brand == (_restriction ?? brand))
        _session.storage.myThreads.listOf(brand),
  ].where((list) => list.threads.isNotEmpty).toList();

  /// Whose threads to blend, if any brand is allowed.
  late ThreadBrand _blendBrand =
      threadsOfBlend(_selected)?.first.brand ??
      _selected.brand ??
      ThreadBrand.dmc;

  ThreadList get _blendThreads =>
      _session.tools.allowed ?? ThreadList.of(_blendBrand);

  /// The threads of the blend, and which of them the user is choosing.
  late (Thread, Thread) _blend = _firstBlend();
  int _strand = 0;

  /// The one that is being used, or else the nearest to that colour.
  (Thread, Thread) _firstBlend() {
    final threads = _blendThreads;
    if (threadsOfBlend(_selected) case [final a, final b]
        when threads.has(a) && threads.has(b)) {
      return (a, b);
    }
    return nearestBlend(widget.current.color, threads) ??
        (threads.threads[0], threads.threads[1]);
  }

  void _setBlend((Thread, Thread) blend) => setState(() {
    _blend = blend;
    _selected = blendOf(blend.$1, blend.$2);
  });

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
              onChanged: (source) {
                setState(() {
                  _source = source!;
                  _search = '';
                });
                if (source == ColorSource.blend) _setBlend(_blend);
              },
            ),
            Expanded(
              child: switch (_source) {
                ColorSource.square => _grid(_squareColors),
                ColorSource.pattern => _grid(_byLikeness(_patternColors)),
                ColorSource.dmc ||
                ColorSource.anchor ||
                ColorSource.madeira ||
                ColorSource.cosmo => _threads([ThreadList.of(_source.brand!)]),
                ColorSource.mine => _threads(_mine),
                ColorSource.blend => _blendView(),
                ColorSource.picture => _pictureView(),
                ColorSource.free => FreeColor(
                  _selected.color,
                  onChanged: (color) => _select(StitchColor(color)),
                ),
              },
            ),
            _bottom(),
          ],
        ),
      ),
    ),
  );

  /// The colour now and the new one, and the buttons, on two lines on a
  /// phone.
  Widget _bottom() => LayoutBuilder(
    builder: (context, constraints) {
      final colors = Row(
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
        ],
      );
      final buttons = [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: () => _accept(_selected),
          child: Text(texts.use),
        ),
      ];
      final needed = 200 + MediaQuery.textScalerOf(context).scale(130);
      if (constraints.maxWidth >= needed) {
        return Row(
          spacing: 8,
          children: [
            Expanded(child: colors),
            ...buttons,
          ],
        );
      }
      return Column(
        children: [
          colors,
          SizedBox(
            width: double.infinity,
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              children: buttons,
            ),
          ),
        ],
      );
    },
  );

  /// The colours most like the current one first.
  List<StitchColor> _byLikeness(Iterable<StitchColor> colors) {
    int distance(StitchColor c) =>
        c.color.classicDistance(widget.current.color);
    return colors.toList()..sort((a, b) => distance(a) - distance(b));
  }

  Widget _blendView() {
    final (a, b) = _blend;
    final chosen = _strand == 0 ? a : b;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Little is left on a phone on its side, or with large text.
        final scaler = MediaQuery.textScalerOf(context);
        final hasRoom = constraints.maxHeight > 140 + scaler.scale(60);
        final hasHint = constraints.maxHeight > 140 + scaler.scale(120);
        return Column(
          children: [
            if (_restriction == null && hasRoom)
              DropdownButton<ThreadBrand>(
                value: _blendBrand,
                isExpanded: true,
                items: [
                  for (final brand in ThreadBrand.values)
                    DropdownMenuItem(
                      value: brand,
                      child: Text(texts.brandThreads(brand.label)),
                    ),
                ],
                onChanged: (brand) {
                  _blendBrand = brand!;
                  _setBlend(_firstBlend());
                },
              ),
            Row(
              spacing: 8,
              children: [
                for (final (i, thread) in [a, b].indexed)
                  Expanded(child: _strandButton(i, thread)),
              ],
            ),
            if (hasHint)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  texts.blendHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Expanded(
              child: _threads(
                [_blendThreads],
                hasSearch: hasRoom,
                selected: StitchColor(chosen.color, chosen.brand),
                onSelect: (color) => _setBlend(
                  _strand == 0 ? (color.thread!, b) : (a, color.thread!),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _strandButton(int strand, Thread thread) => ChoiceChip(
    showCheckmark: false,
    tooltip: strand == 0 ? texts.firstThread : texts.secondThread,
    avatar: ColorSwatchBox(thread.color, size: 20),
    label: SizedBox(
      width: double.infinity,
      child: Text(thread.code, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
    selected: _strand == strand,
    onSelected: (_) => setState(() => _strand = strand),
  );

  Widget _threads(
    List<ThreadList> lists, {
    bool hasSearch = true,
    StitchColor? selected,
    void Function(StitchColor color)? onSelect,
  }) {
    final colors = [
      for (final thread in lists.expand((list) => list.search(_search)))
        StitchColor(thread.color, thread.brand),
    ];
    final grid = _grid(
      _byNumber ? colors : _byLikeness(colors),
      selected: selected,
      onSelect: onSelect,
    );
    if (!hasSearch) return grid;
    return Column(
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                key: ValueKey(_source),
                decoration: InputDecoration(
                  labelText: texts.numberOrName,
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (text) => setState(() => _search = text),
              ),
            ),
            // Large text would leave no room to search on a phone.
            if (MediaQuery.widthOf(context) <
                MediaQuery.textScalerOf(context).scale(300))
              IconButton.outlined(
                icon: const Icon(Icons.tag),
                tooltip: texts.byNumber,
                isSelected: _byNumber,
                onPressed: () => setState(() => _byNumber = !_byNumber),
              )
            else
              FilterChip(
                label: Text(texts.byNumber),
                selected: _byNumber,
                onSelected: (value) => setState(() => _byNumber = value),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(child: grid),
      ],
    );
  }

  Widget _grid(
    List<StitchColor> colors, {
    StitchColor? selected,
    void Function(StitchColor color)? onSelect,
  }) {
    final chosen = selected ?? _selected, select = onSelect ?? _select;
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
        final selected = color.color == chosen.color;
        return Tooltip(
          message: describeColor(color),
          child: Semantics(
            button: true,
            selected: selected,
            label: describeColor(color),
            excludeSemantics: true,
            onTap: () => select(color),
            child: InkWell(
              onTap: () => select(color),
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
                      threadsOfBlend(color)
                              ?.map((thread) => thread.code)
                              .join('+') ??
                          color.thread?.code ??
                          hexOf(color.color),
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
