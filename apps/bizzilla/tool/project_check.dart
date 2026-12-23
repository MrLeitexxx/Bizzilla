// Rebuilds a Cstitch project on this device and compares it with what Cstitch
// printed. See test/naruto_test.dart for the same check on a PC. The files
// stay outside the app, because they contain copyrighted artwork:
//
//   adb push naruto.xst naruto_symbols.bin /data/local/tmp/
//   flutter run --profile -t tool/project_check.dart
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:bizzilla/photo.dart';
import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

const _folder = '/data/local/tmp';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String result;
  try {
    result = await _check();
  } catch (e) {
    result = 'failed: $e';
  }
  debugPrint('CHECK $result');
  runApp(
    MaterialApp(
      home: Scaffold(body: Center(child: Text(result))),
    ),
  );
}

Future<String> _check() async {
  final file = await File('$_folder/naruto.xst').readAsBytes();
  final symbols = await File('$_folder/naruto_symbols.bin').readAsBytes();
  final watch = Stopwatch()..start();
  final photo = await decodePhoto(
    CstitchProject.parse(file).photo,
    asCstitch: true,
  );
  final decoded = watch.elapsedMilliseconds;
  final (same, colors, stitches) = await Isolate.run(() {
    final project = CstitchProject.parse(file);
    final version = project.colorVersions.single;
    final pattern = rebuildCstitchPattern(
      project,
      photo,
      version,
      version.squareVersions.singleWhere((s) => s.squareSize == 4),
    ).editor.pattern;
    final expected = Uint16List.sublistView(symbols);
    final pairs = {
      for (var i = 0; i < expected.length; i++) (expected[i], pattern.cells[i]),
    };
    final threads = pattern.stitchCounts().length;
    final same =
        photo.countColors() == project.photoColorCount &&
        expected.length == pattern.cells.length &&
        pairs.length == threads &&
        {for (final (symbol, _) in pairs) symbol}.length == threads;
    return (same, threads, pattern.cells.length);
  });
  return '${same ? 'IDENTICAL' : 'DIFFERENT'}, $stitches stitches, '
      '$colors threads, photo read in $decoded ms, '
      'rebuilt in ${watch.elapsedMilliseconds - decoded} ms';
}
