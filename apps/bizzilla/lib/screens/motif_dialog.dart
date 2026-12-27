import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/color_names.dart';
import '../widgets/piece_preview.dart';
import 'color_chooser.dart';

/// Asks whether to use a motif once or as a border. Returns the stitches, and
/// where the middle of a border goes. Returns null if the user cancels.
///
/// [piece] gives the motif in a colour, which matters if it [usesColor].
Future<(Piece, Offset?)?> chooseMotifPlace(
  BuildContext context,
  ProjectSession session, {
  required String name,
  required Piece Function(StitchColor color) piece,
  bool usesColor = false,
  bool isBorder = false,
}) => showDialog(
  context: context,
  builder: (_) => _MotifDialog(session, name, piece, usesColor, isBorder),
);

class _MotifDialog extends StatefulWidget {
  const _MotifDialog(
    this.session,
    this.name,
    this.piece,
    this.usesColor,
    this.isBorder,
  );

  final ProjectSession session;
  final String name;
  final Piece Function(StitchColor color) piece;
  final bool usesColor, isBorder;

  @override
  State<_MotifDialog> createState() => _MotifDialogState();
}

class _MotifDialogState extends State<_MotifDialog> {
  late final _tools = widget.session.tools;

  /// What a border goes around.
  late final Rectangle<int> _area =
      _tools.area.area ??
      Rectangle(0, 0, _tools.pattern.width, _tools.pattern.height);

  late bool _around = widget.isBorder;

  // Borders join, and other motifs look best upright and with some room.
  late bool _turns = widget.isBorder, _corners = !widget.isBorder;
  late int _gap = widget.isBorder ? 0 : 2;
  int _margin = 0;

  /// Null if there is no room.
  late Piece? _piece = _make();

  Piece? _make() {
    final motif = widget.piece(_tools.color).recolored(_tools.restrict);
    return _around
        ? repeatAround(
            motif,
            _area.width - 2 * _margin,
            _area.height - 2 * _margin,
            gap: _gap,
            turns: _turns,
            corners: _corners,
          )
        : motif;
  }

  void _change(void Function() change) => setState(() {
    change();
    _piece = _make();
  });

  Future<void> _chooseColor() async {
    final color = await chooseColor(
      context,
      widget.session,
      title: texts.colorToUse,
      current: _tools.color,
    );
    if (color != null && mounted) _change(() => _tools.color = color);
  }

  @override
  Widget build(BuildContext context) {
    final piece = _piece;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.name),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            SizedBox(
              height: 160,
              child: piece == null
                  ? Center(
                      child: Text(
                        texts.noRoomForBorder,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    )
                  : PiecePreview(piece, fabric: _tools.fabricColor),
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
            if (widget.usesColor)
              OutlinedButton.icon(
                icon: ColorSwatchBox(_tools.color.color, size: 24),
                label: Text(
                  describeColor(_tools.color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: _chooseColor,
              ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final (value, label) in [
                  (false, texts.motifOnce),
                  (true, texts.motifAround),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _around == value,
                    onSelected: (_) => _change(() => _around = value),
                  ),
              ],
            ),
            if (_around) ..._borderChoices(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(
          onPressed: piece == null
              ? null
              : () => Navigator.pop(context, (
                  piece,
                  _around
                      ? Offset(
                          _area.left + _area.width / 2,
                          _area.top + _area.height / 2,
                        )
                      : null,
                )),
          child: Text(texts.use),
        ),
      ],
    );
  }

  List<Widget> _borderChoices() => [
    Text(
      _tools.area.area == null ? texts.aroundPattern : texts.aroundSelection,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    ),
    ..._slider(texts.motifGap, _gap, (value) => _gap = value),
    ..._slider(texts.borderMargin, _margin, (value) => _margin = value),
    _switch(texts.turnAlong, _turns, (value) => _turns = value),
    _switch(texts.inCorners, _corners, (value) => _corners = value),
  ];

  List<Widget> _slider(
    String Function(int count) label,
    int value,
    void Function(int value) change,
  ) => [
    Text(label(value)),
    Slider(
      value: value.toDouble(),
      max: 20,
      divisions: 20,
      label: '$value',
      semanticFormatterCallback: (value) => label(value.round()),
      onChanged: (value) {
        // It also tells about movements within one step.
        _change(() => change(value.round()));
      },
    ),
  ];

  Widget _switch(String label, bool value, void Function(bool value) change) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: value,
        onChanged: (value) => _change(() => change(value)),
      );
}
