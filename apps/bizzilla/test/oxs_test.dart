import 'dart:convert';
import 'dart:io';

import 'package:bizzilla/project/files.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/widgets/color_names.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show TooLargeException;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

Uint8List _file({String body = '', String size = '6', String title = ''}) =>
    utf8.encode('''
<?xml version="1.0" encoding="UTF-8"?>
<chart>
<properties chartwidth="$size" chartheight="$size" charttitle="$title"
  stitchesperinch="18"/>
<palette>
<palette_item index="0" number="cloth" name="cloth" color="224466"/>
<palette_item index="1" number="DMC 310" name="Black" color="212121"/>
<palette_item index="2" number="Madeira 2400" name="Coal" color="101010"/>
</palette>
<fullstitches>
<stitch x="0" y="0" palindex="1"/><stitch x="1" y="0" palindex="2"/>
</fullstitches>
<backstitches>
<backstitch x1="0" y1="0" x2="1" y2="1" palindex="2" objecttype="backstitch"/>
</backstitches>
$body
</chart>''');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('starts a project that keeps the threads and the fabric', () async {
    final storage = temporaryStorage();
    await const Fabric(LengthUnit.inch, 14).save(storage);
    final session = await ProjectSession.fromProject(
      _file(),
      'C:/Patterns/Owl.oxs',
      storage,
      savedPath: 'C:/Patterns/Owl.oxs',
    );
    // Saving must not replace the original.
    expect(session.savedPath, isNull);
    expect(session.hasChanges, isTrue);
    expect(session.project.isBlank, isTrue);
    expect(session.project.title, 'Owl');
    expect(session.leftOut, isEmpty);
    expect(session.openSteps, 4);

    var version = session.project.versions.single;
    final pattern = version.patterns.single;
    expect(pattern.fabricColor, const Rgb(0x22, 0x44, 0x66));
    expect(pattern.editor.pattern.palette.map(describeColor), [
      'DMC 310 Black',
      'Madeira 2400 Coal',
    ]);
    session.editPattern(
      ProjectImage.pattern(version, pattern),
      (editor) => editor.paint([7], pattern.editor.pattern.palette.last),
    );
    final chart = session.finish(pattern).chart;
    expect(chart.fabric.countPerInch, 18);
    expect(chart.palette.map((c) => c.threads.single.number), [
      'DMC 310',
      'Madeira 2400',
    ]);
    expect(chart.palette.every((c) => c.symbol != null), isTrue);

    final again = await ProjectSession.fromProject(
      (await session.encode()).bytes,
      'Owl.bizzilla',
      storage,
    );
    version = again.project.versions.single;
    expect(again.project.isBlank, isTrue);
    expect(version.patterns.single.editor.canUndo, isTrue);
    expect(version.patterns.single.editor.pattern.palette.map(describeColor), [
      'DMC 310 Black',
      'Madeira 2400 Coal',
    ]);
    await storage.autosave.discard(session.project.id);
    await storage.autosave.discard(again.project.id);
  });

  test('the fabric of a file becomes a usual one if it is close', () {
    const inch = Fabric(LengthUnit.inch, 14), cm = Fabric(LengthUnit.cm, 5.5);
    expect(inch.withCountPerInch(13.97).count, 14);
    expect(inch.withCountPerInch(13).count, 13);
    expect(cm.withCountPerInch(14).count, 5.5);
    expect(cm.withCountPerInch(18).count, 7);
    expect(cm.withCountPerInch(16).count, 6.3);
    expect(inch.withCountPerInch(1000).count, Fabric.maxCount);
  });

  test('refuses more stitches than the screen can show', () {
    expect(
      ProjectSession.fromProject(
        _file(size: '5000'),
        'Big.oxs',
        temporaryStorage(),
      ),
      throwsA(isA<TooLargeException>()),
    );
  });

  for (final (language, title, knots) in [
    ('en', 'Some things can’t be shown', '• 2 French knots'),
    ('it', 'Alcune cose non si possono mostrare', '• 2 punti nodini'),
  ]) {
    testWidgets('says what is missing or wrong, $language', (tester) async {
      final storage = temporaryStorage();
      await showScreen(
        tester,
        const Scaffold(),
        size: const Size(360, 720),
        language: language,
        textScale: 1.5,
      );
      final context = tester.element(find.byType(Scaffold));
      const knot = '<object x1="1" y1="1" palindex="1" objecttype="knot"/>';
      final good = File('${storage.folder.path}/a.oxs')
        ..writeAsBytesSync(
          _file(
            body: '$knot$knot',
            title: 'Owl & Cat'.replaceAll('&', '&amp;'),
          ),
        );
      final opening = openRecent(context, storage, good.path);
      await waitUntil(tester, () => find.text(title).evaluate().isNotEmpty);
      expect(find.textContaining(knots), findsOneWidget);
      await tester.tap(find.text('OK'));
      ProjectSession? session;
      opening.then((opened) => session = opened);
      await waitUntil(tester, () => session != null);
      expect(session!.project.title, 'Owl & Cat');
      expect(tester.takeException(), isNull);

      final bad = File('${storage.folder.path}/b.oxs')
        ..writeAsBytesSync(Uint8List.sublistView(_file(), 0, 500));
      final failing = openRecent(context, storage, bad.path);
      await waitUntil(
        tester,
        () => find.textContaining('OXS').evaluate().isNotEmpty,
      );
      await tester.tap(find.text('OK'));
      var isDone = false;
      failing.then((opened) => isDone = opened == null);
      await waitUntil(tester, () => isDone);
      await stopSaving(tester, session!);
    });
  }
}
