import 'package:bizzilla_format/bizzilla_format.dart' show Chart;
import 'package:material_ui/material_ui.dart';

import '../export/pdf_options.dart';
import '../project/session.dart';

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

const _licences = [
  ('All rights reserved', 'All rights reserved.'),
  (
    'Personal use only',
    'You may stitch this pattern for yourself or as a gift. '
        'Please don’t sell or share the pattern.',
  ),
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
    'CC0 1.0 (no rights reserved)',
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
    if (layout.columnsPerPage >= 100)
      'Pattern Keeper may not read pages with 100 or more stitches across.',
    if (layout.landscape) 'Pattern Keeper works best with portrait pages.',
    if (widget.chart.width > 999 || widget.chart.height > 999)
      'Some apps can’t read patterns with more than 999 stitches on a side.',
  ];

  @override
  Widget build(BuildContext context) {
    final layout = PdfLayout(
      _options,
      widget.chart.width,
      widget.chart.height,
      widget.colorCount,
    );
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Save as PDF'),
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const Text(
              'For printing, and for apps that follow your progress, such as '
              'Pattern Keeper.',
            ),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: _patternBy,
              decoration: const InputDecoration(labelText: 'Pattern by'),
            ),
            TextField(
              controller: _photoBy,
              decoration: const InputDecoration(labelText: 'Photo by'),
            ),
            TextField(
              controller: _notes,
              minLines: 1,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: 'Licence or notes',
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.playlist_add),
                  tooltip: 'Insert a licence',
                  onSelected: (text) => _notes.text = text,
                  itemBuilder: (_) => [
                    for (final (name, text) in _licences)
                      PopupMenuItem(value: text, child: Text(name)),
                  ],
                ),
              ),
            ),
            _choice(
              'Paper',
              PaperSize.values,
              _options.paper,
              (paper) => paper.label,
              (paper) => _set(_options.copyWith(paper: paper)),
            ),
            _choice(
              'Direction',
              PageDirection.values,
              _options.direction,
              (direction) => direction.label,
              (direction) => _set(_options.copyWith(direction: direction)),
            ),
            _choice(
              'Chart',
              ChartColoring.values,
              _options.coloring,
              (coloring) => coloring.label,
              (coloring) => _set(_options.copyWith(coloring: coloring)),
            ),
            const SizedBox(height: 4),
            _number(
              'Stitches across a page: ${layout.columnsPerPage} '
              '(symbols of ${layout.squareInMillimetres.toStringAsFixed(1)} '
              'mm)',
              _options.across,
              PdfOptions.minAcross,
              PdfOptions.maxAcross,
              5,
              (value) => _set(_options.copyWith(across: value)),
            ),
            _number(
              'Thick line after every ${_options.boldEvery} stitches',
              _options.boldEvery,
              PdfOptions.minBold,
              PdfOptions.maxBold,
              1,
              (value) => _set(_options.copyWith(boldEvery: value)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include the photo'),
              value: _options.includePhoto,
              onChanged: (value) =>
                  _set(_options.copyWith(includePhoto: value)),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include a map of the pages'),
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
        Text('${layout.pageCount} pages', style: theme.textTheme.titleSmall),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _accept, child: const Text('Save…')),
      ],
    );
  }
}
