import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

/// The name in `pubspec.yaml` of the font with all symbols.
const symbolFont = 'Bizzilla Symbols';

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
      semanticsLabel: 'Symbol',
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
