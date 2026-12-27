import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show Rgb;

import '../l10n/texts.dart';
import '../project/my_threads.dart';
import '../project/project.dart';
import '../project/session.dart';
import '../project/shopping_list.dart';
import '../widgets/color_names.dart';
import '../widgets/dialogs.dart';
import 'my_threads_screen.dart';

/// Shows which threads and beads a finished pattern needs, and which of them
/// the user has.
Future<void> showShoppingList(
  BuildContext context,
  ProjectSession session,
  FinishedPattern pattern,
) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => _ShoppingScreen(session, pattern)),
);

class _ShoppingScreen extends StatefulWidget {
  const _ShoppingScreen(this.session, this.pattern);

  final ProjectSession session;
  final FinishedPattern pattern;

  @override
  State<_ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<_ShoppingScreen> {
  late final _needs = needsOf(widget.pattern.chart);

  /// What was missing when the list opened. A thread stays where it is when
  /// the user ticks it.
  late Set<NeededThread> _toBuy = _missing();

  /// How many skeins there were of a thread before it was unticked.
  final _before = <NeededThread, int>{};

  MyThreads get _mine => widget.session.storage.myThreads;

  Set<NeededThread> _missing() => {
    for (final thread in _needs.$1)
      if (!thread.isIn(_mine)) thread,
  };

  void _tick(NeededThread thread, bool has) {
    final (brand, code) = (thread.brand!, thread.code);
    if (has) {
      final skeins = _before.remove(thread) ?? _mine.skeinsOf(brand, code);
      _mine.add(brand, code, skeins == 0 ? 0 : max(skeins, thread.skeins));
    } else {
      _before[thread] = _mine.skeinsOf(brand, code);
      _mine.remove(brand, code);
    }
  }

  Future<void> _editMine() async {
    await showMyThreads(context, widget.session.storage);
    if (mounted) setState(() => _toBuy = _missing());
  }

  Future<void> _copy() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: [
          widget.session.project.title,
          for (final thread in _needs.$1)
            if (thread.missingFrom(_mine) case final skeins when skeins > 0)
              '${thread.name}: ${texts.skeinCount(skeins)}',
          for (final beads in _needs.$2)
            '${beads.name}: ${texts.beadCount(beads.count)}',
        ].join('\n'),
      ),
    );
    showNotice(messenger, texts.copied);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _mine,
    builder: (context, _) {
      final (threads, beads) = _needs;
      final toBuy = [...threads.where(_toBuy.contains)];
      final others = [...threads.where((t) => !_toBuy.contains(t))];
      final missing = threads.any((thread) => !thread.isIn(_mine));
      return Scaffold(
        appBar: AppBar(
          title: Text(texts.shoppingList),
          actions: [
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: texts.copyList,
              onPressed: missing || beads.isNotEmpty
                  ? () => unawaited(_copy())
                  : null,
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(texts.shoppingHint),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.checklist),
                      label: Text(texts.myThreads),
                      onPressed: () => unawaited(_editMine()),
                    ),
                  ),
                  if (toBuy.isNotEmpty) ...[
                    _heading(texts.toBuy),
                    ...toBuy.map(_row),
                  ],
                  if (beads.isNotEmpty) ...[
                    _heading(texts.beads),
                    for (final (:name, :color, :count) in beads)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ColorSwatchBox(Rgb.fromValue(color)),
                        title: Text(texts.beadsLike(name)),
                        subtitle: Text(texts.beadCount(count)),
                      ),
                  ],
                  if (others.isNotEmpty) ...[
                    _heading(texts.youHave),
                    ...others.map(_row),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _row(NeededThread thread) {
    final swatch = ColorSwatchBox(Rgb.fromValue(thread.color));
    final needed = texts.skeinCount(thread.skeins);
    final brand = thread.brand;
    if (brand == null) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: swatch,
        title: Text(thread.name),
        subtitle: Text(needed),
      );
    }
    final skeins = _mine.skeinsOf(brand, thread.code);
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      secondary: swatch,
      value: thread.isIn(_mine),
      title: Text(thread.name),
      subtitle: Text(
        skeins == 0 ? needed : '$needed, ${texts.youHaveSkeins(skeins)}',
      ),
      onChanged: (has) => _tick(thread, has!),
    );
  }
}
