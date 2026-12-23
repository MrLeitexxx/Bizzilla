import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';

import 'safe_file.dart';

/// Work that was not saved when the app last closed.
class UnsavedProject {
  UnsavedProject(this.id, this.file, this.savedPath, this.time);

  final String id;

  /// The automatic copy, a normal project file.
  final File file;

  /// Where the user last saved the project, or null if they never did.
  final String? savedPath;
  final DateTime time;
}

/// Keeps automatic copies of unsaved projects in [folder], in case the app
/// closes unexpectedly. It never touches the user's own files.
class Autosave {
  Autosave(
    this.folder, {
    this.delay = const Duration(seconds: 5),
    this.onError,
  });

  final Directory folder;

  /// How long after a change the copy is written. Changes made in the meantime
  /// go into the same copy.
  final Duration delay;

  /// Called if a copy can't be written, for example because the disk is full.
  final void Function(Object error)? onError;

  final _waiting = <String, ({Timer timer, Future<void> Function() write})>{};
  Future<void> _writing = Future.value();

  /// Call this after every change. [encode] is called later, when the copy is
  /// made, and must give the project as it is then.
  void changed(
    String id,
    FutureOr<Uint8List> Function() encode, {
    String? savedPath,
  }) {
    checkId(id);
    Future<void> write() async {
      await folder.create(recursive: true);
      final bytes = await encode();
      await writeSafely(
        _info(id),
        utf8.encode(jsonEncode({'savedPath': savedPath})),
      );
      await writeSafely(_project(id), bytes);
    }

    // Keep the first timer, so that constant changes can't delay it forever.
    final timer =
        _waiting[id]?.timer ?? Timer(delay, () => unawaited(_start(id)));
    _waiting[id] = (timer: timer, write: write);
  }

  /// Writes all waiting copies now, for example when the app is about to go to
  /// the background.
  Future<void> flush() async {
    for (final id in [..._waiting.keys]) {
      unawaited(_start(id));
    }
    await _writing;
  }

  /// Removes the copy, after the user has saved or closed the project.
  Future<void> discard(String id) async {
    _waiting.remove(checkId(id))?.timer.cancel();
    await _writing;
    for (final path in [_project(id), _info(id)]) {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    }
  }

  /// Finds copies left from last time, newest first.
  Future<List<UnsavedProject>> find() async {
    if (!folder.existsSync()) return const [];
    final found = <UnsavedProject>[];
    await for (final file in folder.list()) {
      final name = file.uri.pathSegments.last;
      if (file is! File || !name.endsWith('.$projectFileExtension')) continue;
      final id = name.substring(
        0,
        name.length - projectFileExtension.length - 1,
      );
      String? savedPath;
      try {
        final info = jsonDecode(await File(_info(id)).readAsString());
        if (info case {'savedPath': final String path}) savedPath = path;
      } on Exception {
        // Without it, the project just opens as one that was never saved.
      }
      found.add(UnsavedProject(id, file, savedPath, file.lastModifiedSync()));
    }
    return found..sort((a, b) => b.time.compareTo(a.time));
  }

  /// Copies are written one after another, in order.
  Future<void> _start(String id) {
    final waiting = _waiting.remove(id);
    if (waiting == null) return _writing;
    waiting.timer.cancel();
    return _writing = _writing.then((_) async {
      try {
        await waiting.write();
      } catch (e) {
        onError?.call(e);
      }
    });
  }

  String _project(String id) => '${folder.path}/$id.$projectFileExtension';
  String _info(String id) => '${folder.path}/$id.json';
}
