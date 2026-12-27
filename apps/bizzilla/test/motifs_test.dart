import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bizzilla/project/area_tool.dart';
import 'package:bizzilla/project/motifs.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show encodeOxs;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));
final _thread = StitchColor(
  ThreadList.dmc.withCode('702')!.color,
  ThreadBrand.dmc,
);

/// A piece with one of everything.
Piece _everything() {
  final editor = PatternEditor(StitchPattern.empty(5, 4))
    ..paint([6, 7], _red)
    ..paint([8], _thread)
    ..paintParts({12: 1}, _thread)
    ..drawLines([StitchLine(1, 1, 3, 3)], _red)
    ..putOrnaments([StitchPoint(2.5, 2)], OrnamentKind.bead, _thread);
  return Piece.whole(editor.pattern).trimmed()!;
}

void _expectSame(Piece a, Piece b) {
  expect((a.width, a.height), (b.width, b.height));
  expect(a.stitches, b.stitches);
  expect(a.pattern.uses().map((c, u) => MapEntry(c, '$u')), hasLength(2));
  expect(a.pattern.partStitches.keys, b.pattern.partStitches.keys);
  expect(a.pattern.backstitches.keys, b.pattern.backstitches.keys);
  expect(a.pattern.ornaments.keys, b.pattern.ornaments.keys);
}

Future<ProjectSession> _canvas() async => ProjectSession.blank(
  temporaryStorage(),
  title: 'Test',
  size: const StitchedSize(40, 30),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => copiedPiece = null);

  test('motifs stay on the device', () async {
    final storage = temporaryStorage();
    final motifs = storage.motifs;
    expect(motifs.all, isNull);
    await motifs.load();
    expect(motifs.all, isEmpty);
    await motifs.add('leaf', _everything());
    await motifs.add('Flower: “A/B” ż', BuiltInMotif.flower.piece(_red));
    await motifs.add('Zebra', BuiltInMotif.bird.piece(_red));
    await motifs.rename(motifs.all!.last, 'Bird');
    expect(motifs.all!.map((m) => m.name), ['Bird', 'Flower: “A/B” ż', 'leaf']);

    // A damaged file doesn't hide the others.
    final folder = Directory('${storage.folder.path}/motifs');
    File('${folder.path}/broken.json').writeAsStringSync('{"width": 3');
    File('${folder.path}/empty.json').writeAsStringSync('');
    File('${folder.path}/other.json').writeAsStringSync('[1, 2]');
    File('${folder.path}/bytes.json').writeAsBytesSync([255, 254, 0]);
    final again = Storage(storage.folder).motifs;
    await again.load();
    expect(again.all!.map((m) => m.name), ['Bird', 'Flower: “A/B” ż', 'leaf']);
    _expectSame(again.all!.last.piece, _everything());

    await again.remove(again.all!.first);
    expect(again.all, hasLength(2));
    final last = Motifs(folder);
    await last.load();
    expect(last.all, hasLength(2));
  });

  test('a motif comes back from a file', () async {
    final motif = Motif('1', 'Leaf', _everything());
    final (chart, leftOut) = await readOxs(encodeOxs(motif.chart));
    expect(leftOut, isEmpty);
    expect(chart.title, 'Leaf');
    _expectSame(
      Piece.whole(editorFromChart(chart).pattern).trimmed()!,
      motif.piece,
    );
  });

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('saves a selection and uses it, $size', (tester) async {
      final session = (await tester.runAsync(_canvas))!;
      await showProject(tester, session, size: size);
      final tools = session.tools;
      await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
      tools.paintEach({41: _red, 42: _red, 81: _red});
      tools.area.selectAll();
      await waitUntil(tester, () => tools.settling.isEmpty);

      Future<void> press(String text) async {
        final button = find.text(text).last;
        if (button.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            button,
            100,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tester.ensureVisible(button);
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(button);
        await waitUntil(tester, () => true);
      }

      // On a phone it only has an icon.
      final insert = find.byTooltip('Insert');
      await tester.tap(
        insert.evaluate().isEmpty ? find.text('Insert') : insert,
      );
      await tester.pumpAndSettle();
      await press('Motifs and borders…');
      final motifs = session.storage.motifs;
      await waitUntil(tester, () => motifs.all != null);
      await press('Save the selection…');
      await tester.enterText(find.byType(TextField), 'Corner');
      await press('Save');
      await waitUntil(tester, () => motifs.all!.isNotEmpty);
      // Without the bare fabric around it.
      expect(motifs.all!.single.piece.width, 2);

      await press('Corner');
      expect(find.text('2 × 2 stitches'), findsOneWidget);
      await press('Use');
      expect(tools.area.piece!.stitches, [_red, _red, _red, null]);

      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  testWidgets('puts a border around the selected area', (tester) async {
    final session = (await tester.runAsync(_canvas))!;
    await showProject(tester, session);
    final tools = session.tools;
    await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
    tools
      ..color = _red
      ..restrictTo(ThreadBrand.dmc);
    // The middle of the view is elsewhere.
    final position = const Offset(4.5, 3.5);
    tools.area.drag(position, const Offset(25.5, 24.5));
    tools.area.endDrag();
    await waitUntil(tester, () => true);
    expect(tools.area.area, const Rectangle(4, 3, 22, 22));
    await tester.tap(find.text('Insert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Motifs and borders…'));
    await waitUntil(tester, () => find.text('Zigzag').evaluate().isNotEmpty);
    await tester.tap(find.text('Zigzag'));
    await waitUntil(tester, () => true);
    expect(find.textContaining('Around the selected area'), findsOneWidget);
    expect(find.text('22 × 22 stitches'), findsOneWidget);

    // Two squares from the edge.
    final margin = find.byType(Slider).last;
    await tester.ensureVisible(margin);
    await tester.tap(margin);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('no room for this border'), findsOneWidget);
    final track = tester.getRect(margin).deflate(24);
    await tester.tapAt(Offset(track.left + track.width / 10, track.center.dy));
    await waitUntil(tester, () => true);
    expect(find.text('2 squares from the edge'), findsOneWidget);
    await tester.tap(find.text('Use'));
    await waitUntil(tester, () => true);
    expect(tools.area.corner, const Point(6, 5));
    expect((tools.area.piece!.width, tools.area.piece!.height), (18, 18));

    await tester.tap(find.text('Place'));
    await waitUntil(tester, () => tools.settling.isEmpty);
    final used = tools.pattern.uses();
    expect(used.keys.single.brand, ThreadBrand.dmc);
    expect(tools.pattern.stitchedArea, const Rectangle(6, 5, 18, 18));
    tools.undo();
    expect(tools.pattern.hasStitches, isFalse);
    await stopSaving(tester, session);
  });

  testWidgets('renames and deletes', (tester) async {
    final session = (await tester.runAsync(_canvas))!;
    final motifs = session.storage.motifs;
    var ready = false;
    unawaited(motifs.add('Old', _everything()).then((_) => ready = true));
    await waitUntil(tester, () => ready);
    await showProject(tester, session);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
    await waitUntil(tester, () => true);
    await tester.tap(find.text('Insert'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Motifs and borders…'));
    await waitUntil(tester, () => find.text('Old').evaluate().isNotEmpty);
    // Nothing is selected.
    expect(find.textContaining('first select it'), findsOneWidget);
    await tester.tap(find.byTooltip('More for Old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'New');
    await tester.tap(find.text('Rename'));
    await waitUntil(tester, () => motifs.all!.single.name == 'New');
    await tester.tap(find.byTooltip('More for New'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await waitUntil(tester, () => motifs.all!.isEmpty);
    expect(find.textContaining('haven’t saved any motifs'), findsOneWidget);
    await stopSaving(tester, session);
  });
}
