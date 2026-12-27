import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/files.dart';
import '../project/my_threads.dart';
import '../project/storage.dart';
import '../widgets/color_names.dart';
import '../widgets/dialogs.dart';

/// Lets the user say which threads they have, starting with those of [brand].
Future<void> showMyThreads(
  BuildContext context,
  Storage storage, [
  ThreadBrand? brand,
]) => Navigator.push(
  context,
  MaterialPageRoute<void>(
    builder: (_) => MyThreadsScreen(
      storage.myThreads,
      brand:
          brand ??
          ThreadBrand.values.where(storage.myThreads.hasAny).firstOrNull ??
          ThreadBrand.dmc,
    ),
  ),
);

enum _MenuItem { save, open, addAll, clear }

class MyThreadsScreen extends StatefulWidget {
  const MyThreadsScreen(this.threads, {super.key, required this.brand});

  final MyThreads threads;
  final ThreadBrand brand;

  @override
  State<MyThreadsScreen> createState() => _MyThreadsScreenState();
}

class _MyThreadsScreenState extends State<MyThreadsScreen> {
  late ThreadBrand _brand = widget.brand;
  String _search = '';
  bool _onlyMine = false;

  /// Stays the same while the user ticks threads, so that none disappears.
  late List<Thread> _shown = _find();

  MyThreads get _mine => widget.threads;

  List<Thread> _find() => [
    for (final thread in ThreadList.of(_brand).search(_search))
      if (!_onlyMine || _mine.has(_brand, thread.code)) thread,
  ];

  void _show(void Function() change) => setState(() {
    change();
    _shown = _find();
  });

  Future<void> _choose(_MenuItem item) async {
    switch (item) {
      case _MenuItem.save:
        await reportSaving(context, () async {
          final uri = await FilePicker.saveFile(
            fileName: '${fileNameFor(texts.myThreads)}.csv',
            bytes: utf8.encode(_mine.toCsv()),
            windowsOptions: const WindowsOptions(saveExtensions: ['csv']),
          );
          return uri != null;
        });
      case _MenuItem.open:
        await _open();
      case _MenuItem.addAll:
        _mine.addAll(_brand);
        _show(() {});
      case _MenuItem.clear:
        final clear = await confirm(
          context,
          title: texts.clearThreadsQuestion(_brand.label),
          message: texts.clearThreadsMessage,
          action: texts.clear,
        );
        if (!clear || !mounted) return;
        _mine.clear(_brand);
        _show(() {});
    }
  }

  Future<void> _open() async {
    final (stock, unknown) = await pickThreads(context) ?? (null, 0);
    if (stock == null || !mounted) return;
    var replace = false;
    if (!_mine.isEmpty) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(texts.openThreads),
          content: Text(texts.addOrReplace),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(texts.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(texts.replaceMine),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(texts.addToMine),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      replace = choice;
    }
    _mine.take(stock, replace: replace);
    _show(() {
      if (!_mine.hasAny(_brand)) _brand = stock.keys.first;
    });
    final count = stock.values.fold(0, (sum, codes) => sum + codes.length);
    showNotice(
      ScaffoldMessenger.of(context),
      [
        texts.threadsRead(count),
        if (unknown > 0) texts.threadsUnknown(unknown),
      ].join(' '),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _mine,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(texts.myThreads),
        actions: [
          PopupMenuButton<_MenuItem>(
            tooltip: texts.more,
            onSelected: _choose,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _MenuItem.save,
                enabled: !_mine.isEmpty,
                child: Text(texts.saveThreads),
              ),
              PopupMenuItem(
                value: _MenuItem.open,
                child: Text(texts.openThreads),
              ),
              PopupMenuItem(
                value: _MenuItem.addAll,
                child: Text(texts.haveAll(_brand.label)),
              ),
              PopupMenuItem(
                value: _MenuItem.clear,
                enabled: _mine.hasAny(_brand),
                child: Text(texts.clearThreads(_brand.label)),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: CustomScrollView(
              slivers: [
                // Scrolls away, which leaves room for the list on a phone.
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: _choices(),
                  ),
                ),
                if (_shown.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        texts.nothingFound,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                SliverList.builder(
                  itemCount: _shown.length,
                  itemBuilder: (_, i) => _row(_shown[i]),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _choices() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(texts.myThreadsHint),
      DropdownButtonFormField<ThreadBrand>(
        initialValue: _brand,
        // Opening a file can change it too.
        key: ValueKey(_brand),
        isExpanded: true,
        decoration: InputDecoration(labelText: texts.brand),
        items: [
          for (final brand in ThreadBrand.values)
            DropdownMenuItem(
              value: brand,
              child: Text(
                '${brand.label} (${_mine.listOf(brand).threads.length} / '
                '${ThreadList.of(brand).threads.length})',
              ),
            ),
        ],
        onChanged: (brand) => _show(() => _brand = brand!),
      ),
      TextField(
        decoration: InputDecoration(
          labelText: texts.numberOrName,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: (text) => _show(() => _search = text),
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilterChip(
          label: Text(texts.onlyThoseIHave),
          selected: _onlyMine,
          onSelected: (value) => _show(() => _onlyMine = value),
        ),
      ),
    ],
  );

  Widget _row(Thread thread) {
    final Thread(:brand, :code, :name, :color) = thread;
    final has = _mine.has(brand, code);
    final skeins = _mine.skeinsOf(brand, code);
    final label = code == name ? code : '$code $name'.trimRight();
    return Row(
      children: [
        Expanded(
          child: CheckboxListTile(
            contentPadding: const EdgeInsetsDirectional.only(start: 4),
            controlAffinity: ListTileControlAffinity.leading,
            value: has,
            title: Row(
              spacing: 8,
              children: [
                ColorSwatchBox(color),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            onChanged: (value) =>
                value! ? _mine.add(brand, code) : _mine.remove(brand, code),
          ),
        ),
        // Keeps its room, so that the names stay where they are.
        Visibility.maintain(
          visible: has,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                tooltip: texts.oneLess(label),
                onPressed: has && skeins > 0
                    ? () => _mine.add(brand, code, skeins - 1)
                    : null,
              ),
              SizedBox(
                width: MediaQuery.textScalerOf(context).scale(26),
                child: Text(
                  skeins == 0 ? '–' : '$skeins',
                  textAlign: TextAlign.center,
                  semanticsLabel: skeins == 0
                      ? texts.skeinsUnknown
                      : texts.youHaveSkeins(skeins),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: texts.oneMore(label),
                onPressed: has && skeins < MyThreads.maxSkeins
                    ? () => _mine.add(brand, code, skeins + 1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Asks for a file with a list of threads. Returns null if the user cancels
/// or it has none.
Future<(ThreadStock, int unknown)?> pickThreads(BuildContext context) =>
    guard(context, texts.notThreads, () async {
      // Android knows this type by several names.
      final file = await (Platform.isAndroid
          ? FilePicker.pickFile()
          : FilePicker.pickFile(
              type: FileType.custom,
              allowedExtensions: const ['csv', 'txt'],
            ));
      if (file == null) return null;
      if ((await file.length() ?? 0) > 1 << 20) {
        throw const FormatException('Too long');
      }
      final bytes = await file.readAsBytes();
      return MyThreads.fromCsv(utf8.decode(bytes, allowMalformed: true));
    });
