import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb;

import '../l10n/texts.dart';
import 'color_names.dart';

/// Sliders for hue, saturation and brightness, and a field for the number.
class FreeColor extends StatefulWidget {
  const FreeColor(this.color, {super.key, required this.onChanged});

  final Rgb color;
  final void Function(Rgb color) onChanged;

  @override
  State<FreeColor> createState() => _FreeColorState();
}

class _FreeColorState extends State<FreeColor> {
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
