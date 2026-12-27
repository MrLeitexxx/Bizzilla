import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb;

import '../l10n/texts.dart';
import '../project/stitched_size.dart';
import 'fabric_color.dart';

/// Lets the user choose how many stitches fit on their fabric.
class FabricPicker extends StatefulWidget {
  const FabricPicker(this.initial, {super.key, required this.onChanged});

  final Fabric initial;

  /// Null means that what the user typed can't be used.
  final void Function(Fabric? fabric) onChanged;

  @override
  State<FabricPicker> createState() => _FabricPickerState();
}

class _FabricPickerState extends State<FabricPicker> {
  late Fabric _fabric = widget.initial;
  late bool _custom = !_fabric.unit.counts.contains(_fabric.count);
  late final _count = TextEditingController(text: formatNumber(_fabric.count));
  bool _isValid = true;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  void _set(Fabric fabric) {
    setState(() {
      _fabric = fabric;
      _isValid = true;
    });
    widget.onChanged(fabric);
  }

  void _setUnit(LengthUnit unit) {
    if (unit == _fabric.unit) return;
    _custom = false;
    _set(Fabric(unit, unit.usualCount));
  }

  void _setCustomCount(String text) {
    final count = parseNumber(text);
    if (count != null && count > 0 && count <= Fabric.maxCount) {
      return _set(Fabric(_fabric.unit, count));
    }
    setState(() => _isValid = false);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final unit = _fabric.unit;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SegmentedButton<LengthUnit>(
          segments: [
            ButtonSegment(value: LengthUnit.cm, label: Text('cm')),
            ButtonSegment(value: LengthUnit.inch, label: Text(texts.inches)),
          ],
          selected: {unit},
          onSelectionChanged: (selected) => _setUnit(selected.single),
        ),
        DropdownButtonFormField<double?>(
          // A new unit has other fabrics.
          key: ValueKey(unit),
          initialValue: _custom ? null : _fabric.count,
          isExpanded: true,
          decoration: InputDecoration(labelText: texts.fabric),
          items: [
            for (final count in unit.counts)
              DropdownMenuItem(
                value: count,
                child: Text(texts.stitchesPer(formatNumber(count), unit.label)),
              ),
            DropdownMenuItem(child: Text(texts.otherFabric)),
          ],
          onChanged: (count) {
            _custom = count == null;
            _set(Fabric(unit, count ?? _fabric.count));
            _count.text = formatNumber(_fabric.count);
          },
        ),
        if (_custom)
          TextField(
            controller: _count,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: texts.stitchesPerUnit(unit.label),
              errorText: _isValid
                  ? null
                  : texts.numberUpTo(formatNumber(Fabric.maxCount)),
            ),
            onChanged: _setCustomCount,
          ),
      ],
    );
  }
}

/// Asks for the fabric. Returns null if the user cancels.
Future<(Fabric, Rgb)?> chooseFabric(
  BuildContext context,
  Fabric current,
  Rgb currentColor,
) {
  Fabric? fabric = current;
  var color = currentColor;
  return showDialog<(Fabric, Rgb)>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(texts.fabric),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              FabricPicker(
                current,
                onChanged: (value) => setState(() => fabric = value),
              ),
              FabricColorField(
                color,
                onChanged: (value) => setState(() => color = value),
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
            onPressed: switch (fabric) {
              null => null,
              final fabric => () => Navigator.pop(context, (fabric, color)),
            },
            child: Text(texts.useThisFabric),
          ),
        ],
      ),
    ),
  );
}
