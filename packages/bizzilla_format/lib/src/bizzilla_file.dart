import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'chart.dart';
import 'chart_history.dart';
import 'ids.dart';
import 'json.dart';
import 'versions.dart';

export 'ids.dart' show checkId, newId;

/// The extension of Bizzilla's own project files, without the dot.
const projectFileExtension = 'bizzilla';

/// The version of the format that this package writes. It reads any file with
/// the same major version.
const formatMajor = 1, formatMinor = 1;

/// The file was made by a later version of the app that changed the format too
/// much to read it here.
class NewerFormatException extends FormatException {
  const NewerFormatException()
    : super('This project was made by a newer version of the app');
}

/// A complete project: the photo, every version made from it, and the charts.
class BizzillaFile {
  BizzillaFile({
    required this.id,
    this.title = '',
    required this.photo,
    this.photoName = '',
    this.photoSize,
    this.photoUncorrected = false,
    this.preview,
    required this.charts,
    this.colorVersions = const [],
    this.histories = const {},
    this.manifestExtra = const {},
    this.projectExtra = const {},
    this.otherFiles = const {},
  }) {
    checkId(id);
    final ids = {for (final chart in charts) chart.id};
    if (ids.length != charts.length) {
      throw const FormatException('Two charts have the same ID');
    }
    for (final square in colorVersions.expand((c) => c.squareVersions)) {
      if (!ids.contains(square.chartId) ||
          !square.patterns.every((p) => ids.contains(p.chartId))) {
        throw const FormatException('A version refers to a missing chart');
      }
    }
    if (!histories.keys.every(ids.contains)) {
      throw const FormatException('A history refers to a missing chart');
    }
  }

  /// Reads a complete project. Throws a [FormatException] if [bytes] are
  /// damaged or of another kind, and [NewerFormatException] if too new.
  factory BizzillaFile.decode(Uint8List bytes) => _guard(() {
    final zip = _Zip(bytes);
    final manifest = zip.readManifest();
    final charts = zip.readCharts(manifest);
    final project = JsonObject.parse(zip.read(_projectFile));
    final photo = JsonObject.from(project.map['photo']);
    final photoFile = photo.get<String>('file');
    final histories = <String, ChartHistory>{};
    for (final chart in charts) {
      final file = _historyFile(chart.id);
      if (!zip.contains(file)) continue;
      final history = ChartHistory.fromJson(
        JsonObject.parse(zip.read(file)).map,
        chart,
      );
      if (history != null) histories[chart.id] = history;
    }
    return BizzillaFile(
      id: checkId(manifest.map['id']),
      title: manifest.get<String?>('title') ?? '',
      photo: zip.read(photoFile),
      photoName: photo.get<String?>('name') ?? '',
      photoSize: photo.map['width'] == null
          ? null
          : (
              width: photo.integer('width', min: 1, max: 1 << 16),
              height: photo.integer('height', min: 1, max: 1 << 16),
            ),
      photoUncorrected: photo.get<bool?>('uncorrected') ?? false,
      preview: zip.contains(_previewFile) ? zip.read(_previewFile) : null,
      charts: charts,
      colorVersions: project.list('colorVersions', ColorVersion.fromJson),
      histories: histories,
      manifestExtra: manifest.without(const {
        'format', 'version', 'id', 'title', 'charts', //
      }),
      projectExtra: project.without(const {'photo', 'colorVersions'}),
      otherFiles: {
        for (final name in zip.unread)
          if (!name.startsWith('charts/') && !name.startsWith('history/'))
            name: zip.read(name),
      },
    );
  });

  /// Reads only the charts, which is all that an app for stitching needs. This
  /// works even if other parts of the file are damaged.
  static List<Chart> decodeCharts(Uint8List bytes) => _guard(() {
    final zip = _Zip(bytes);
    return zip.readCharts(zip.readManifest());
  });

  /// Stays the same for the life of the project.
  final String id;
  final String title;

  /// The original photo: a complete JPEG, PNG or other image file.
  final Uint8List photo;

  /// The photo's original file name.
  final String photoName;

  /// The size at which the photo is used, in pixels. Large photos are reduced
  /// to this. Null for the photo's own size.
  final ({int width, int height})? photoSize;

  /// Whether to ignore the photo's own rotation and colour profile, as Cstitch
  /// did in projects that come from there.
  final bool photoUncorrected;

  /// A small PNG picture of the project.
  final Uint8List? preview;
  final List<Chart> charts;
  final List<ColorVersion> colorVersions;

  /// The undo and redo steps, by chart ID.
  final Map<String, ChartHistory> histories;

  /// Unknown fields and files, kept as they are.
  final Map<String, Object?> manifestExtra, projectExtra;
  final Map<String, Uint8List> otherFiles;

  Uint8List encode() {
    final archive = Archive();
    void add(String name, Uint8List bytes, {bool compress = true}) =>
        archive.add(
          compress
              ? ArchiveFile.bytes(name, bytes)
              : ArchiveFile.noCompress(name, bytes.length, bytes),
        );

    final photoFile = 'source/original${_extensionOf(photo)}';
    add(
      _manifestFile,
      encodeJson({
        ...manifestExtra,
        'format': 'bizzilla',
        'version': {'major': formatMajor, 'minor': formatMinor},
        'id': id,
        'title': title,
        'charts': [
          for (final chart in charts)
            {
              'id': chart.id,
              'file': _chartFile(chart.id),
              'title': chart.title,
              'stage': chart.stage.name,
              'width': chart.width,
              'height': chart.height,
            },
        ],
      }),
    );
    if (preview case final preview?) {
      add(_previewFile, preview, compress: false);
    }
    for (final chart in charts) {
      add(_chartFile(chart.id), encodeJson(chart.toJson()));
    }
    add(
      _projectFile,
      encodeJson({
        ...projectExtra,
        'photo': {
          'file': photoFile,
          'name': photoName,
          'width': ?photoSize?.width,
          'height': ?photoSize?.height,
          'uncorrected': photoUncorrected,
        },
        'colorVersions': [for (final v in colorVersions) v.toJson()],
      }),
    );
    histories.forEach(
      (id, history) => add(_historyFile(id), encodeJson(history.toJson())),
    );
    add(photoFile, photo, compress: false);
    otherFiles.forEach(add);
    return ZipEncoder().encodeBytes(archive);
  }
}

const _manifestFile = 'manifest.json';
const _projectFile = 'project.json';
const _previewFile = 'preview.png';
String _chartFile(String id) => 'charts/$id.json';
String _historyFile(String id) => 'history/$id.json';

/// Turns every error that damaged data can cause into a [FormatException].
T _guard<T>(T Function() read) {
  try {
    return read();
  } on ArchiveException catch (e) {
    throw FormatException('The file is damaged: ${e.message}');
  } on RangeError catch (e) {
    throw FormatException('The file is damaged: $e');
  }
}

class _Zip {
  _Zip(Uint8List bytes) {
    // Checks sizes and checksums as entries are read.
    final archive = ZipDecoder().decodeBytes(
      bytes,
      verify: true,
      throwOnError: true,
    );
    var total = 0;
    for (final file in archive) {
      if (!file.isFile) continue;
      total += file.size;
      if (file.size < 0 || total > _maxSize || _files.length > 10000) {
        throw const FormatException('The file is unreasonably large');
      }
      _files[file.name] = file;
    }
  }

  static const _maxSize = 1 << 30;

  final _files = <String, ArchiveFile>{};
  final _read = <String>{};

  bool contains(String name) => _files.containsKey(name);

  List<String> get unread => [
    for (final name in _files.keys)
      if (!_read.contains(name)) name,
  ];

  Uint8List read(String name) {
    final file = _files[name];
    if (file == null) throw FormatException('"$name" is missing');
    _read.add(name);
    return file.readBytes() ?? Uint8List(0);
  }

  JsonObject readManifest() {
    if (!contains(_manifestFile)) {
      throw const FormatException('This is not a Bizzilla project');
    }
    final manifest = JsonObject.parse(read(_manifestFile));
    if (manifest.map['format'] != 'bizzilla') {
      throw const FormatException('This is not a Bizzilla project');
    }
    final version = JsonObject.from(manifest.map['version']);
    if (version.integer('major', min: 1) > formatMajor) {
      throw const NewerFormatException();
    }
    return manifest;
  }

  List<Chart> readCharts(JsonObject manifest) =>
      manifest.list('charts', (item) {
        final entry = JsonObject.from(item);
        final chart = Chart.fromJson(
          JsonObject.parse(read(entry.get<String>('file'))).map,
        );
        if (chart.id != entry.map['id']) {
          throw const FormatException('A chart has the wrong ID');
        }
        return chart;
      });
}

String _extensionOf(Uint8List image) {
  bool starts(List<int> bytes, [int at = 0]) =>
      image.length >= at + bytes.length &&
      bytes.indexed.every((b) => image[at + b.$1] == b.$2);
  if (starts([0xff, 0xd8])) return '.jpg';
  if (starts([0x89, 0x50, 0x4e, 0x47])) return '.png';
  if (starts([0x47, 0x49, 0x46])) return '.gif';
  if (starts([0x42, 0x4d])) return '.bmp';
  if (starts([0x57, 0x45, 0x42, 0x50], 8)) return '.webp';
  return '';
}
