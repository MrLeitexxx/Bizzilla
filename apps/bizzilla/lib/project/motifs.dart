import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bizzilla_format/bizzilla_format.dart' show Chart, newId;
import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart';

import '../saving/safe_file.dart';

/// Stitches that the user saved, to use in any project.
class Motif {
  const Motif(this.id, this.name, this.piece);

  final String id;
  final String name;
  final Piece piece;

  /// What is written to a file.
  Chart get chart =>
      chartFromEditor(PatternEditor(piece.pattern), id: id, title: name).$1;
}

/// The motifs that the user saved. They belong to the device, not to a project.
class Motifs extends ChangeNotifier {
  /// Each motif is a file of its own in [_folder].
  Motifs(this._folder);

  final Directory _folder;

  /// In the order of their names. Null until [load] is ready.
  List<Motif>? get all => _all;
  List<Motif>? _all;

  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final motifs = <Motif>[];
    try {
      if (await _folder.exists()) {
        await for (final file in _folder.list()) {
          if (file is! File || !file.path.endsWith('.json')) continue;
          if (await _read(file) case final motif?) motifs.add(motif);
        }
      }
    } on FileSystemException {
      // Then there are only those that come with the app.
    }
    _show(motifs);
  }

  /// Null for a damaged file, which shouldn't hide the others.
  static Future<Motif?> _read(File file) async {
    try {
      final chart = Chart.fromJson(jsonDecode(await file.readAsString()));
      final name = file.uri.pathSegments.last;
      return Motif(
        name.substring(0, name.length - '.json'.length),
        chart.title,
        Piece.whole(editorFromChart(chart).pattern),
      );
    } on Exception {
      return null;
    }
  }

  void _show(List<Motif> motifs) {
    _all = motifs
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  File _fileOf(String id) => File('${_folder.path}/$id.json');

  /// Throws a [FileSystemException] if it can't be saved.
  Future<void> add(String name, Piece piece) =>
      _save(Motif(newId(), name, piece));

  Future<void> rename(Motif motif, String name) =>
      _save(Motif(motif.id, name, motif.piece));

  Future<void> _save(Motif motif) async {
    await load();
    await _folder.create(recursive: true);
    await writeSafely(
      _fileOf(motif.id).path,
      utf8.encode(jsonEncode(motif.chart.toJson())),
    );
    _show([..._without(motif), motif]);
  }

  Future<void> remove(Motif motif) async {
    await _fileOf(motif.id).delete();
    _show(_without(motif));
  }

  List<Motif> _without(Motif motif) => [
    for (final other in _all ?? const <Motif>[])
      if (other.id != motif.id) other,
  ];
}
