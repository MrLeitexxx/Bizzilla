import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../project/edit_tools.dart';

/// Turns the highlighting of one colour on and off.
class HighlightButton extends StatelessWidget {
  const HighlightButton(this.tools, {super.key});

  final EditTools tools;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.lightbulb_outline),
    selectedIcon: const Icon(Icons.lightbulb),
    isSelected: tools.highlighting,
    tooltip: texts.highlightColor,
    onPressed: () => tools.highlighting = !tools.highlighting,
  );
}

/// The same for a menu, where there is no room for the button.
PopupMenuItem<VoidCallback> highlightMenuItem(EditTools tools) =>
    CheckedPopupMenuItem(
      value: () => tools.highlighting = !tools.highlighting,
      checked: tools.highlighting,
      child: Text(texts.highlightColor),
    );
