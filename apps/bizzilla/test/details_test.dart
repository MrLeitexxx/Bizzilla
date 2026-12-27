import 'dart:math';

import 'package:bizzilla/project/area_tool.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitch_kind.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/screens/edit_screen.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:bizzilla/widgets/stage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));
const _green = StitchColor(Rgb(0, 200, 0));
const _blue = StitchColor(Rgb(0, 0, 255));

Future<ProjectSession> _canvas() async => ProjectSession.blank(
  temporaryStorage(),
  title: 'Test',
  size: const StitchedSize(20, 12),
);

void main() {
  setUp(() => copiedPiece = null);

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('draws part stitches and lines, $size', (tester) async {
      final session = (await tester.runAsync(_canvas))!;
      await showProject(tester, session, size: size);
      await waitUntil(
        tester,
        () => find.byType(PhotoView).evaluate().isNotEmpty,
      );
      final tools = session.tools;
      Offset at(double x, double y) {
        final view = tester.getRect(find.byType(PhotoView).last);
        final scale = min(view.width / 20, view.height / 12);
        return view.center + Offset(x - 10, y - 6) * scale;
      }

      Future<void> drag(Offset from, Offset to) async {
        await tester.dragFrom(from, to - from);
        await waitUntil(tester, () => tools.settling.isEmpty);
      }

      Future<void> tap(Offset point) async {
        await tester.tapAt(point);
        await waitUntil(tester, () => tools.settling.isEmpty);
      }

      Future<void> choose(StitchKind kind) async {
        final menu = find.byTooltip('Stitch: ${tools.kind.label}');
        if (menu.evaluate().isEmpty) {
          await tester.ensureVisible(find.byTooltip(kind.label));
          await tester.tap(find.byTooltip(kind.label));
        } else {
          // There is no room for the buttons.
          await tester.ensureVisible(menu);
          await tester.tap(menu);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          await tester.tap(find.text(kind.label).last);
        }
        await tester.pump(const Duration(seconds: 1));
        expect(tools.kind, kind);
      }

      tools
        ..tool = EditTool.draw
        ..color = _red;
      await tester.pump();
      List<PartStitch> parts(int x, int y) =>
          tools.pattern.partStitches[y * 20 + x]?.stitches ?? const [];

      await choose(StitchKind.quarter);
      await tap(at(3.75, 2.25));
      expect(parts(3, 2).single.corners, 1 << topRight);
      await choose(StitchKind.half);
      await tap(at(5.25, 2.75));
      expect(parts(5, 2).single.corners, PartStitch.slash);
      // They all face like the first.
      await choose(StitchKind.threeQuarter);
      await drag(at(8.25, 4.25), at(11.75, 4.6));
      for (var x = 8; x < 12; x++) {
        expect(parts(x, 4).single.corners, 15 & ~(1 << bottomRight));
      }

      await choose(StitchKind.line);
      expect(find.textContaining('from one corner'), findsOneWidget);
      await drag(at(2.1, 6.2), at(6.2, 6.1));
      expect(tools.pattern.backstitches.keys.toSet(), {
        for (var x = 2; x < 6; x++) StitchLine(x, 6, x + 1, 6),
      });
      await tester.ensureVisible(find.text('Eraser'));
      await tester.tap(find.text('Eraser'));
      await tester.pump(const Duration(seconds: 1));
      await tap(at(3.5, 6.1));
      expect(tools.pattern.backstitches, hasLength(3));
      await drag(at(1.5, 6), at(6.5, 6));
      expect(tools.pattern.backstitches, isEmpty);
      tools.undo();
      expect(tools.pattern.backstitches, hasLength(3));

      tools.erasing = false;
      await tester.pump();
      await choose(StitchKind.knot);
      expect(find.textContaining('Tap the middle'), findsOneWidget);
      await tap(at(4.1, 8.4));
      await tap(at(19.95, 11.9));
      await choose(StitchKind.bead);
      // It goes where the user lets go.
      await drag(at(8, 8), at(12.55, 8.95));
      expect(tools.pattern.ornaments, {
        StitchPoint(4, 8.5): isA<Ornament>().having(
          (o) => o.kind,
          'kind',
          OrnamentKind.knot,
        ),
        StitchPoint(20, 12): isA<Ornament>(),
        StitchPoint(12.5, 9): isA<Ornament>().having(
          (o) => o.kind,
          'kind',
          OrnamentKind.bead,
        ),
      });
      // The eraser takes both, but no lines.
      tools.erasing = true;
      await tester.pump();
      expect(find.textContaining('Tap a knot'), findsOneWidget);
      await tap(at(4.1, 8.6));
      expect(tools.pattern.ornaments, hasLength(2));
      await drag(at(10.5, 9), at(14.5, 9));
      expect(tools.pattern.ornaments.keys, [StitchPoint(20, 12)]);
      await drag(at(1.5, 6), at(6.5, 6));
      expect(tools.pattern.backstitches, hasLength(3));
      tools.undo();
      expect(tools.pattern.ornaments, hasLength(2));
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('the tools fit and can be read, $size', (tester) async {
      final handle = tester.ensureSemantics();
      final session = (await tester.runAsync(finishedSession))!;
      for (final (language, scale) in [('it', 1.0), ('it', 2.0), ('en', 2.0)]) {
        await showScreen(
          tester,
          Scaffold(body: EditScreen(session, Stage())),
          size: size,
          language: language,
          textScale: scale,
        );
        for (final tool in EditTool.values) {
          for (final kind in [
            if (tool == EditTool.draw)
              ...StitchKind.values
            else
              StitchKind.full,
          ]) {
            session.tools
              ..tool = tool
              ..kind = kind;
            await waitUntil(tester, () => true);
            expect(tester.takeException(), isNull, reason: '$tool $kind');
          }
        }
        session.tools.tool = EditTool.draw;
        await waitUntil(tester, () => true);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      await stopSaving(tester, session);
      handle.dispose();
    });
  }

  for (final size in const [Size(1200, 800), Size(360, 720)]) {
    testWidgets('the text never changes the room for the pattern, $size', (
      tester,
    ) async {
      final session = (await tester.runAsync(_canvas))!;
      for (final (language, scale) in [('en', 1.0), ('it', 1.0), ('en', 1.5)]) {
        await showScreen(
          tester,
          Scaffold(body: EditScreen(session, Stage())),
          size: size,
          language: language,
          textScale: scale,
        );
        await waitUntil(
          tester,
          () => find.byType(PhotoView).evaluate().isNotEmpty,
        );
        final tools = session.tools..tool = EditTool.draw;
        final heights = <double>{};
        for (final kind in StitchKind.values) {
          for (final erasing in [false, true]) {
            tools
              ..kind = kind
              ..erasing = erasing;
            await tester.pump();
            heights.add(tester.getSize(find.byType(PhotoView).last).height);
          }
        }
        for (final tool in [EditTool.draw, EditTool.fill]) {
          tools.tool = tool;
          final byColor = <double>{};
          for (final color in [
            _red,
            // One with a long name.
            StitchColor(
              ThreadList.of(ThreadBrand.dmc).closestTo(_blue.color).color,
              ThreadBrand.dmc,
            ),
          ]) {
            tools.color = color;
            await tester.pump();
            byColor.add(tester.getSize(find.byType(PhotoView).last).height);
          }
          expect(byColor, hasLength(1), reason: '$tool $language $scale');
        }
        expect(heights, hasLength(1), reason: '$language $scale');
      }
      await stopSaving(tester, session);
    });
  }

  test('a line goes from corner to corner', () {
    expect(linesBetween(const Point(0, 0), const Point(3, 0)), hasLength(3));
    expect(linesBetween(const Point(4, 4), const Point(0, 2)), [
      StitchLine(4, 4, 2, 3),
      StitchLine(2, 3, 0, 2),
    ]);
    expect(linesBetween(const Point(1, 1), const Point(4, 3)), hasLength(1));
    expect(linesBetween(const Point(1, 1), const Point(1, 1)), isEmpty);
  });

  test('picks up and replaces what is under the pointer', () async {
    final session = await _canvas();
    final tools = session.tools..start();
    session.editPattern(
      tools.image!,
      (editor) =>
          editor.paint([21], _red) &&
          editor.paintParts({21: 1 << topRight}, _blue) &&
          editor.drawLines([StitchLine(5, 5, 6, 5)], _blue) &&
          editor.putOrnament(StitchPoint(1.5, 1.5), OrnamentKind.knot, _green),
    );
    expect(tools.colorAt(const Offset(1.4, 1.6)), _green);
    expect(tools.colorAt(const Offset(1.2, 1.2)), _red);
    expect(tools.colorAt(const Offset(1.8, 1.2)), _blue);
    expect(tools.colorAt(const Offset(5.5, 5.05)), _blue);
    expect(tools.colorAt(const Offset(5.5, 5.5)), isNull);
    tools
      ..tool = EditTool.replace
      ..color = _red
      ..tap(const Offset(5.5, 5));
    expect(tools.pattern.uses().keys, [_red, _green]);
    tools.tap(const Offset(1.5, 1.5));
    expect(tools.pattern.uses().keys, [_red]);
    expect(tools.pattern.ornaments, hasLength(1));
    expect(tools.pattern.partStitches, isEmpty);
    // Selecting takes them along.
    tools
      ..tool = EditTool.select
      ..area.drag(const Offset(5.5, 5.5), const Offset(5.6, 5.6))
      ..endDrag()
      ..area.nudge(0, 2)
      ..area.place();
    expect(tools.pattern.backstitches.keys, [StitchLine(5, 7, 6, 7)]);
  });

  testWidgets('shows them in the pattern', (tester) async {
    final session = (await tester.runAsync(_canvas))!;
    session.tools.start();
    session.editPattern(
      session.tools.image!,
      (editor) =>
          editor.paint([21, 22], _red) &&
          editor.paintParts({23: PartStitch.slash}, _red) &&
          editor.drawLines(
            linesBetween(const Point(1, 1), const Point(4, 1)),
            _blue,
          ) &&
          editor.putOrnament(StitchPoint(5, 5), OrnamentKind.knot, _blue) &&
          editor.putOrnament(StitchPoint(6, 5), OrnamentKind.bead, _green),
    );
    await showProject(tester, session);
    await waitUntil(tester, () => true);
    await tester.tap(find.text('Pattern'));
    await waitUntil(
      tester,
      () => find.text('Make the pattern').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('Make the pattern'));
    await waitUntil(
      tester,
      () => find.textContaining('3 stitches').evaluate().isNotEmpty,
    );
    expect(
      find.textContaining('3 backstitches, 1 French knot, about 1 skein'),
      findsOneWidget,
    );
    // Beads need no thread.
    expect(find.text('1 bead'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });
}
