@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/photo.dart';
import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stitch_engine/stitch_engine.dart';

/// Compares a rebuilt project with what Cstitch itself printed. The files
/// contain copyrighted artwork, so they exist only on the developer's PC.
const _folder = '../../docs/examples';

void main() {
  final project = File('$_folder/naruto.xst');

  /// The symbol number of each square, taken from the PDF Cstitch made.
  final symbols = File('$_folder/naruto_symbols.bin');

  testWidgets('rebuilds every stitch of the Naruto project', (tester) async {
    await tester.runAsync(() async {
      final p = CstitchProject.parse(project.readAsBytesSync());
      final photo = await decodePhoto(p.photo, asCstitch: true);
      expect(photo.countColors(), p.photoColorCount);

      final colors = p.colorVersions.single;
      final pattern = rebuildCstitchPattern(
        p,
        photo,
        colors,
        colors.squareVersions.singleWhere((s) => s.squareSize == 4),
      ).pattern;
      expect((pattern.width, pattern.height), (480, 270));
      expect(pattern.stitchCounts(), hasLength(294));

      // Every symbol must stand for one colour, and the other way round.
      final expected = Uint16List.sublistView(symbols.readAsBytesSync());
      expect(expected, hasLength(pattern.cells.length));
      final pairs = <(int, int)>{
        for (var i = 0; i < expected.length; i++)
          (expected[i], pattern.cells[i]),
      };
      expect(pairs, hasLength(294));
      expect({for (final (symbol, _) in pairs) symbol}, hasLength(294));
      expect({for (final (_, color) in pairs) color}, hasLength(294));

      // Save it, open it again, and export it.
      final (chart, history) = chartFromEditor(PatternEditor(pattern));
      final watch = Stopwatch()..start();
      final bytes = BizzillaFile(
        id: newId(),
        photo: p.photo,
        charts: [chart],
        histories: {chart.id: history},
      ).encode();
      final saved = watch.elapsedMilliseconds;
      final file = BizzillaFile.decode(bytes);
      final opened = watch.elapsedMilliseconds - saved;
      expect(file.photo, p.photo);
      final again = editorFromChart(
        file.charts.single,
        file.histories[chart.id],
      ).pattern;
      expect(again.cells, pattern.cells);
      expect(again.palette, pattern.palette);
      final oxs = utf8.decode(encodeOxs(chart));
      expect('<stitch '.allMatches(oxs), hasLength(129600));
      debugPrint(
        'saved in $saved ms, opened in $opened ms, ${bytes.length} bytes, '
        'photo ${p.photo.length}, OXS ${oxs.length}',
      );
    });
  }, skip: !project.existsSync() || !symbols.existsSync());
}
