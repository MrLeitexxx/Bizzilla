import 'dart:convert';
import 'dart:io';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:path_provider/path_provider.dart';

import '../lettering/device_fonts.dart';
import '../saving/autosave.dart';
import '../saving/safe_file.dart';
import 'motifs.dart';
import 'my_threads.dart';

typedef RecentProject = ({String path, String title});

/// The app's own folder: settings, automatic copies and, on phones, projects.
class Storage {
  Storage(this.folder, {bool? ownsProjects})
    : ownsProjects = ownsProjects ?? Platform.isAndroid,
      _autosaveFolder = Directory('${folder.path}/autosave') {
    try {
      final json = jsonDecode(_file.readAsStringSync());
      if (json is Map<String, Object?>) _settings = json;
    } on Exception {
      // Missing or damaged settings aren't worth stopping for.
    }
  }

  static Future<Storage> open() async =>
      Storage(await getApplicationSupportDirectory());

  final Directory folder;

  /// Whether projects are kept in the app's own folder. Android lets apps
  /// write to other places only once per file, so it can't save there again.
  final bool ownsProjects;
  final Directory _autosaveFolder;
  late final autosave = Autosave(
    _autosaveFolder,
    onError: (error) => onAutosaveError?.call(error),
  );

  late final myThreads = MyThreads(this);
  late final fonts = DeviceFonts(Directory('${folder.path}/fonts'));
  late final motifs = Motifs(Directory('${folder.path}/motifs'));

  /// Called if an automatic copy can't be written.
  void Function(Object error)? onAutosaveError;

  /// Called after a project is saved.
  void Function(String path, String title)? onSaved;
  Map<String, Object?> _settings = {};

  File get _file => File('${folder.path}/settings.json');

  T? get<T>(String key) => switch (_settings[key]) {
    final T value => value,
    _ => null,
  };

  Future<void> _writing = Future.value();
  Future<void>? _nextWrite;

  Future<void> set(String key, Object? value) {
    _settings[key] = value;
    // One after another, since they all write the same file. A write that
    // hasn't started yet takes later changes with it.
    return _nextWrite ??= _writing = _writing.then((_) async {
      _nextWrite = null;
      try {
        await folder.create(recursive: true);
        await writeSafely(_file.path, utf8.encode(jsonEncode(_settings)));
      } on FileSystemException {
        // The setting still applies until the app closes.
      }
    });
  }

  /// The projects that still exist, latest first.
  List<RecentProject> recentProjects() {
    final recent = <RecentProject>[
      for (final item in get<List<Object?>>('recent') ?? const [])
        if (item case {'path': final String path, 'title': final String title})
          if (File(path).existsSync()) (path: path, title: title),
    ];
    if (ownsProjects && _projects.existsSync()) {
      final known = {for (final item in recent) File(item.path).uri};
      for (final file in _projects.listSync()) {
        if (file.path.endsWith('.$projectFileExtension') &&
            known.add(file.uri)) {
          recent.add((path: file.path, title: titleOf(file.path)));
        }
      }
    }
    return recent;
  }

  Future<void> addRecent(String path, String title) {
    final others = recentProjects().where((item) => !_same(item.path, path));
    return set('recent', [
      {'path': path, 'title': title},
      for (final item in others.take(ownsProjects ? 1000 : 9))
        {'path': item.path, 'title': item.title},
    ]);
  }

  /// Takes a project off the list of recent ones. If the app keeps the
  /// projects itself, that deletes it.
  Future<void> remove(String path) async {
    final others = recentProjects()
        .where((item) => !_same(item.path, path))
        .toList();
    if (ownsProjects) await File(path).delete();
    await set('recent', [
      for (final item in others) {'path': item.path, 'title': item.title},
    ]);
  }

  /// Windows allows both kinds of slash.
  static bool _same(String a, String b) => File(a).uri == File(b).uri;

  Directory get _projects => Directory('${folder.path}/projects');

  /// A new file name in the app's own folder.
  Future<String> newProjectPath(String title) async {
    await _projects.create(recursive: true);
    final name = fileNameFor(title);
    for (var n = 1; ; n++) {
      final path =
          '${_projects.path}/$name${n == 1 ? '' : ' ($n)'}'
          '.$projectFileExtension';
      if (!File(path).existsSync()) return path;
    }
  }
}

/// [title] without characters that file names can't have.
String fileNameFor(String title) {
  final name = title
      .replaceAll(RegExp(r'[\x00-\x1f<>:"/\\|?*]'), ' ')
      .replaceAll(RegExp(r'^[. ]+|[. ]+$'), '');
  final short = name.length > 80 ? name.substring(0, 80).trimRight() : name;
  // Windows reserves these names.
  final reserved = RegExp(
    r'^(con|prn|aux|nul|com\d|lpt\d)$',
    caseSensitive: false,
  ).hasMatch(short);
  return short.isEmpty || reserved ? 'Pattern $short'.trim() : short;
}

/// The file's name without its folder and extension.
String titleOf(String path) {
  final name = path.split(RegExp(r'[/\\]')).last;
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}
