import 'dart:math';

import 'package:bizzilla/project/area_tool.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));
const _blue = StitchColor(Rgb(0, 0, 255));

Future<ProjectSession> _canvas() async => ProjectSession.blank(
  temporaryStorage(),
  title: 'Test',
  size: const StitchedSize(20, 12),
);

/// The columns and rows of the squares with a colour.
Set<(int, int)> _where(ProjectSession session, StitchColor color) {
  final pattern = session.tools.pattern;
  return {
    for (var cell = 0; cell < pattern.cells.length; cell++)
      if (pattern.colorOf(cell) == color)
        (cell % pattern.width, cell ~/ pattern.width),
  };
}

void main() {
  setUp(() => copiedPiece = null);

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('moves, mirrors, copies and pastes, $size', (tester) async {
      final session = (await tester.runAsync(_canvas))!;
      await showProject(tester, session, size: size);
      await waitUntil(
        tester,
        () => find.byType(PhotoView).evaluate().isNotEmpty,
      );
      final tools = session.tools;
      // An L of three red stitches, with one blue beside it.
      tools.paintEach({21: _red, 41: _red, 61: _red, 62: _blue});
      await waitUntil(tester, () => tools.settling.isEmpty);

      Offset at(double x, double y) {
        final view = tester.getRect(find.byType(PhotoView).last);
        final scale = min(view.width / 20, view.height / 12);
        return view.center + Offset(x - 10, y - 6) * scale;
      }

      Future<void> drag(Offset from, Offset to) async {
        await tester.dragFrom(from, to - from);
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> press(String tooltip) async {
        await tester.ensureVisible(find.byTooltip(tooltip));
        await tester.tap(find.byTooltip(tooltip));
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> place() async {
        await tester.ensureVisible(find.text('Place'));
        await tester.tap(find.text('Place'));
        await waitUntil(tester, () => tools.settling.isEmpty);
      }

      await press('Select, copy and paste');
      await drag(at(1.5, 1.5), at(2.5, 3.5));
      expect(tools.area.area, const Rectangle(1, 1, 2, 3));

      // Move it, and change your mind.
      await drag(at(1.5, 1.5), at(6.5, 2.5));
      expect(tools.area.corner, const Point(6, 2));
      expect(_where(session, _blue), {(2, 3)});
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(seconds: 1));
      expect(tools.area.area, const Rectangle(1, 1, 2, 3));

      await drag(at(1.5, 1.5), at(6.5, 2.5));
      await press('Mirror left and right');
      await place();
      expect(_where(session, _red), {(7, 2), (7, 3), (7, 4)});
      expect(_where(session, _blue), {(6, 4)});
      expect(tools.area.area, const Rectangle(6, 2, 2, 3));

      await press('Copy');
      await press('Paste');
      expect(tools.area.piece, isNotNull);
      await drag(at(10, 6), at(15, 6));
      await place();
      expect(_where(session, _blue), hasLength(2));
      expect(_where(session, _red), hasLength(6));

      await press('Take out the stitches');
      expect(_where(session, _red), hasLength(3));
      for (var i = 0; i < 3; i++) {
        tools.undo();
      }
      expect(_where(session, _red), {(1, 1), (1, 2), (1, 3)});
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  testWidgets('writes text', (tester) async {
    final session = (await tester.runAsync(_canvas))!;
    await showProject(tester, session);
    final tools = session.tools;
    final insert = find.widgetWithText(OutlinedButton, 'Insert');
    bool canInsert() => tester.widget<OutlinedButton>(insert).enabled;
    // It is there whatever the tool is.
    for (final tool in EditTool.values) {
      tools.tool = tool;
      await waitUntil(tester, () => true);
      expect(canInsert(), isTrue);
    }
    tools.tool = EditTool.draw;
    await waitUntil(tester, () => true);
    await tester.tap(insert);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text…'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ħż☃');
    await tester.pump();
    expect(find.textContaining('☃'), findsWidgets);
    expect(find.textContaining('can’t be stitched: ☃'), findsOneWidget);
    await tester.tap(find.text('Use'));
    await tester.pumpAndSettle();
    expect(find.textContaining('then press Place'), findsOneWidget);
    expect(tools.tool, EditTool.select);
    expect(canInsert(), isFalse);
    // What isn't placed yet isn't lost by going on.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await waitUntil(tester, () => tools.settling.isEmpty);
    expect(
      tools.pattern.stitchCounts().values.single,
      writeText('Ħż', _red)!.stitches.nonNulls.length,
    );
    await stopSaving(tester, session);
  });

  test('stitches that are still moving are kept', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final session = await _canvas();
    final tools = session.tools..start();
    tools
      ..paintEach({0: _red})
      ..tool = EditTool.select;
    final area = tools.area
      ..selectAll()
      ..nudge(1, 1);
    expect(_where(session, _red), {(0, 0)});
    // Undo stops the move before it undoes anything else.
    tools.undo();
    expect(area.piece, isNull);
    expect(_where(session, _red), {(0, 0)});
    area.nudge(1, 1);
    tools.tool = EditTool.draw;
    expect(area.piece, isNull);
    expect(_where(session, _red), {(1, 1)});

    // It can't leave the pattern altogether, and what is outside is cut off.
    tools.tool = EditTool.select;
    area
      ..hold(Piece(2, 1, [_blue, _blue]), const Offset(500, 0))
      ..place();
    expect(_where(session, _blue), {(19, 0)});

    // What was copied can go into another project.
    area
      ..selectAll()
      ..copy();
    final other = await _canvas();
    other.tools
      ..start()
      ..area.hold(copiedPiece!, const Offset(10, 6))
      ..area.place();
    expect(_where(other, _blue), {(19, 0)});
    expect(_where(other, _red), {(1, 1)});
    for (final each in [session, other]) {
      await each.storage.autosave.discard(each.project.id);
    }
  });

  test('a second finger takes back the drag', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final session = await _canvas();
    final tools = session.tools
      ..start()
      ..tool = EditTool.select;
    tools
      ..drag(const Offset(2, 2), const Offset(5, 5))
      ..cancelDrag();
    expect(tools.area.area, isNull);
    tools
      ..drag(const Offset(2.5, 2.5), const Offset(5.5, 5.5))
      ..endDrag()
      ..drag(const Offset(3, 3), const Offset(9, 9))
      ..cancelDrag();
    expect(tools.area.area, const Rectangle(2, 2, 4, 4));
    expect(tools.area.piece, isNull);
  });
}
