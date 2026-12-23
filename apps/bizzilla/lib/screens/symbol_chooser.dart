import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../export/threads_in_use.dart';
import '../project/pattern_tools.dart';
import '../widgets/color_names.dart';
import '../widgets/symbols.dart';

/// Lets the user choose another symbol for [thread].
Future<StitchSymbol?> chooseSymbol(
  BuildContext context,
  PatternTools tools,
  ChartThreadInUse thread,
) =>
    showDialog(context: context, builder: (_) => _SymbolChooser(tools, thread));

class _SymbolChooser extends StatefulWidget {
  const _SymbolChooser(this.tools, this.thread);

  final PatternTools tools;
  final ChartThreadInUse thread;

  @override
  State<_SymbolChooser> createState() => _SymbolChooserState();
}

class _SymbolChooserState extends State<_SymbolChooser> {
  bool _onlyFree = true;

  @override
  Widget build(BuildContext context) {
    final users = {
      for (final thread in widget.tools.threads)
        widget.tools.symbolOf(thread.cell): thread,
    };
    final symbols = [
      for (final symbol in StitchSymbol.all)
        if (!_onlyFree || !users.containsKey(symbol)) symbol,
    ];
    final current = widget.tools.symbolOf(widget.thread.cell);
    return AlertDialog(
      title: Row(
        spacing: 12,
        children: [
          SymbolBox(current),
          ColorSwatchBox(Rgb.fromValue(widget.thread.color)),
          Expanded(
            child: Text(
              '${widget.thread}',
              maxLines: 2,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        height: 420,
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Only unused symbols'),
              subtitle: _onlyFree
                  ? null
                  : const Text('A symbol that is in use changes places'),
              value: _onlyFree,
              onChanged: (value) => setState(() => _onlyFree = value),
            ),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 52,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: symbols.length,
                itemBuilder: (context, i) {
                  final symbol = symbols[i];
                  final user = users[symbol];
                  return Tooltip(
                    message: user == null ? 'Unused' : '$user',
                    child: InkWell(
                      onTap: () => Navigator.pop(context, symbol),
                      child: Center(
                        child: Badge(
                          isLabelVisible: user != null,
                          backgroundColor: user == null
                              ? null
                              : colorOnScreen(Rgb.fromValue(user.color)),
                          child: SymbolBox(symbol, size: 40),
                        ),
                      ),
                    ),
                  );
                },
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
      ],
    );
  }
}
