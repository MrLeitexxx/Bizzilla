import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show maxSquareSize;

import '../project/session.dart';
import '../project/stitched_size.dart';
import '../widgets/fabric_picker.dart';

/// Works out the square size for the fabric and finished size that the user
/// wants. Returns null if they cancel.
Future<int?> showSizeCalculator(BuildContext context, ProjectSession session) =>
    showDialog<int>(context: context, builder: (_) => _SizeCalculator(session));

class _SizeCalculator extends StatefulWidget {
  const _SizeCalculator(this.session);

  final ProjectSession session;

  @override
  State<_SizeCalculator> createState() => _SizeCalculatorState();
}

class _SizeCalculatorState extends State<_SizeCalculator> {
  late Fabric _fabric = Fabric.load(widget.session.storage);
  late int _squareSize = widget.session.squareSize;
  final _width = TextEditingController();
  final _height = TextEditingController();
  bool _fabricIsValid = true;

  int get _photoWidth => widget.session.photo.width;
  int get _photoHeight => widget.session.photo.height;
  StitchedSize get _size =>
      StitchedSize.of(_photoWidth, _photoHeight, _squareSize);

  @override
  void initState() {
    super.initState();
    _showLengths();
  }

  @override
  void dispose() {
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  /// Fills in the finished size, except in the field that is being typed in.
  void _showLengths({TextEditingController? except}) {
    for (final (field, stitches) in [
      (_width, _size.width),
      (_height, _size.height),
    ]) {
      if (field != except) {
        field.text = formatNumber(_fabric.lengthOf(stitches));
      }
    }
  }

  void _setFabric(Fabric? fabric) => setState(() {
    _fabricIsValid = fabric != null;
    if (fabric == null) return;
    _fabric = fabric;
    _showLengths();
  });

  void _setLength(TextEditingController field, int pixels) {
    final length = parseNumber(field.text);
    if (length == null || length <= 0) return;
    setState(() {
      _squareSize = _fabric.squareSizeFor(length, pixels);
      _showLengths(except: field);
    });
  }

  void _accept() {
    unawaited(_fabric.save(widget.session.storage));
    Navigator.pop(context, _squareSize);
  }

  Widget _lengthField(TextEditingController field, String label, int pixels) =>
      Expanded(
        child: TextField(
          controller: field,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: label,
            suffixText: _fabric.unit.symbol,
          ),
          onChanged: (_) => _setLength(field, pixels),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Size calculator'),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            FabricPicker(_fabric, onChanged: _setFabric),
            Row(
              spacing: 12,
              children: [
                _lengthField(_width, 'Width', _photoWidth),
                _lengthField(_height, 'Height', _photoHeight),
              ],
            ),
            Slider(
              value: _squareSize.toDouble(),
              min: 1,
              max: maxSquareSize.toDouble(),
              divisions: maxSquareSize - 1,
              label: '$_squareSize px',
              semanticFormatterCallback: (value) =>
                  '${value.round()} pixels per stitch',
              onChanged: (value) => setState(() {
                _squareSize = value.round();
                _showLengths();
              }),
            ),
            Text(
              '$_squareSize px per stitch\n'
              '$_size stitches\n'
              '${_fabric.describe(_size)} when finished',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _fabricIsValid ? _accept : null,
          child: const Text('Use this size'),
        ),
      ],
    );
  }
}
