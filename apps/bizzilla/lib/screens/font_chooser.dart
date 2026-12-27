import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../lettering/device_fonts.dart';
import '../project/files.dart';

/// Asks for a font, and shows [sample] in it. Returns null if the user cancels.
Future<LoadedFont?> chooseFont(
  BuildContext context,
  DeviceFonts fonts, {
  LoadedFont? current,
  String sample = '',
}) => showDialog(
  context: context,
  builder: (_) => _FontChooser(fonts, current, sample),
);

class _FontChooser extends StatefulWidget {
  const _FontChooser(this.fonts, this.current, this.sample);

  final DeviceFonts fonts;
  final LoadedFont? current;
  final String sample;

  @override
  State<_FontChooser> createState() => _FontChooserState();
}

class _FontChooserState extends State<_FontChooser> {
  late LoadedFont? _chosen = widget.current;

  /// The one that the user tapped, until it's ready to use.
  DeviceFont? _loading;
  String _search = '';

  @override
  void initState() {
    super.initState();
    unawaited(widget.fonts.load());
  }

  Future<void> _choose(DeviceFont font) async {
    setState(() => _loading = font);
    final loaded = await guard(
      context,
      texts.notAFont,
      () => DeviceFonts.open(font),
    );
    // The user may have tapped another one since.
    if (!mounted || _loading != font) return;
    setState(() {
      _loading = null;
      _chosen = loaded ?? _chosen;
    });
  }

  Future<void> _add() async {
    final font = await pickFont(context, widget.fonts);
    if (font != null && mounted) await _choose(font);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.fonts,
    builder: (context, _) {
      final chosen = _chosen;
      final found = [
        for (final font in widget.fonts.all ?? const <DeviceFont>[])
          if (font.name.toLowerCase().contains(_search.toLowerCase())) font,
      ];
      return AlertDialog(
        title: Text(texts.chooseFont),
        content: SizedBox(
          width: 400,
          // The sample and the search scroll away on a small screen.
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _top(chosen)),
              if (widget.fonts.all == null)
                const SliverToBoxAdapter(child: LinearProgressIndicator())
              else if (found.isEmpty)
                SliverToBoxAdapter(child: Text(texts.nothingFound)),
              SliverList.builder(
                itemCount: found.length,
                itemBuilder: (_, i) => _row(found[i]),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.cancel),
          ),
          FilledButton(
            onPressed: chosen == null || _loading != null
                ? null
                : () => Navigator.pop(context, chosen),
            child: Text(texts.use),
          ),
        ],
      );
    },
  );

  Widget _top(LoadedFont? chosen) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 64,
        width: double.infinity,
        child: chosen == null
            ? null
            : FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  widget.sample.trim().isEmpty
                      ? chosen.font.name
                      : widget.sample.trim(),
                  style: TextStyle(fontFamily: chosen.family, fontSize: 32),
                ),
              ),
      ),
      const SizedBox(height: 12),
      TextField(
        decoration: InputDecoration(
          labelText: texts.nameOfFont,
          prefixIcon: const Icon(Icons.search),
        ),
        onChanged: (text) => setState(() => _search = text),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextButton.icon(
          icon: const Icon(Icons.folder_open),
          label: Text(texts.addFont),
          onPressed: _add,
        ),
      ),
    ],
  );

  Widget _row(DeviceFont font) => ListTile(
    selected: font == (_loading ?? _chosen?.font),
    contentPadding: const EdgeInsetsDirectional.only(start: 12),
    title: Text(font.name),
    trailing: widget.fonts.isOwn(font)
        ? IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: texts.removeFont(font.name),
            onPressed: () => reportSaving(context, () async {
              await widget.fonts.remove(font);
              return true;
            }, message: texts.fontRemoved),
          )
        : null,
    onTap: () => _choose(font),
  );
}
