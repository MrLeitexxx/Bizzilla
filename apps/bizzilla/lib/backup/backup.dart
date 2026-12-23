import 'dart:async';
import 'dart:io';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../project/background.dart';
import '../project/storage.dart';
import 'drive.dart';
import 'google_auth.dart';

/// What to do after trying to back up.
enum _Next { goOn, retryLater, wait }

/// Copies saved projects to Google Drive, if the user wants that.
///
/// Projects are always saved on the device first. A project that can't be
/// copied yet stays in a list, also after the app closes, and is tried again.
class Backup extends ChangeNotifier {
  Backup(
    this._storage,
    this._drive, {
    this.retryAfter = const Duration(minutes: 5),
    String? deviceName,
  }) : _deviceName =
           deviceName ?? (Platform.isAndroid ? 'Android' : 'Windows') {
    _drive.email = _storage.get<String>('googleAccount');
    for (final item
        in _storage.get<List<Object?>>('backupWaiting') ?? const []) {
      if (item case {'path': final String path, 'title': final String title}) {
        _waiting[path] = title;
      }
    }
    _storage.onSaved = _saved;
    if (isConnected) unawaited(run());
  }

  /// The number of backups to keep of each project from each device.
  static const kept = 10;

  final Storage _storage;
  final Drive _drive;
  final Duration retryAfter;
  final String _deviceName;

  /// The titles of the projects that still need a backup, by path.
  final _waiting = <String, String>{};

  /// The one that is being backed up now.
  MapEntry<String, String>? _current;
  Timer? _retry;
  bool _disposed = false;

  bool get isConnected => account != null;
  String? get account => _drive.email;
  int get waitingCount => _unfinished.length;

  bool get isRunning => _running != null;
  Future<void>? _running;

  /// What went wrong last, for the user. Null if all is well.
  String? get problem => _problem;
  String? _problem;

  late final String _device = () {
    final known = _storage.get<String>('deviceId');
    if (known != null) return known;
    final id = newId();
    unawaited(_storage.set('deviceId', id));
    return id;
  }();

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _storage.onSaved = null;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Asks the user to sign in, and then backs up all known projects. Returns
  /// false if they cancelled.
  Future<bool> connect() async {
    if (!await _drive.connect()) return false;
    await _storage.set('googleAccount', account);
    _problem = null;
    unawaited(backUpAll());
    return true;
  }

  void cancelConnecting() => _drive.cancelConnecting();

  /// Stops backing up. The backups stay in Drive.
  Future<void> disconnect() async {
    _retry?.cancel();
    _waiting.clear();
    _problem = null;
    await _drive.disconnect();
    await _storage.set('googleAccount', null);
    await _saveWaiting();
    _changed();
  }

  /// The user has to connect again, but still wants backups.
  Future<void> _signedOut() async {
    await _drive.disconnect();
    await _storage.set('googleAccount', null);
    _problem = 'Google Drive is no longer connected. Connect it again.';
  }

  void _saved(String path, String title) {
    if (!isConnected) return;
    _waiting[path] = title;
    unawaited(_saveWaiting());
    unawaited(run());
  }

  /// Backs up every project the app knows, unless Drive has it already.
  Future<void> backUpAll() async {
    for (final project in _storage.recentProjects()) {
      _waiting[project.path] = project.title;
    }
    await _saveWaiting();
    await run();
  }

  /// Also the current one, in case the app closes before it's done.
  Map<String, String> get _unfinished => {
    ..._waiting,
    ...Map.fromEntries([?_current]),
  };

  Future<void> _saveWaiting() => _storage.set('backupWaiting', [
    for (final MapEntry(:key, :value) in _unfinished.entries)
      {'path': key, 'title': value},
  ]);

  /// Backs up what is waiting. Does nothing if that is going on already, as
  /// it also picks up what is added on the way.
  Future<void> run() => _running ??= _run().then((next) {
    _running = null;
    // Not any sooner, or this would still count as running and do nothing.
    if (!_disposed) {
      switch (next) {
        case _Next.wait:
          break;
        case _Next.retryLater:
          _retry = Timer(retryAfter, () => unawaited(run()));
        case _Next.goOn:
          // Something was saved at the very last moment.
          if (_waiting.isNotEmpty && isConnected) unawaited(run());
      }
    }
    _changed();
  });

  Future<_Next> _run() async {
    // Lets the caller finish first, so that `_running` is set.
    await Future<void>.value();
    _retry?.cancel();
    if (_waiting.isNotEmpty) _problem = null;
    _changed();
    while (_waiting.isNotEmpty && isConnected && !_disposed) {
      final path = _waiting.keys.first;
      final title = _waiting[path]!;
      try {
        // If it's saved again during the upload, it goes back on the list.
        _waiting.remove(path);
        _current = MapEntry(path, title);
        await _backUp(path);
      } on SignedOutException {
        // Unless the user disconnected in the meantime.
        if (!isConnected) return _Next.wait;
        _waiting[path] = title;
        await _signedOut();
      } on BackupException catch (error) {
        if (!isConnected) return _Next.wait;
        _waiting[path] = title;
        _problem = error.message;
        return error.mayRetry ? _Next.retryLater : _Next.wait;
      } on FormatException {
        _problem = '“$title” can’t be read, so it isn’t backed up.';
      } on FileSystemException catch (error) {
        _problem =
            '“$title” can’t be opened, so it isn’t backed up. '
                    '${error.osError?.message ?? ''}'
                .trim();
      } finally {
        _current = null;
        await _saveWaiting();
        _changed();
      }
    }
    return _Next.goOn;
  }

  Future<void> _backUp(String path) async {
    final file = File(path);
    // Deleted or moved since. Earlier backups stay.
    if (!file.existsSync()) return;
    final bytes = await file.readAsBytes();
    final (id, title, hash) = await runInBackground(_inspecting(bytes));
    final earlier = await _drive.list(projectId: id);
    if (earlier.any((backup) => backup.hash == hash)) return;
    await _drive.upload(
      bytes,
      name: _nameFor(title),
      projectId: id,
      title: title,
      hash: hash,
      device: _device,
      deviceName: _deviceName,
    );
    // Only now that the new one is safe.
    final own = earlier.where((backup) => backup.device == _device);
    for (final old in own.skip(kept - 1)) {
      await _drive.bin(old.id);
    }
  }

  static String _nameFor(String title) {
    String two(int n) => '$n'.padLeft(2, '0');
    final now = DateTime.now();
    return '${fileNameFor(title)} ${now.year}-${two(now.month)}-'
        '${two(now.day)} ${two(now.hour)}.${two(now.minute)}'
        '.$projectFileExtension';
  }

  /// All backups, the newest first.
  Future<List<DriveBackup>> list() => _guard(_drive.list);

  /// Gets a backup, and makes sure that it arrived undamaged.
  Future<Uint8List> download(DriveBackup backup) => _guard(() async {
    final bytes = await _drive.download(backup.id);
    if ('${sha256.convert(bytes)}' != backup.hash) {
      throw const BackupException(
        'This backup is damaged or was changed in Google Drive.',
      );
    }
    return bytes;
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on SignedOutException {
      await _signedOut();
      _changed();
      throw BackupException(_problem!);
    }
  }
}

/// Reads all of the file, so that a damaged one never becomes a backup.
(String, String, String) Function(void Function(double)) _inspecting(
  Uint8List bytes,
) => (_) {
  final file = BizzillaFile.decode(bytes);
  return (file.id, file.title, '${sha256.convert(bytes)}');
};
