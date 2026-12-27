import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart' show OnProgress;

import '../project/background.dart';
import '../saving/safe_file.dart';
import 'font_file.dart';
import 'font_letters.dart';

/// A font on this device.
typedef DeviceFont = ({String name, String path});

/// A font that is ready to write with.
class LoadedFont {
  LoadedFont._(this.font, this.file, this.family, this.capitalHeight);

  final DeviceFont font;
  final FontFile file;

  /// The name by which text can use it.
  final String family;

  /// As a part of the font size.
  final double capitalHeight;
}

/// The fonts of the device, and those that the user added.
class DeviceFonts extends ChangeNotifier {
  /// Copies of the user's own fonts go in [_folder].
  DeviceFonts(this._folder, [List<Directory>? places])
    : _places = places ?? _systemPlaces;

  final Directory _folder;
  final List<Directory> _places;

  static List<Directory> get _systemPlaces {
    final all = Platform.environment;
    return [
      for (final path
          in Platform.isWindows
              ? [
                  '${all['WINDIR'] ?? r'C:\Windows'}/Fonts',
                  if (all['LOCALAPPDATA'] case final local?)
                    '$local/Microsoft/Windows/Fonts',
                ]
              : Platform.isAndroid
              ? ['/system/fonts', '/product/fonts']
              : [
                  '/usr/share/fonts',
                  '/usr/local/share/fonts',
                  if (all['HOME'] case final home?) '$home/.local/share/fonts',
                ])
        Directory(path),
    ];
  }

  /// In the order of their names. Null until [load] is ready.
  List<DeviceFont>? get all => _all;
  List<DeviceFont>? _all;

  Future<void>? _loading;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    _all = await runInBackground(
      _finding([_folder.path, for (final place in _places) place.path]),
    );
    notifyListeners();
  }

  /// Whether the user added [font], and can take it out again.
  bool isOwn(DeviceFont font) =>
      File(font.path).parent.uri == Directory(_folder.path).uri;

  /// Keeps a copy of a font. Throws a [FormatException] if [bytes] aren't one.
  Future<DeviceFont> add(Uint8List bytes) async {
    final font = FontFile.of(bytes);
    if (font == null) throw const FormatException('Not a font');
    await load();
    for (final known in _all!) {
      if (known.name == font.name) return known;
    }
    await _folder.create(recursive: true);
    final name = font.name.replaceAll(RegExp(r'[^\w-]+'), '_');
    final path = '${_folder.path}/$name-${bytes.length}.ttf';
    await writeSafely(path, bytes);
    final added = (name: font.name, path: path);
    _all = _sorted([..._all!, added]);
    notifyListeners();
    return added;
  }

  Future<void> remove(DeviceFont font) async {
    await File(font.path).delete();
    _all = [
      for (final other in _all ?? const <DeviceFont>[])
        if (other != font) other,
    ];
    notifyListeners();
  }

  /// Flutter keeps a font until the app closes, so load each only once. That
  /// also goes for those of other projects.
  static final _loaded = <String, LoadedFont>{};

  /// Makes [font] ready to write with. Null if it can't be read any more.
  static Future<LoadedFont?> open(DeviceFont font) async {
    if (_loaded[font.path] case final loaded?) return loaded;
    try {
      final bytes = await File(font.path).readAsBytes();
      final file = FontFile.of(bytes);
      if (file == null) return null;
      final family = 'device font ${_loaded.length}: ${font.name}';
      await ui.loadFontFromList(bytes, fontFamily: family);
      return _loaded[font.path] = LoadedFont._(
        font,
        file,
        family,
        await measureCapitals(family),
      );
    } on FileSystemException {
      return null;
    }
  }
}

List<DeviceFont> _sorted(List<DeviceFont> fonts) =>
    fonts..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

List<DeviceFont> Function(OnProgress) _finding(List<String> places) => (_) {
  final fonts = <String, DeviceFont>{};
  for (final place in places) {
    try {
      final files = Directory(place).listSync(recursive: true);
      for (final file in files.whereType<File>()) {
        final path = file.path.toLowerCase();
        if (!['.ttf', '.otf', '.ttc'].any(path.endsWith)) continue;
        if (_nameOf(file) case final name?) {
          fonts.putIfAbsent(name, () => (name: name, path: file.path));
        }
      }
    } on FileSystemException {
      // This device doesn't have this folder, or doesn't show it.
    }
  }
  return _sorted([...fonts.values]);
};

/// Null for a font that has no alphabet, or can't be read.
String? _nameOf(File file) {
  try {
    final open = file.openSync();
    try {
      return FontFile.parse((offset, length) {
        open.setPositionSync(offset);
        final bytes = open.readSync(length);
        RangeError.checkValueInInterval(bytes.length, length, length);
        return ByteData.sublistView(bytes);
      })?.name;
    } finally {
      open.closeSync();
    }
  } on FileSystemException {
    return null;
  }
}
