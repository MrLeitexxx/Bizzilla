import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../export/pdf_options.dart';
import '../project/session.dart';
import '../project/stitched_size.dart' show formatNumber;

/// Asks how the PDF should look. Returns null if the user cancels.
Future<PdfOptions?> choosePdfOptions(
  BuildContext context,
  ProjectSession session,
  Chart chart,
  int colorCount,
) => showDialog(
  context: context,
  builder: (_) => _PdfDialog(session, chart, colorCount),
);

List<(String, String)> get _licences => [
  (texts.allRights, texts.allRightsText),
  (texts.personalUse, texts.personalUseText),
  ('CC BY 4.0', _by),
  (
    'CC BY-SA 4.0',
    'Licensed under Creative Commons Attribution-ShareAlike 4.0.\n'
        'https://creativecommons.org/licenses/by-sa/4.0/',
  ),
  (
    'CC BY-NC 4.0',
    'Licensed under Creative Commons Attribution-NonCommercial 4.0.\n'
        'https://creativecommons.org/licenses/by-nc/4.0/',
  ),
  (
    'CC BY-NC-SA 4.0',
    'Licensed under Creative Commons Attribution-NonCommercial-ShareAlike '
        '4.0.\nhttps://creativecommons.org/licenses/by-nc-sa/4.0/',
  ),
  (
    'CC BY-ND 4.0',
    'Licensed under Creative Commons Attribution-NoDerivatives 4.0.\n'
        'https://creativecommons.org/licenses/by-nd/4.0/',
  ),
  (
    'CC BY-NC-ND 4.0',
    'Licensed under Creative Commons Attribution-NonCommercial-NoDerivatives '
        '4.0.\nhttps://creativecommons.org/licenses/by-nc-nd/4.0/',
  ),
  (
    texts.noRights,
    'Dedicated to the public domain under Creative Commons CC0 1.0.\n'
        'https://creativecommons.org/publicdomain/zero/1.0/',
  ),
];
const _by =
    'Licensed under Creative Commons Attribution 4.0.\n'
    'https://creativecommons.org/licenses/by/4.0/';

class _PdfDialog extends StatefulWidget {
  const _PdfDialog(this.session, this.chart, this.colorCount);

  final ProjectSession session;
  final Chart chart;
  final int colorCount;

  @override
  State<_PdfDialog> createState() => _PdfDialogState();
}

class _PdfDialogState extends State<_PdfDialog> {
  late PdfOptions _options = PdfOptions.load(
    widget.session.storage,
    title: widget.session.project.title,
  );
  late final _title = TextEditingController(text: _options.title);
  late final _patternBy = TextEditingController(text: _options.patternBy);
  final _photoBy = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
    for (final field in [_title, _patternBy, _photoBy, _notes]) {
      field.dispose();
    }
    super.dispose();
  }

  void _set(PdfOptions options) => setState(() => _options = options);

  void _accept() {
    final title = _title.text.trim();
    final options = _options.copyWith(
      title: title.isEmpty ? widget.session.project.title : title,
      patternBy: _patternBy.text.trim(),
      photoBy: _photoBy.text.trim(),
      notes: _notes.text.trim(),
    )..save(widget.session.storage);
    Navigator.pop(context, options);
  }

  Widget _choice<T extends Enum>(
    String label,
    List<T> values,
    T value,
    String Function(T) describe,
    void Function(T) onChanged,
  ) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final value in values)
        DropdownMenuItem(value: value, child: Text(describe(value))),
    ],
    onChanged: (value) => onChanged(value!),
  );

  Widget _number(
    String label,
    int value,
    int min,
    int max,
    int step,
    void Function(int) onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Slider(
        value: value.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        label: '$value',
        onChanged: (value) => onChanged(value.round()),
      ),
    ],
  );

  /// What may keep apps from reading the file.
  List<String> _warnings(PdfLayout layout) => [
    if (layout.columnsPerPage >= 100) texts.warnWide,
    if (layout.landscape) texts.warnLandscape,
    if (widget.chart.width > 999 || widget.chart.height > 999) texts.warnLarge,
  ];

  @override
  Widget build(BuildContext context) {
    final layout = PdfLayout(
      _options,
      widget.chart.width,
      widget.chart.height,
      widget.colorCount,
      lineColorCount: widget.chart.backstitches.values.toSet().length,
      ornamentCount: widget.chart.ornaments.values.toSet().length,
    );
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(texts.saveAsPdf),
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(texts.pdfIntro),
            TextField(
              controller: _title,
              decoration: InputDecoration(labelText: texts.title),
            ),
            TextField(
              controller: _patternBy,
              decoration: InputDecoration(labelText: texts.patternByLabel),
            ),
            if (!widget.session.project.isBlank)
              TextField(
                controller: _photoBy,
                decoration: InputDecoration(labelText: texts.photoByLabel),
              ),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: texts.licenceOrNotes,
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.playlist_add),
                  tooltip: texts.insertLicence,
                  onSelected: (text) => _notes.text = text,
                  itemBuilder: (_) => [
                    for (final (name, text) in _licences)
                      PopupMenuItem(value: text, child: Text(name)),
                  ],
                ),
              ),
            ),
            _choice(
              texts.paper,
              PaperSize.values,
              _options.paper,
              (paper) => paper.label,
              (paper) => _set(_options.copyWith(paper: paper)),
            ),
            _choice(
              texts.direction,
              PageDirection.values,
              _options.direction,
              (direction) => direction.label,
              (direction) => _set(_options.copyWith(direction: direction)),
            ),
            _choice(
              texts.chart,
              ChartColoring.values,
              _options.coloring,
              (coloring) => coloring.label,
              (coloring) => _set(_options.copyWith(coloring: coloring)),
            ),
            const SizedBox(height: 4),
            _number(
              texts.acrossPage(
                layout.columnsPerPage,
                formatNumber(layout.squareInMillimetres),
              ),
              _options.across,
              PdfOptions.minAcross,
              PdfOptions.maxAcross,
              5,
              (value) => _set(_options.copyWith(across: value)),
            ),
            _number(
              texts.thickLines(_options.boldEvery),
              _options.boldEvery,
              PdfOptions.minBold,
              PdfOptions.maxBold,
              1,
              (value) => _set(_options.copyWith(boldEvery: value)),
            ),
            if (!widget.session.project.isBlank)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(texts.includePhoto),
                value: _options.includePhoto,
                onChanged: (value) =>
                    _set(_options.copyWith(includePhoto: value)),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(texts.includeMap),
              value: _options.includeMap,
              onChanged: (value) => _set(_options.copyWith(includeMap: value)),
            ),
            for (final warning in _warnings(layout))
              Row(
                spacing: 8,
                children: [
                  Icon(Icons.info_outline, color: theme.colorScheme.error),
                  Expanded(child: Text(warning)),
                ],
              ),
          ],
        ),
      ),
      actions: [
        Text(
          texts.pageCount(layout.pageCount),
          style: theme.textTheme.titleSmall,
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(texts.cancel),
        ),
        FilledButton(onPressed: _accept, child: Text(texts.saveMenu)),
      ],
    );
  }
}
