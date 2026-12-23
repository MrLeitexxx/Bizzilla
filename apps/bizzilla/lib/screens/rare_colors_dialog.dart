import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../widgets/color_names.dart';

/// Suggests replacements for colours that are hardly used. Returns the ones
/// the user agrees with, or null if they cancel.
Future<Map<StitchColor, StitchColor>?> showRareColors(
  BuildContext context,
  StitchPattern pattern,
) => showDialog(context: context, builder: (_) => _RareColorsDialog(pattern));

class _RareColorsDialog extends StatefulWidget {
  const _RareColorsDialog(this.pattern);

  final StitchPattern pattern;

  @override
  State<_RareColorsDialog> createState() => _RareColorsDialogState();
}

class _RareColorsDialogState extends State<_RareColorsDialog> {
  int _threshold = 5;
  late List<RareColor> _rare = findRareColors(widget.pattern, _threshold);

  /// The colours to keep after all.
  final _kept = <StitchColor>{};

  void _setThreshold(int value) => setState(() {
    _threshold = value;
    _rare = findRareColors(widget.pattern, value);
  });

  @override
  Widget build(BuildContext context) {
    final chosen = {
      for (final (:color, count: _, :replacement) in _rare)
        if (!_kept.contains(color)) color: replacement,
    };
    return AlertDialog(
      title: const Text('Replace rare colours'),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Colours with $_threshold or fewer stitches'),
            Slider(
              value: _threshold.toDouble(),
              min: 1,
              max: 100,
              divisions: 99,
              label: '$_threshold',
              onChanged: (value) => _setThreshold(value.round()),
            ),
            if (_rare.isNotEmpty)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                tristate: true,
                value: chosen.length == _rare.length
                    ? true
                    : chosen.isEmpty
                    ? false
                    : null,
                title: Text('Replace ${chosen.length} of ${_rare.length}'),
                onChanged: (_) => setState(() {
                  if (chosen.length == _rare.length) {
                    _kept.addAll(chosen.keys);
                  } else {
                    _kept.clear();
                  }
                }),
              ),
            const Divider(height: 1),
            Expanded(
              child: _rare.isEmpty
                  ? const Center(child: Text('There is nothing to replace.'))
                  : ListView.builder(
                      itemCount: _rare.length,
                      itemBuilder: (_, i) => _row(_rare[i]),
                    ),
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
          onPressed: chosen.isEmpty
              ? null
              : () => Navigator.pop(context, chosen),
          child: const Text('Replace'),
        ),
      ],
    );
  }

  Widget _row(RareColor rare) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    controlAffinity: ListTileControlAffinity.leading,
    value: !_kept.contains(rare.color),
    secondary: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ColorSwatchBox(rare.color.color),
        const Icon(Icons.arrow_forward, size: 16),
        ColorSwatchBox(rare.replacement.color),
      ],
    ),
    title: Text(describeColor(rare.color)),
    subtitle: Text(
      '${stitchCount(rare.count)}, becomes ${describeColor(rare.replacement)}',
    ),
    onChanged: (replace) => setState(
      () => replace! ? _kept.remove(rare.color) : _kept.add(rare.color),
    ),
  );
}

String stitchCount(int count) => count == 1 ? '1 stitch' : '$count stitches';
