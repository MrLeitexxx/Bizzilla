import 'dart:async';

import 'package:bizzilla_format/bizzilla_format.dart' show TooLargeException;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../lettering/device_fonts.dart';
import '../lettering/font_letters.dart';
import '../project/stitched_size.dart';
import '../project/storage.dart';
import '../widgets/piece_preview.dart';
import 'font_chooser.dart';

/// Asks for text to stitch in [color]. Returns null if the user cancels.
Future<Piece?> chooseText(
  BuildContext context,
  Storage storage,
  StitchColor color, {
  Rgb fabric = const Rgb(255, 255, 255),
}) => showDialog(
  context: context,
  builder: (_) => _TextDialog(storage, color, fabric),
);

/// Where letters come from.
enum _Letters {
  stitches,
  backstitch,
  font;

  String get label => switch (this) {
    stitches => texts.lettersStitched,
    backstitch => texts.lettersBackstitch,
    font => texts.lettersFont,
  };
}

class _TextDialog extends StatefulWidget {
  const _TextDialog(this.storage, this.color, this.fabric);

  final Storage storage;
  final StitchColor color;
  final Rgb fabric;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  static const _setting = 'lettering';
  static const _minHeight = 5, _maxHeight = 100, _maxThickness = 4;

  final _text = TextEditingController();
  _Letters _letters = _Letters.stitches;

  /// How many squares each stitch or line of a letter becomes.
  int _scale = 1;

  // Only for a font.
  LoadedFont? _font;
  int _height = 15, _thickness = 0;

  Piece? _piece;
  bool _isTooLarge = false;

  /// How often the text was written, to know which result is the latest.
  int _writes = 0;

  @override
  void initState() {
    super.initState();
    final saved =
        widget.storage.get<Map<String, Object?>>(_setting) ?? const {};
    _letters =
        _Letters.values
            .where((letters) => letters.name == saved['letters'])
            .firstOrNull ??
        _letters;
    if (saved['scale'] case final int scale) _scale = scale.clamp(1, 6);
    if (saved['height'] case final int height) {
      _height = height.clamp(_minHeight, _maxHeight);
    }
    if (saved['thickness'] case final int thickness) {
      _thickness = thickness.clamp(-_maxThickness, _maxThickness);
    }
    if (_letters == _Letters.font) unawaited(_findFont());
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// The one that was used last, or else one that is on most devices.
  Future<void> _findFont() async {
    if (_font != null) return;
    final fonts = widget.storage.fonts;
    await fonts.load();
    final saved = widget.storage.get<Map<String, Object?>>(_setting)?['font'];
    for (final name in [saved, 'Georgia', 'Noto Serif', 'Roboto', null]) {
      final font = fonts.all!
          .where((font) => name == null || font.name == name)
          .firstOrNull;
      if (font == null) continue;
      final loaded = await DeviceFonts.open(font);
      if (loaded == null) continue;
      if (mounted) _change(() => _font = loaded);
      return;
    }
  }

  void _change(void Function() change) {
    setState(change);
    unawaited(_write());
  }

  Future<void> _write() async {
    final write = ++_writes;
    final (text, color, font) = (_text.text, widget.color, _font);
    Piece? piece;
    var isTooLarge = false;
    switch (_letters) {
      case _Letters.stitches:
        piece = writeText(text, color, scale: _scale);
      case _Letters.backstitch:
        piece = writeInBackstitch(text, color, scale: _scale);
      case _Letters.font when font != null:
        try {
          piece = await writeWithFont(
            text,
            font,
            color,
            height: _height,
            thickness: _thickness,
          );
        } on TooLargeException {
          isTooLarge = true;
        }
      case _Letters.font:
        break;
    }
    if (!mounted || write != _writes) return;
    setState(() {
      _piece = piece;
      _isTooLarge = isTooLarge;
    });
  }

  Future<void> _chooseFont() async {
    final font = await chooseFont(
      context,
      widget.storage.fonts,
      current: _font,
      sample: _text.text,
    );
    if (font != null && mounted) _change(() => _font = font);
  }

  void _use(Piece piece) {
    unawaited(
      widget.storage.set(_setting, {
        'letters': _letters.name,
        'scale': _scale,
        'font': ?_font?.font.name,
        'height': _height,
        'thickness': _thickness,
      }),
    );
    Navigator.pop(context, piece);
  }

  /// What is wrong with the text, if anything.
  String? get _problem {
    final text = _text.text;
    if (_isTooLarge) return texts.textTooLarge;
    if (_letters != _Letters.font) {
      final missing = missingLetters(text);
      return missing.isEmpty ? null : texts.cantStitch(missing.join(' '));
    }
    final missing = _font?.file.missingFrom(text) ?? const {};
    return missing.isEmpty ? null : texts.notInFont(missing.join(' '));
  }

  @override
  Widget build(BuildContext context) {
    final piece = _piece;
    final problem = _problem;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(texts.addText),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: 200,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(labelText: texts.yourText),
              onChanged: (_) => _change(() {}),
            ),
            DropdownButtonFormField<_Letters>(
              initialValue: _letters,
              isExpanded: true,
              decoration: InputDecoration(labelText: texts.letters),
              items: [
                for (final letters in _Letters.values)
                  DropdownMenuItem(
                    value: letters,
                    child: Text(letters.label, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (letters) {
                _change(() => _letters = letters!);
                if (letters == _Letters.font) unawaited(_findFont());
              },
            ),
            if (_letters == _Letters.font)
              ..._fontChoices()
            else
              ..._sizeChoice(),
            if (problem != null)
              Text(problem, style: TextStyle(color: theme.colorScheme.error)),
            // Always there, so that nothing moves while the user types.
            SizedBox(
              height: 120,
              child: piece == null
                  ? null
                  : PiecePreview(piece, fabric: widget.fabric),
            ),
            Text(
              piece == null
                  ? ''
                  : texts.sizeInStitches(
                      '${StitchedSize(piece.width, piece.height)}',
                    ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: piece == null ? null : () => _use(piece),
          child: Text(texts.use),
        ),
      ],
    );
  }

  List<Widget> _sizeChoice() {
    // How tall capitals are.
    final height = _letters == _Letters.stitches ? 7 : 5;
    return _slider(
      _scale,
      min: 1,
      max: 6,
      label: (scale) => texts.letterSize(scale * height),
      onChanged: (scale) => _scale = scale,
    );
  }

  List<Widget> _fontChoices() => [
    OutlinedButton.icon(
      icon: const Icon(Icons.font_download_outlined),
      label: Text(
        _font?.font.name ?? texts.chooseFont,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onPressed: _chooseFont,
    ),
    ..._slider(
      _height,
      min: _minHeight,
      max: _maxHeight,
      label: texts.letterSize,
      onChanged: (height) => _height = height,
      less: texts.smaller,
      more: texts.larger,
    ),
    ..._slider(
      _thickness,
      min: -_maxThickness,
      max: _maxThickness,
      label: (thickness) =>
          texts.lineThickness(thickness > 0 ? '+$thickness' : '$thickness'),
      onChanged: (thickness) => _thickness = thickness,
    ),
  ];

  /// With [less] and [more], there are also buttons for one step, because a
  /// finger can't choose between so many values.
  List<Widget> _slider(
    int value, {
    required int min,
    required int max,
    required String Function(int value) label,
    required void Function(int value) onChanged,
    String? less,
    String? more,
  }) {
    void choose(int value) => _change(() => onChanged(value));
    final slider = Slider(
      value: value.toDouble(),
      min: min.toDouble(),
      max: max.toDouble(),
      divisions: max - min,
      semanticFormatterCallback: (value) => label(value.round()),
      onChanged: (chosen) {
        // It also tells about movements within one step.
        if (chosen.round() != value) choose(chosen.round());
      },
    );
    return [
      Text(label(value)),
      if (less == null)
        slider
      else
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              tooltip: less,
              onPressed: value > min ? () => choose(value - 1) : null,
            ),
            Expanded(child: slider),
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: more,
              onPressed: value < max ? () => choose(value + 1) : null,
            ),
          ],
        ),
    ];
  }
}
