import 'dart:async';

import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/widgets/color_names.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

/// A session with a pattern of 20 × 13 stitches, on the edit screen.
Future<ProjectSession> _edit(
  WidgetTester tester, {
  Size size = const Size(1300, 800),
}) async {
  final session = (await tester.runAsync(() async {
    final session = await testSession();
    session.choice.count = 12;
    await session.createColors();
    await session.createPattern(session.project.versions.single);
    return session;
  }))!;
  await showProject(tester, session, size: size);
  await tester.tap(find.text('Edit').last);
  await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);
  addTearDown(() => session.storage.autosave.discard(session.project.id));
  return session;
}

/// Where the middle of a square is on screen, with the whole pattern shown.
Offset _at(WidgetTester tester, int x, int y) {
  final view = tester.getRect(find.byType(PhotoView).last);
  final scale = [
    view.width / 20,
    view.height / 13,
  ].reduce((a, b) => a < b ? a : b);
  return view.center + Offset(x + 0.5 - 10, y + 0.5 - 6.5) * scale;
}

Future<void> _tool(WidgetTester tester, EditTool tool) async {
  await tester.tap(find.byTooltip(tool.label));
  await tester.pump(const Duration(seconds: 1));
}

const _red = StitchColor(Rgb(255, 0, 0));

void main() {
  for (final (name, size) in [
    ('PC', const Size(1300, 800)),
    ('phone', const Size(360, 720)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    testWidgets('draws, fills and undoes on a $name', (tester) async {
      final session = await _edit(tester, size: size);
      final tools = session.tools
        ..restriction = null
        ..color = _red;
      final before = [...tools.pattern.cells];

      await _tool(tester, EditTool.draw);
      await tester.dragFrom(
        _at(tester, 2, 3),
        _at(tester, 7, 3) - _at(tester, 2, 3),
        kind: name == 'PC' ? PointerDeviceKind.mouse : PointerDeviceKind.touch,
      );
      await waitUntil(tester, () => tools.settling.isEmpty);
      expect(
        [
          for (var x = 0; x < 20; x++)
            if (tools.pattern.colorOf(60 + x) == _red) x,
        ],
        [2, 3, 4, 5, 6, 7],
      );

      await _tool(tester, EditTool.fill);
      tools.color = const StitchColor(Rgb(0, 0, 255));
      await tester.tapAt(_at(tester, 5, 3));
      await tester.pump(const Duration(seconds: 1));
      expect(tools.pattern.stitchCounts()[tools.color], 6);
      expect(tools.pattern.stitchCounts()[_red], isNull);

      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('Undo'));
        await tester.pump();
      }
      expect(tools.pattern.cells, before);
      expect(tools.editor.canUndo, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a second finger zooms instead of drawing', (tester) async {
    final session = await _edit(tester);
    await _tool(tester, EditTool.draw);
    final before = [...session.tools.pattern.cells];
    final first = await tester.startGesture(_at(tester, 5, 5));
    await first.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(session.tools.stroke, isNotEmpty);
    final second = await tester.startGesture(_at(tester, 10, 8));
    await second.moveBy(const Offset(80, 80));
    await tester.pump();
    expect(session.tools.stroke, isEmpty);
    await second.up();
    await first.up();
    await tester.pump(const Duration(seconds: 1));
    expect(session.tools.pattern.cells, before);
    expect(session.tools.editor.canUndo, isFalse);
  });

  testWidgets('marks squares, erases marks and adds detail', (tester) async {
    final session = await _edit(tester);
    final tools = session.tools;
    await _tool(tester, EditTool.detail);
    await tester.dragFrom(
      _at(tester, 1, 1),
      _at(tester, 6, 1) - _at(tester, 1, 1),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(tools.marked, {21, 22, 23, 24, 25, 26});
    // The right button removes marks, by dragging or clicking.
    await tester.dragFrom(
      _at(tester, 5, 1),
      _at(tester, 7, 1) - _at(tester, 5, 1),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.tapAt(
      _at(tester, 1, 1),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pump();
    expect(tools.marked, {22, 23, 24});
    await tester.tap(find.text('Add detail'));
    await tester.pump(const Duration(seconds: 1));
    expect(tools.marked, isEmpty);
    for (final cell in tools.editor.done.expand((edit) => edit.cells)) {
      expect({22, 23, 24}, contains(cell));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('picks up colours with the right button and a long press', (
    tester,
  ) async {
    final session = await _edit(tester);
    final tools = session.tools;
    await _tool(tester, EditTool.draw);
    final before = [...tools.pattern.cells];
    await tester.tapAt(
      _at(tester, 19, 12),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pump();
    expect(tools.color, tools.pattern.colorOf(12 * 20 + 19));
    await tester.longPressAt(_at(tester, 0, 0));
    await tester.pump();
    expect(tools.color, tools.pattern.colorOf(0));
    expect(tools.pattern.cells, before);

    // The chooser then offers the photo's colours in that square.
    await tester.tap(find.text(describeColor(tools.color)).last);
    await tester.pumpAndSettle();
    expect(find.text('This square in the photo'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('chooses a colour from the square under the middle button', (
    tester,
  ) async {
    final session = await _edit(tester);
    await tester.tapAt(
      _at(tester, 4, 4),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('This square in the photo'), findsOneWidget);

    await tester.tap(find.text('This square in the photo'));
    await tester.pump(const Duration(seconds: 1));
    // This photo used DMC threads, so there is nothing else to choose from.
    expect(find.text('Anchor threads'), findsNothing);
    expect(find.text('Any colour'), findsNothing);
    await tester.tap(find.text('DMC threads').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), '310');
    await tester.pump();
    await tester.tap(find.text('310').last);
    await tester.pump();
    await tester.tap(find.text('Use'));
    await tester.pump(const Duration(seconds: 1));
    expect(session.tools.color.thread!.code, '310');
    expect(tester.takeException(), isNull);
  });

  testWidgets('finds a Madeira thread without its first zero', (tester) async {
    final session = await _edit(tester);
    session.tools.restriction = ThreadBrand.madeira;
    await tester.pump();
    await tester.tapAt(
      _at(tester, 4, 4),
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('This square in the photo'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('DMC threads'), findsNothing);
    await tester.tap(find.text('Madeira threads').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), '210');
    await tester.pump();
    await tester.tap(find.text('0210').last);
    await tester.pump();
    await tester.tap(find.text('Use'));
    await tester.pump(const Duration(seconds: 1));
    expect('${session.tools.color.thread}', 'Madeira 0210');
    expect(tester.takeException(), isNull);
  });

  testWidgets('replaces rare colours', (tester) async {
    final session = await _edit(tester);
    final tools = session.tools;
    await tester.runAsync(() async {
      session.editPattern(tools.image!, (editor) => editor.paint([0, 1], _red));
    });
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Replace rare colours…'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 stitches, becomes'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Replace'));
    await tester.pump(const Duration(seconds: 1));
    expect(tools.pattern.stitchCounts()[_red], isNull);
    tools.undo();
    expect(tools.pattern.stitchCounts()[_red], 2);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('removes single stitches after showing how it looks', (
    tester,
  ) async {
    final session = await _edit(tester);
    final tools = session.tools;
    await tester.runAsync(() async {
      session.editPattern(
        tools.image!,
        (editor) => editor.paint(List.generate(20 * 13, (i) => i), _red),
      );
      const similar = StitchColor(Rgb(240, 10, 10));
      const different = StitchColor(Rgb(255, 255, 255));
      session
        ..editPattern(
          tools.image!,
          (editor) => editor.paint([45, 90, 91], similar),
        )
        ..editPattern(tools.image!, (editor) => editor.paint([130], different));
    });
    final before = [...tools.pattern.cells];
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Remove single stitches…'));
    await waitUntil(
      tester,
      () => find.text('1 stitch changes').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('Keep details'));
    await waitUntil(
      tester,
      () => find.text('2 stitches change').evaluate().isNotEmpty,
    );
    await tester.drag(find.byType(Slider), const Offset(300, 0));
    await waitUntil(
      tester,
      () => find.text('4 stitches change').evaluate().isNotEmpty,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
    await waitUntil(tester, () => find.byType(Slider).evaluate().isEmpty);
    expect(tools.pattern.stitchCounts(), {_red: 20 * 13});
    tools.undo();
    expect(tools.pattern.cells, before);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keyboard shortcuts work', (tester) async {
    final session = await _edit(tester);
    final tools = session.tools;
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    expect(tools.tool, EditTool.draw);
    final grid = tools.showGrid;
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    expect(tools.showGrid, !grid);
    tools
      ..restriction = null
      ..color = _red
      ..tap(const Offset(1.5, 0.5));
    await tester.pump();
    expect(tools.pattern.colorOf(1), _red);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    expect(tools.pattern.colorOf(1), isNot(_red));
    await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    expect(tools.pattern.colorOf(1), _red);
    await tester.pump(const Duration(seconds: 1));
  });

  test('a restriction changes the colour to the nearest thread', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final session = await testSession();
    session.choice.count = 5;
    await session.createColors();
    await session.createPattern(session.project.versions.single);
    final tools = session.tools..start();
    expect(tools.restriction, ThreadBrand.dmc);
    tools.restriction = ThreadBrand.anchor;
    expect(tools.color.brand, ThreadBrand.anchor);
    expect(tools.color.thread, isNotNull);
    expect(
      tools.photoColors(0),
      everyElement(
        isA<StitchColor>().having((c) => c.brand, 'brand', ThreadBrand.anchor),
      ),
    );
    unawaited(session.storage.autosave.discard(session.project.id));
  });
}
