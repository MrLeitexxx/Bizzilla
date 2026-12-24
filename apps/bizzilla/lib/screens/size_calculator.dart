import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/fabric_picker.dart';

/// Lets the user choose how large the finished work will be, in stitches or on
/// their fabric. Returns null if they cancel.
Future<StitchedSize?> showSizeCalculator(
  BuildContext context,
  ProjectSession session,
) => showDialog<StitchedSize>(
  context: context,
  builder: (_) => _SizeCalculator(session),
);

class _SizeCalculator extends StatefulWidget {
  const _SizeCalculator(this.session);

  final ProjectSession session;

  @override
  State<_SizeCalculator> createState() => _SizeCalculatorState();
}

class _SizeCalculatorState extends State<_SizeCalculator> {
  late Fabric _fabric = Fabric.load(widget.session.storage);
  late StitchedSize _size = widget.session.stitchedSize.isPossible
      ? widget.session.stitchedSize
      : StitchedSize.withWidth(_photoWidth, _photoHeight, _photoWidth);
  final _columns = TextEditingController();
  final _rows = TextEditingController();
  final _width = TextEditingController();
  final _height = TextEditingController();
  bool _fabricIsValid = true;

  /// Whether the user asked for more than the photo has.
  bool _isTooLarge = false;

  int get _photoWidth => widget.session.photo.width;
  int get _photoHeight => widget.session.photo.height;

  @override
  void initState() {
    super.initState();
    _showSize();
  }

  @override
  void dispose() {
    for (final field in [_columns, _rows, _width, _height]) {
      field.dispose();
    }
    super.dispose();
  }

  /// Fills in every field, except the one that is being typed in.
  void _showSize({TextEditingController? except}) {
    for (final (field, value) in [
      (_columns, '${_size.width}'),
      (_rows, '${_size.height}'),
      (_width, formatNumber(_fabric.lengthOf(_size.width))),
      (_height, formatNumber(_fabric.lengthOf(_size.height))),
    ]) {
      if (field != except) field.text = value;
    }
  }

  void _setFabric(Fabric? fabric) => setState(() {
    _fabricIsValid = fabric != null;
    if (fabric == null) return;
    _fabric = fabric;
    _showSize();
  });

  void _setStitches(
    TextEditingController field,
    int? stitches, {
    required bool isWidth,
  }) {
    if (stitches == null || stitches < 1) return;
    setState(() {
      _isTooLarge = stitches > (isWidth ? _photoWidth : _photoHeight);
      _size = isWidth
          ? StitchedSize.withWidth(_photoWidth, _photoHeight, stitches)
          : StitchedSize.withHeight(_photoWidth, _photoHeight, stitches);
      _showSize(except: field);
    });
  }

  void _setLength(TextEditingController field, {required bool isWidth}) {
    final length = parseNumber(field.text);
    if (length == null || length <= 0 || length > 1e6) return;
    _setStitches(field, _fabric.stitchesFor(length), isWidth: isWidth);
  }

  void _accept() {
    unawaited(_fabric.save(widget.session.storage));
    Navigator.pop(context, _size);
  }

  Widget _stitchField(
    TextEditingController field,
    String label, {
    required bool isWidth,
  }) => Expanded(
    child: TextField(
      controller: field,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(5),
      ],
      decoration: InputDecoration(labelText: label),
      onChanged: (text) =>
          _setStitches(field, int.tryParse(text), isWidth: isWidth),
    ),
  );

  Widget _lengthField(
    TextEditingController field,
    String label, {
    required bool isWidth,
  }) => Expanded(
    child: TextField(
      controller: field,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: _fabric.unit.symbol,
      ),
      onChanged: (_) => _setLength(field, isWidth: isWidth),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final problem = !_size.isPossible
        ? texts.tooManyStitches
        : _isTooLarge
        ? texts.largestSize('$_photoWidth × $_photoHeight')
        : null;
    return AlertDialog(
      title: Text(texts.sizeCalculator),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                _stitchField(_columns, texts.widthInStitches, isWidth: true),
                _stitchField(_rows, texts.heightInStitches, isWidth: false),
              ],
            ),
            FabricPicker(_fabric, onChanged: _setFabric),
            Row(
              spacing: 12,
              children: [
                _lengthField(_width, texts.width, isWidth: true),
                _lengthField(_height, texts.height, isWidth: false),
              ],
            ),
            if (problem != null)
              Text(
                problem,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Text(
              texts.sizeResult(
                '$_size',
                _fabric.describe(_size),
                formatNumber(_photoWidth / _size.width),
              ),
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
          onPressed: _fabricIsValid && _size.isPossible ? _accept : null,
          child: Text(texts.useThisSize),
        ),
      ],
    );
  }
}
