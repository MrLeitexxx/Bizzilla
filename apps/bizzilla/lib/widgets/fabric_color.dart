import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb;

import '../l10n/texts.dart';
import 'color_names.dart';
import 'free_color.dart';

/// Fabrics that many shops sell. The colours are approximate.
Map<Rgb, String> get _usualColors => {
  const Rgb(255, 255, 255): texts.white,
  const Rgb(246, 238, 224): texts.antiqueWhite,
  const Rgb(255, 241, 204): texts.cream,
  const Rgb(217, 198, 165): texts.beige,
  const Rgb(243, 204, 211): texts.lightPink,
  const Rgb(185, 211, 232): texts.lightBlue,
  const Rgb(197, 218, 185): texts.lightGreen,
  const Rgb(184, 184, 184): texts.grey,
  const Rgb(166, 28, 46): texts.red,
  const Rgb(31, 77, 54): texts.darkGreen,
  const Rgb(30, 42, 74): texts.navy,
  const Rgb(20, 20, 20): texts.black,
};

/// A name for a usual colour, or else its number.
String describeFabricColor(Rgb color) => _usualColors[color] ?? hexOf(color);

/// Asks for the colour of the fabric. Returns null if the user cancels.
Future<Rgb?> chooseFabricColor(BuildContext context, Rgb current) =>
    showDialog(context: context, builder: (_) => _FabricColorDialog(current));

class _FabricColorDialog extends StatefulWidget {
  const _FabricColorDialog(this.current);

  final Rgb current;

  @override
  State<_FabricColorDialog> createState() => _FabricColorDialogState();
}

class _FabricColorDialogState extends State<_FabricColorDialog> {
  late Rgb _color = widget.current;
  late bool _free = !_usualColors.containsKey(_color);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(texts.fabricColor),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final MapEntry(key: color, value: name)
                    in _usualColors.entries)
                  IconButton(
                    tooltip: name,
                    isSelected: color == _color,
                    style: IconButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: BorderSide(
                        width: 2,
                        color: color == _color
                            ? scheme.primary
                            : Colors.transparent,
                      ),
                    ),
                    onPressed: () => setState(() {
                      _color = color;
                      _free = false;
                    }),
                    icon: ColorSwatchBox(color, size: 36),
                  ),
              ],
            ),
            if (_free)
              FreeColor(
                _color,
                onChanged: (color) => setState(() => _color = color),
              )
            else
              TextButton(
                onPressed: () => setState(() => _free = true),
                child: Text(texts.otherFabric),
              ),
            Row(
              spacing: 12,
              children: [
                ColorSwatchBox(_color, size: 32),
                Expanded(child: Text(describeFabricColor(_color))),
              ],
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
          onPressed: () => Navigator.pop(context, _color),
          child: Text(texts.use),
        ),
      ],
    );
  }
}

/// A line of a form that shows the colour of the fabric, and changes it.
class FabricColorField extends StatelessWidget {
  const FabricColorField(this.color, {super.key, required this.onChanged});

  final Rgb color;
  final void Function(Rgb color) onChanged;

  Future<void> _choose(BuildContext context) async {
    final chosen = await chooseFabricColor(context, color);
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(texts.fabricColor),
    subtitle: Text(describeFabricColor(color)),
    trailing: ColorSwatchBox(color, size: 36),
    onTap: () => _choose(context),
  );
}
