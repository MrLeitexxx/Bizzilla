import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';

enum HelpTopic {
  start,
  colors,
  compare,
  edit,
  pattern,
  saving,
  cstitch,
  threads,
  keys;

  String get title => switch (this) {
    start => texts.helpStart,
    colors => '1. ${texts.stageColors}',
    compare => '2. ${texts.stageCompare}',
    edit => '3. ${texts.stageEdit}',
    pattern => '4. ${texts.stagePattern}',
    saving => texts.helpSaving,
    cstitch => texts.helpCstitch,
    threads => texts.helpThreads,
    keys => texts.helpKeys,
  };

  String get text => switch (this) {
    start => texts.helpStartText,
    colors => texts.helpColorsText,
    compare => texts.helpCompareText,
    edit => texts.helpEditText,
    pattern => texts.helpPatternText,
    saving => texts.helpSavingText,
    cstitch => texts.helpCstitchText,
    threads => texts.helpThreadsText,
    keys => '',
  };
}

List<(String, String)> get _keys => [
  ('F1', texts.help),
  ('Ctrl+N', texts.keyNew),
  ('Ctrl+${texts.shift}+N', texts.blankCanvas),
  ('Ctrl+O', texts.keyOpen),
  ('Ctrl+1 – 4', texts.keyStages),
  ('Ctrl+${texts.enter}', texts.keyNext),
  ('Ctrl+S', texts.save),
  ('Ctrl+${texts.shift}+S', texts.saveAs),
  ('Ctrl+I', texts.information),
  ('Ctrl+Z', texts.undo),
  ('Ctrl+Y', texts.redo),
  (texts.wheel, texts.keyWheel),
  ('Ctrl++ / Ctrl+-', texts.keyZoom),
  ('Ctrl+0', texts.showAll),
  ('Ctrl+8', texts.zoomWidth),
  ('Ctrl+9', texts.zoomHeight),
  ('${texts.shift}+${texts.arrows}', texts.keyVersions),
  ('1 – 6', texts.keyTools),
  ('Ctrl+A', texts.selectAll),
  ('Ctrl+C', texts.copy),
  ('Ctrl+X', texts.cut),
  ('Ctrl+V', texts.paste),
  (texts.deleteKey, texts.clearArea),
  (texts.arrows, texts.keyMovePiece),
  ('E', texts.eraser),
  (texts.shift, texts.keyEven),
  ('G', texts.showGrid),
  ('H', texts.highlightColor),
  (texts.escape, texts.keyEscape),
];

/// Opens the help at [topic]. The other topics are listed below it.
Future<void> showHelp(BuildContext context, HelpTopic topic) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => HelpScreen(topic)),
);

class HelpScreen extends StatelessWidget {
  const HelpScreen(this.topic, {super.key});

  final HelpTopic topic;

  @override
  Widget build(BuildContext context) {
    // Another language needs other texts.
    Localizations.localeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(texts.help)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final topic in [
                  this.topic,
                  ...HelpTopic.values.where((other) => other != this.topic),
                ])
                  ExpansionTile(
                    key: PageStorageKey(topic),
                    title: Text(topic.title),
                    initiallyExpanded: topic == this.topic,
                    shape: const Border(),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    children: topic == HelpTopic.keys
                        ? [
                            for (final (keys, action) in _keys)
                              _key(keys, action),
                          ]
                        : [Text(topic.text)],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _key(String keys, String action) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              keys,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(flex: 3, child: Text(action)),
        ],
      ),
    ),
  );
}
