import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import '../project/highlight.dart';
import '../project/session.dart';

/// Loads the picture of [image], and again whenever it changes. Keeps showing
/// the last one until the next is ready.
class PictureLoader extends StatefulWidget {
  const PictureLoader({
    super.key,
    required this.session,
    required this.image,
    this.highlight,
    required this.builder,
  });

  final ProjectSession session;
  final ProjectImage image;
  final Highlight? highlight;
  final Widget Function(ProjectImage shown, ui.Image picture) builder;

  @override
  State<PictureLoader> createState() => _PictureLoaderState();
}

class _PictureLoaderState extends State<PictureLoader> {
  Future<ui.Image>? _loading;
  ProjectImage? _shown;
  ui.Image? _picture;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(PictureLoader old) {
    super.didUpdateWidget(old);
    unawaited(_load());
  }

  Future<void> _load() async {
    final image = widget.image;
    final loading = widget.session.pictureOf(image, widget.highlight);
    // It's the same one for as long as the version doesn't change.
    if (identical(loading, _loading)) return;
    _loading = loading;
    ui.Image? picture;
    try {
      picture = await loading;
    } catch (_) {
      // Shown below.
    }
    if (!mounted || !identical(loading, _loading)) return;
    setState(() {
      _failed = picture == null;
      _shown = image;
      _picture = picture;
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final picture = _picture;
    if (_failed) {
      return Center(child: Text(texts.cantShow));
    }
    if (shown == null || picture == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        Positioned.fill(child: widget.builder(shown, picture)),
        if (shown != widget.image) const LinearProgressIndicator(),
      ],
    );
  }
}
