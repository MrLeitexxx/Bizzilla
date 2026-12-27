import 'dart:math';

import 'package:bizzilla/project/draw_shape.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/highlight.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/screens/pattern_screen.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));
const _yellow = StitchColor(Rgb(255, 230, 0));
const _navy = Rgb(30, 42, 74);

Future<ProjectSession> _canvas(
  WidgetTester tester, {
  Size size = const Size(1200, 800),
}) async {
  final session = (await tester.runAsync(
    () => ProjectSession.blank(
      temporaryStorage(),
      title: 'Test',
      size: const StitchedSize(20, 12),
    ),
  ))!;
  await showProject(tester, session, size: size);
  await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);
  return session;
}

/// Where a square is on screen, with the whole pattern shown.
Offset _at(WidgetTester tester, int x, int y) {
  final view = tester.getRect(find.byType(PhotoView).last);
  final scale = min(view.width / 20, view.height / 12);
  return view.center + Offset(x + 0.5 - 10, y + 0.5 - 6) * scale;
}

int _count(ProjectSession session, StitchColor color) =>
    session.tools.pattern.stitchCounts()[color] ?? 0;

/// The colour of a square in a picture.
Future<Rgb> _pixel(
  WidgetTester tester,
  ProjectSession session,
  ProjectImage image,
  int cell, [
  Highlight? highlight,
]) async => (await tester.runAsync(() async {
  final picture = await session.pictureOf(image, highlight);
  final bytes = (await picture.toByteData())!;
  return Rgb(
    bytes.getUint8(cell * 4),
    bytes.getUint8(cell * 4 + 1),
    bytes.getUint8(cell * 4 + 2),
  );
}))!;

void main() {
  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('draws and erases shapes, $size', (tester) async {
      final session = await _canvas(tester, size: size);
      final tools = session.tools
        ..restriction = null
        ..color = _red
        ..tool = EditTool.draw;
      await tester.pump(const Duration(seconds: 1));

      final button = find.byTooltip('Shape: Freehand');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rectangle').last);
      await tester.pumpAndSettle();
      expect(tools.shape, DrawShape.rectangle);

      final gesture = await tester.startGesture(_at(tester, 2, 2));
      await gesture.moveTo(_at(tester, 5, 5));
      await gesture.moveTo(_at(tester, 8, 6));
      await tester.pump();
      expect(find.text('7 × 5 stitches'), findsOneWidget);
      expect(_count(session, _red), 0);
      await gesture.up();
      await waitUntil(tester, () => tools.settling.isEmpty);
      expect(_count(session, _red), 20);

      // The eraser uses shapes too.
      tools
        ..erasing = true
        ..shape = DrawShape.filledOval;
      await tester.pump();
      await tester.dragFrom(
        _at(tester, 1, 1),
        _at(tester, 9, 7) - _at(tester, 1, 1),
      );
      await waitUntil(tester, () => tools.settling.isEmpty);
      expect(_count(session, _red), lessThan(20));

      tools
        ..undo()
        ..undo();
      expect(_count(session, _red), 0);
      expect(tools.editor.canUndo, isFalse);
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  testWidgets('Shift makes shapes even, and the edge cuts them off', (
    tester,
  ) async {
    final session = await _canvas(tester);
    final tools = session.tools
      ..restriction = null
      ..color = _red
      ..tool = EditTool.draw
      ..shape = DrawShape.filledRectangle;
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.dragFrom(
      _at(tester, 3, 3),
      _at(tester, 6, 4) - _at(tester, 3, 3),
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await waitUntil(tester, () => tools.settling.isEmpty);
    expect(_count(session, _red), 16);

    tools
      ..undo()
      ..drag(const Offset(18.5, 10.5), const Offset(30, 30))
      ..endDrag();
    expect(_count(session, _red), 4);

    // A second finger means that the user wanted to zoom.
    tools
      ..undo()
      ..drag(const Offset(1, 1), const Offset(5, 5))
      ..cancelDrag();
    expect(tools.shapeStroke, isEmpty);
    expect(_count(session, _red), 0);
    await stopSaving(tester, session);
  });

  test('lines with Shift are level, upright or slanted', () {
    const from = Point(0, 0);
    for (final (to, end) in const [
      (Point(9, 2), Point(9, 0)),
      (Point(-1, 7), Point(0, 7)),
      (Point(6, -5), Point(6, -6)),
    ]) {
      expect(DrawShape.line.evenEnd(from, to), end);
    }
    expect(
      DrawShape.oval.evenEnd(from, const Point(9, -2)),
      const Point(9, -9),
    );
  });

  testWidgets('highlights one colour in both steps', (tester) async {
    final session = await _canvas(tester);
    final tools = session.tools..restriction = null;
    tools.paintEach({21: _red, 22: _yellow});
    tools.color = _red;
    await waitUntil(tester, () => tools.settling.isEmpty);
    await tester.tap(find.byTooltip('Highlight one colour'));
    await tester.pump(const Duration(seconds: 1));

    final image = tools.image!;
    Future<Rgb> pixel(int cell) =>
        _pixel(tester, session, image, cell, tools.highlight);
    expect(await pixel(21), _red.color);
    expect((await pixel(22)).intensity, greaterThan(690));
    expect(await pixel(0), const Rgb(255, 255, 255));

    // Light colours are shown on dark.
    tools.color = _yellow;
    expect(await pixel(22), _yellow.color);
    expect((await pixel(21)).intensity, lessThan(300));
    expect((await pixel(0)).intensity, lessThan(300));
    // A colour that isn't in the pattern says so.
    tools.color = const StitchColor(Rgb(0, 0, 255));
    await tester.pump();
    expect(find.text('This colour isn’t in the pattern'), findsOneWidget);
    tools.color = _yellow;
    // It changes only what is on the screen.
    expect(await _pixel(tester, session, image, 0), const Rgb(255, 255, 255));

    session.finish(image.pattern!);
    session.openedEdit();
    await tester.pump();
    await tester.tap(find.text('Pattern').last);
    await waitUntil(
      tester,
      () => find.byType(PatternScreen).evaluate().isNotEmpty,
    );
    expect(session.patternTools.highlight, isNull);
    expect(find.text('Tap a stitch to highlight its colour.'), findsOneWidget);
    await tester.tapAt(_at(tester, 1, 1));
    await tester.pump(const Duration(seconds: 1));
    expect(session.patternTools.selected!.color, _red.color.value);
    expect(session.patternTools.highlight, isNotNull);
    expect(find.text('Tap a stitch to highlight its colour.'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
    expect(session.patternTools.highlight, isNull);
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });

  testWidgets('chooses the colour of the fabric', (tester) async {
    final session = await _canvas(tester);
    final tools = session.tools..restriction = null;
    tools.paintEach({21: _red});
    await waitUntil(tester, () => tools.settling.isEmpty);
    session.finish(tools.image!.pattern!);
    session.hasChanges = false;

    await tester.tap(find.byTooltip('Pattern options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fabric colour…'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Navy'));
    await tester.pump();
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(tools.fabricColor, _navy);
    expect(session.hasChanges, isTrue);
    expect(await _pixel(tester, session, tools.image!, 0), _navy);
    // The stitches are the same, so there is nothing to update.
    final finished = session.project.versions.single.patterns.single.patterns;
    expect(finished.single.chart.fabric.color, _navy.value);
    session.patternTools.start();
    expect(session.patternTools.isOutdated, isFalse);

    // It is still there after saving and opening, and for the next pattern.
    final opened = (await tester.runAsync(() async {
      final file = await session.encode();
      return ProjectSession.fromProject(
        file.bytes,
        'Test.bizzilla',
        temporaryStorage(),
      );
    }))!;
    final pattern = opened.project.versions.single.patterns.single;
    expect(pattern.fabricColor, _navy);
    expect(opened.project.fabricColor, _navy);
    expect(opened.finish(pattern).chart.fabric.color, _navy.value);
    await stopSaving(tester, opened);
    await stopSaving(tester, session);
  });
}
