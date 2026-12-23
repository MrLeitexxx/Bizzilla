import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show maxSquareSize;

import '../project/session.dart';
import '../project/stitched_size.dart';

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
  late bool _custom = !_fabric.unit.counts.contains(_fabric.count);
  late final _count = TextEditingController(text: formatNumber(_fabric.count));
  final _width = TextEditingController();
  final _height = TextEditingController();
  bool _countIsValid = true;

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
    _count.dispose();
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

  void _setFabric(Fabric fabric) => setState(() {
    _fabric = fabric;
    _countIsValid = true;
    _showLengths();
  });

  void _setUnit(LengthUnit unit) {
    if (unit == _fabric.unit) return;
    _custom = false;
    _setFabric(Fabric(unit, unit.usualCount));
  }

  void _setCustomCount(String text) {
    final count = _parse(text);
    if (count == null || count <= 0 || count > Fabric.maxCount) {
      setState(() => _countIsValid = false);
    } else {
      _setFabric(Fabric(_fabric.unit, count));
    }
  }

  void _setLength(TextEditingController field, int pixels) {
    final length = _parse(field.text);
    if (length == null || length <= 0) return;
    setState(() {
      _squareSize = _fabric.squareSizeFor(length, pixels);
      _showLengths(except: field);
    });
  }

  /// Many countries write a comma for the decimal point.
  double? _parse(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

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
    final unit = _fabric.unit;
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
            SegmentedButton<LengthUnit>(
              segments: const [
                ButtonSegment(value: LengthUnit.cm, label: Text('cm')),
                ButtonSegment(value: LengthUnit.inch, label: Text('Inches')),
              ],
              selected: {unit},
              onSelectionChanged: (selected) => _setUnit(selected.single),
            ),
            DropdownButtonFormField<double?>(
              // A new unit has other fabrics.
              key: ValueKey(unit),
              initialValue: _custom ? null : _fabric.count,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Fabric'),
              items: [
                for (final count in unit.counts)
                  DropdownMenuItem(
                    value: count,
                    child: Text(
                      '${formatNumber(count)} stitches per ${unit.name}',
                    ),
                  ),
                const DropdownMenuItem(child: Text('Other…')),
              ],
              onChanged: (count) {
                _custom = count == null;
                _setFabric(Fabric(unit, count ?? _fabric.count));
                _count.text = formatNumber(_fabric.count);
              },
            ),
            if (_custom)
              TextField(
                controller: _count,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Stitches per ${unit.name}',
                  errorText: _countIsValid
                      ? null
                      : 'Enter a number up to '
                            '${formatNumber(Fabric.maxCount)}',
                ),
                onChanged: _setCustomCount,
              ),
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
          onPressed: _countIsValid ? _accept : null,
          child: const Text('Use this size'),
        ),
      ],
    );
  }
}
