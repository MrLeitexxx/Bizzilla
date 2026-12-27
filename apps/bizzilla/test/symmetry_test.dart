import 'dart:math';
import 'dart:ui' show Size;

import 'package:bizzilla/project/draw_shape.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/mirroring.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitch_kind.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));
const _sizes = [Size(1200, 800), Size(360, 720), Size(740, 360)];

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
  session.tools
    ..restriction = null
    ..color = _red
    ..tool = EditTool.draw;
  await tester.pump(const Duration(seconds: 1));
  return session;
}

/// Where a place on the pattern is on screen, with the whole pattern shown.
Offset _at(WidgetTester tester, double x, double y) {
  final view = tester.getRect(find.byType(PhotoView).last);
  final scale = min(view.width / 20, view.height / 12);
  return view.center + Offset(x - 10, y - 6) * scale;
}

Future<void> _choose(WidgetTester tester, String now, String item) async {
  final button = find.byTooltip('Symmetry: $now');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

/// The squares with a full stitch, as column and row.
Set<(int, int)> _squares(ProjectSession session) {
  final pattern = session.tools.pattern;
  return {
    for (var cell = 0; cell < pattern.cells.length; cell++)
      if (pattern.cells[cell] != 0) (cell % 20, cell ~/ 20),
  };
}

void main() {
  for (final size in _sizes) {
    testWidgets('draws on both sides of a middle, $size', (tester) async {
      final session = await _canvas(tester, size: size);
      final tools = session.tools;
      final room = tester.getRect(find.byType(PhotoView).last);
      await _choose(tester, 'Off', 'Both ways');
      expect(tools.mirroring, Mirroring.both);
      expect(tester.getRect(find.byType(PhotoView).last), room);

      await tester.tapAt(_at(tester, 1.5, 2.5));
      await waitUntil(tester, () => tools.settling.isEmpty);
      expect(_squares(session), {(1, 2), (18, 2), (1, 9), (18, 9)});
      tools.undo();
      expect(tools.editor.canUndo, isFalse);

      // Onto the squares in the fifth column.
      await _choose(tester, 'Both ways', 'Left and right');
      await _choose(tester, 'Left and right', 'Move the middle');
      expect(tools.hint, 'Tap or drag to where the middle should be');
      await tester.tapAt(_at(tester, 4.5, 3));
      await tester.pump(const Duration(seconds: 1));
      expect(tools.placingMiddle, isFalse);
      expect(tools.symmetry.x, 9);
      expect(tools.editor.canUndo, isFalse);
      await tester.dragFrom(
        _at(tester, 1.5, 1.5),
        _at(tester, 3.5, 1.5) - _at(tester, 1.5, 1.5),
      );
      await waitUntil(tester, () => tools.settling.isEmpty);
      expect(_squares(session), {
        for (final x in [1, 2, 3, 5, 6, 7]) (x, 1),
      });

      await _choose(tester, 'Left and right', 'Middle of the pattern');
      expect(tools.symmetry.x, 20);
      await _choose(tester, 'Left and right', 'Off');
      expect(tools.mirrors, isFalse);
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  testWidgets('every kind of stitch, shape and eraser is mirrored', (
    tester,
  ) async {
    final session = await _canvas(tester);
    final tools = session.tools..mirroring = Mirroring.sides;
    await tester.pump();
    void drag(double x1, double y1, double x2, double y2) => tools
      ..drag(Offset(x1, y1), Offset(x2, y2))
      ..endDrag();
    bool isEven() {
      final piece = Piece.of(tools.pattern, const Rectangle(0, 0, 20, 12));
      final (a, b) = (piece.pattern, piece.mirrored().pattern);
      return '${a.cells}' == '${b.cells}' &&
          a.partStitches.length == b.partStitches.length &&
          a.partStitches.entries.every(
            (e) => b.partStitches[e.key] == e.value,
          ) &&
          a.backstitches.keys.toSet().containsAll(b.backstitches.keys) &&
          a.ornaments.keys.toSet().containsAll(b.ornaments.keys);
    }

    (int, int, int, int) used() {
      final use = tools.pattern.uses()[_red];
      return use == null
          ? (0, 0, 0, 0)
          : (use.stitches, use.lines, use.knots, use.beads);
    }

    for (final kind in StitchKind.values) {
      tools.replaceColor(_red, null);
      for (final erasing in [false, true]) {
        tools
          ..kind = kind
          ..erasing = erasing;
        final before = used();
        tools.tap(const Offset(2.1, 3.1));
        drag(1.2, 5, 4.2, 5);
        drag(8.2, 7.2, 12.2, 7.2);
        expect(isEven(), isTrue, reason: '$kind $erasing');
        expect(used(), isNot(before), reason: '$kind $erasing');
      }
    }
    tools
      ..erasing = false
      ..kind = StitchKind.full;
    for (final shape in DrawShape.values) {
      tools.shape = shape;
      drag(-1, 0, 6, 4);
      expect(isEven(), isTrue, reason: '$shape');
    }
    // Two separate areas in one step.
    tools
      ..replaceColor(_red, null)
      ..shape = DrawShape.rectangle;
    drag(1, 1, 5, 5);
    final steps = _squares(session).length;
    tools
      ..tool = EditTool.fill
      ..tap(const Offset(3, 3));
    expect(_squares(session), hasLength(steps + 18));
    tools.undo();
    expect(_squares(session), hasLength(steps));
    await waitUntil(tester, () => tools.settling.isEmpty);
    await stopSaving(tester, session);
  });

  testWidgets('a cancelled drag puts the middle back', (tester) async {
    final session = await _canvas(tester);
    final tools = session.tools
      ..mirroring = Mirroring.both
      ..placeMiddle()
      ..drag(const Offset(3, 3), const Offset(50, -4));
    expect((tools.symmetry.x, tools.symmetry.y), (39, 1));
    tools.cancelDrag();
    expect((tools.symmetry.x, tools.symmetry.y), (20, 12));
    expect(tools.placingMiddle, isTrue);
    // Another tool stops it.
    tools.tool = EditTool.fill;
    expect(tools.placingMiddle, isFalse);
    expect(tools.mirrors, isTrue);
    tools.tool = EditTool.move;
    expect(tools.mirrors, isFalse);
    await stopSaving(tester, session);
  });
}
