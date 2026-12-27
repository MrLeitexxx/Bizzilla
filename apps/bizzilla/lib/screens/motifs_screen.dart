import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../l10n/texts.dart';
import '../project/exports.dart';
import '../project/files.dart';
import '../project/motifs.dart';
import '../project/session.dart';
import '../widgets/dialogs.dart';
import '../widgets/piece_preview.dart';
import 'motif_dialog.dart';

/// Lets the user choose a motif, or a border made from one. Returns it with
/// where its middle should be, which is null for wherever the user is looking.
Future<(Piece, Offset?)?> showMotifs(
  BuildContext context,
  ProjectSession session,
) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => MotifsScreen(session)),
);

String nameOfMotif(BuiltInMotif motif) => switch (motif) {
  BuiltInMotif.heart => texts.motifHeart,
  BuiltInMotif.star => texts.motifStar,
  BuiltInMotif.snowflake => texts.motifSnowflake,
  BuiltInMotif.flower => texts.motifFlower,
  BuiltInMotif.tulip => texts.motifTulip,
  BuiltInMotif.butterfly => texts.motifButterfly,
  BuiltInMotif.tree => texts.motifTree,
  BuiltInMotif.house => texts.motifHouse,
  BuiltInMotif.bird => texts.motifBird,
  BuiltInMotif.zigzag => texts.motifZigzag,
  BuiltInMotif.waves => texts.motifWaves,
  BuiltInMotif.diamonds => texts.motifDiamonds,
  BuiltInMotif.greekKey => texts.motifGreekKey,
  BuiltInMotif.vine => texts.motifVine,
  BuiltInMotif.heartRow => texts.motifHeartRow,
  BuiltInMotif.checks => texts.motifChecks,
};

enum _MenuItem { rename, save, delete }

class MotifsScreen extends StatefulWidget {
  const MotifsScreen(this.session, {super.key});

  final ProjectSession session;

  @override
  State<MotifsScreen> createState() => _MotifsScreenState();
}

class _MotifsScreenState extends State<MotifsScreen> {
  late final _motifs = widget.session.storage.motifs;
  late final _tools = widget.session.tools;

  /// What is selected in the pattern, if there are stitches in it.
  late final Piece? _selected = switch (_tools.area.area) {
    null => null,
    final area => Piece.of(_tools.pattern, area).trimmed(),
  };

  /// The colour being used, unless it wouldn't show on the fabric.
  late final StitchColor _ink = switch ((_tools.color, _tools.fabricColor)) {
    (final ink, final fabric)
        when (ink.color.intensity - fabric.intensity).abs() > 90 =>
      ink,
    (_, final fabric) => StitchColor(
      fabric.intensity > 380 ? const Rgb(0, 0, 0) : const Rgb(255, 255, 255),
    ),
  };

  late final _builtIn = [
    for (final motif in BuiltInMotif.values)
      (motif, _sample(motif, motif.piece(_ink))),
  ];

  /// A border is easier to recognise when it repeats.
  static Piece _sample(BuiltInMotif motif, Piece piece) =>
      motif.isBorder ? repeatAcross(piece, max(2, 28 ~/ piece.width)) : piece;

  @override
  void initState() {
    super.initState();
    unawaited(_motifs.load());
  }

  Future<void> _saveSelected(Piece piece) async {
    final name = await askForName(
      context,
      title: texts.saveMotif,
      initial: texts.newMotif,
      action: texts.save,
    );
    if (name == null || !mounted) return;
    await _keep(name, piece);
  }

  Future<void> _keep(String name, Piece piece) =>
      reportSaving(context, () async {
        await _motifs.add(name, piece);
        return true;
      }, message: texts.motifSaved(name));

  Future<void> _openFile() async {
    final (name, piece) = await pickMotif(context) ?? (null, null);
    if (piece != null && mounted) await _keep(name!, piece);
  }

  Future<void> _choose(Motif motif, _MenuItem item) async {
    switch (item) {
      case _MenuItem.rename:
        final name = await askForName(
          context,
          title: texts.renameMotif,
          initial: motif.name,
          action: texts.rename,
        );
        if (name == null || !mounted) return;
        await reportSaving(context, () async {
          await _motifs.rename(motif, name);
          return true;
        });
      case _MenuItem.save:
        await saveChartAsOxs(context, motif.chart);
      case _MenuItem.delete:
        final delete = await confirm(
          context,
          title: texts.deleteProjectQuestion(motif.name),
          message: texts.deleteMotifMessage,
          action: texts.delete,
        );
        if (!delete || !mounted) return;
        await reportSaving(context, () async {
          await _motifs.remove(motif);
          return true;
        }, message: texts.motifDeleted);
    }
  }

  Future<void> _place(
    String name,
    Piece Function(StitchColor color) piece, {
    bool usesColor = false,
    bool isBorder = false,
  }) async {
    final placed = await chooseMotifPlace(
      context,
      widget.session,
      name: name,
      piece: piece,
      usesColor: usesColor,
      isBorder: isBorder,
    );
    if (placed != null && mounted) Navigator.pop(context, placed);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(texts.motifs)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListenableBuilder(
            listenable: _motifs,
            builder: (context, _) => CustomScrollView(
              slivers: [
                _padded(_top()),
                _title(texts.yourMotifs),
                switch (_motifs.all) {
                  null => _padded(const LinearProgressIndicator()),
                  [] => _padded(Text(texts.noMotifs)),
                  final motifs => _grid([
                    for (final motif in motifs)
                      _tile(
                        motif.name,
                        motif.piece,
                        key: ValueKey(motif.id),
                        onTap: () => _place(motif.name, (_) => motif.piece),
                        menu: _menu(motif),
                      ),
                  ]),
                },
                for (final isBorder in const [false, true]) ...[
                  _title(
                    isBorder ? texts.bordersIncluded : texts.motifsIncluded,
                  ),
                  _grid([
                    for (final (motif, piece) in _builtIn)
                      if (motif.isBorder == isBorder)
                        _tile(
                          nameOfMotif(motif),
                          piece,
                          onTap: () => _place(
                            nameOfMotif(motif),
                            motif.piece,
                            usesColor: motif.usesColor,
                            isBorder: isBorder,
                          ),
                        ),
                  ]),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  static Widget _padded(Widget child) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    sliver: SliverToBoxAdapter(child: child),
  );

  Widget _title(String title) => _padded(
    Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  Widget _top() {
    final selected = _selected;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(selected == null ? texts.selectFirst : texts.motifsHint),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(texts.saveSelection),
              onPressed: selected == null
                  ? null
                  : () => _saveSelected(selected),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.folder_open),
              label: Text(texts.openMotif),
              onPressed: _openFile,
            ),
          ],
        ),
      ],
    );
  }

  Widget _grid(List<Widget> tiles) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    sliver: SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 170,
        mainAxisExtent: 110 + MediaQuery.textScalerOf(context).scale(38),
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: tiles.length,
      itemBuilder: (_, i) => tiles[i],
    ),
  );

  Widget _tile(
    String name,
    Piece piece, {
    Key? key,
    required VoidCallback onTap,
    Widget? menu,
  }) => Card(
    key: key,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Expanded(child: PiecePreview(piece, fabric: _tools.fabricColor)),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
              ?menu,
            ],
          ),
        ],
      ),
    ),
  );

  Widget _menu(Motif motif) => PopupMenuButton<_MenuItem>(
    tooltip: texts.moreFor(motif.name),
    onSelected: (item) => _choose(motif, item),
    itemBuilder: (_) => [
      PopupMenuItem(value: _MenuItem.rename, child: Text(texts.renameMenu)),
      PopupMenuItem(value: _MenuItem.save, child: Text(texts.saveAsFile)),
      PopupMenuItem(value: _MenuItem.delete, child: Text(texts.deleteMenu)),
    ],
  );
}
