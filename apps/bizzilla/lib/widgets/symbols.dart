import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';

/// The name in `pubspec.yaml` of the font with all symbols.
const symbolFont = 'Bizzilla Symbols';

/// For people who can't see it. Screen readers know most characters by name.
String describeSymbol(StitchSymbol symbol) {
  // IDs are the character's number in Unicode, and what is around it.
  final [number, ...around] = symbol.id.split('-');
  final code = int.tryParse(number, radix: 16);
  final name = code == null ? number : String.fromCharCode(code);
  return switch (around.firstOrNull) {
    'ring' => texts.symbolRing(name),
    'corners' => texts.symbolCorners(name),
    'disc' => texts.symbolDisc(name),
    _ => texts.symbolNamed(name),
  };
}

/// One symbol, as it looks on paper.
class SymbolBox extends StatelessWidget {
  const SymbolBox(this.symbol, {super.key, this.size = 28});

  final StitchSymbol symbol;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
    child: Text(
      symbol.character,
      semanticsLabel: describeSymbol(symbol),
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: symbolFont,
        fontSize: size * 0.75,
        height: 1,
        color: Colors.black,
      ),
    ),
  );
}
