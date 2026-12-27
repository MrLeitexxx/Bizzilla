import 'dart:math';

import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show BizzillaFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));

Future<ProjectSession> _pattern({StitchedSize? exact}) async {
  final session = await testSession();
  session.choice.count = 5;
  await session.createColors();
  session.squareSize = 4;
  if (exact != null) session.exactSize = exact;
  await session.createPattern(session.project.versions.single);
  session.tools.start();
  return session;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final exact in const [null, StitchedSize(50, 33)]) {
    test('squares remember their part of the photo, $exact', () async {
      final session = await _pattern(exact: exact);
      final tools = session.tools;
      final pattern = tools.image!.pattern!;
      final StitchPattern(:width, :height) = tools.pattern;
      List<List<StitchColor>> photoColors(EditTools tools, int left, int top) =>
          [
            for (final (x, y) in [(5, 6), (12, 9), (20, 18)])
              tools.photoColors((y + top) * tools.pattern.width + x + left),
          ];
      final colors = photoColors(tools, 0, 0);

      tools.resize(const CanvasChange(left: 3, top: -2, right: 1));
      expect(
        (tools.pattern.width, tools.pattern.height),
        (width + 4, height - 2),
      );
      expect(session.right.label, contains('${width + 4} × ${height - 2}'));
      expect(photoColors(tools, 3, -2), colors);
      expect(tools.photoColors(0), isEmpty);

      final file = BizzillaFile.decode((await session.encode()).bytes);
      final saved = file.colorVersions.single.squareVersions.single;
      // For version 1.4, which knows nothing about this.
      expect(saved.exact, isTrue);
      expect(saved.extra, contains('photoSquares'));
      final opened = await ProjectSession.fromProject(
        file.encode(),
        'cat',
        temporaryStorage(),
      );
      expect('${opened.stitchedSize}', '$width × $height');
      final again = opened.tools..start();
      expect(photoColors(again, 3, -2), colors);

      // Added squares have no detail, and the others get what they would have.
      again
        ..mark([0, 3 * (width + 4) + 9])
        ..addDetail();
      expect(again.pattern.colorOf(0), isNull);
      tools
        ..undo()
        ..mark([5 * width + 6])
        ..addDetail();
      expect(
        again.pattern.colorOf(3 * (width + 4) + 9),
        tools.pattern.colorOf(5 * width + 6),
      );

      again
        ..undo()
        ..undo();
      expect((again.pattern.width, again.pattern.height), (width, height));
      final last = BizzillaFile.decode((await opened.encode()).bytes);
      final unchanged = last.colorVersions.single.squareVersions.single;
      expect(unchanged.extra, isNot(contains('photoSquares')));
      expect(unchanged.exact, pattern.exact);
    });
  }

  testWidgets('changes the size with the dialog, and undoes it', (
    tester,
  ) async {
    final session = (await tester.runAsync(
      () => ProjectSession.blank(
        temporaryStorage(),
        title: 'Test',
        size: const StitchedSize(20, 12),
      ),
    ))!;
    await showProject(tester, session);
    await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);
    final tools = session.tools..restriction = null;
    tools.paintEach({
      for (final x in [4, 5, 6]) 3 * 20 + x: _red,
    });
    await waitUntil(tester, () => tools.settling.isEmpty);

    Future<void> open() async {
      await tester.tap(find.byTooltip('Pattern options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Canvas size…'));
      await waitUntil(tester, () => true);
    }

    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await waitUntil(tester, () => true);
    }

    bool canChange() =>
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Change size'),
            )
            .onPressed !=
        null;

    await open();
    expect(canChange(), isFalse);
    expect(find.text('No stitches are cut off.'), findsOneWidget);
    await tester.tap(find.byTooltip('Right: one more'));
    await tester.tap(find.byTooltip('Right: one more'));
    await tester.enterText(find.byType(TextField).first, '-5');
    await tester.pump();
    expect(find.text('Cuts off 1 stitch.'), findsOneWidget);
    expect(find.text('Cut off and change'), findsOneWidget);
    expect(find.textContaining('17 × 12 stitches'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '-20');
    await tester.pump();
    expect(find.textContaining('from 1 to 2000'), findsOneWidget);
    expect(canChange(), isFalse);
    await press('Trim bare fabric');
    expect(find.text('No stitches are cut off.'), findsOneWidget);

    // Whatever was marked or selected belongs to the old squares.
    tools
      ..tool = EditTool.select
      ..area.selectAll()
      ..mark([200]);
    await press('Change size');
    expect((tools.pattern.width, tools.pattern.height), (3, 1));
    expect(tools.pattern.stitchCounts(), {_red: 3});
    expect(tools.area.area, isNull);
    expect(tools.marked, isEmpty);

    await open();
    // There is no bare fabric any more.
    expect(
      tester
          .widget<OutlinedButton>(
            find.ancestor(
              of: find.text('Trim bare fabric'),
              matching: find.bySubtype<OutlinedButton>(),
            ),
          )
          .onPressed,
      isNull,
    );
    await press('Cancel');

    await tester.tap(find.byTooltip('Undo'));
    await waitUntil(tester, () => true);
    expect((tools.pattern.width, tools.pattern.height), (20, 12));
    // Shown completely again, so a tap on the screen hits the right square.
    final view = tester.getRect(find.byType(PhotoView).last);
    final scale = min(view.width / 20, view.height / 12);
    tools
      ..tool = EditTool.draw
      ..color = _red;
    await tester.tapAt(view.center + const Offset(2.5 - 10, 1.5 - 6) * scale);
    await waitUntil(tester, () => tools.settling.isEmpty);
    expect(tools.pattern.colorOf(22), _red);
    await stopSaving(tester, session);
  });

  testWidgets('the photo stays behind its stitches', (tester) async {
    final session = (await tester.runAsync(_pattern))!;
    session.tools.resize(const CanvasChange(left: 10, right: -5));
    await showProject(tester, session);
    await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);

    // Beside each other in the Edit step.
    await tester.tap(find.text('Edit'));
    await waitUntil(tester, () => true);
    await tester.tap(find.byTooltip('Show the photo'));
    await waitUntil(
      tester,
      () => find.byType(PhotoView).evaluate().length == 2,
    );
    final photo = tester.widget<PhotoView>(find.byType(PhotoView).first);
    expect(photo.photoSize, const Size(35, 20));
    expect(photo.covered, const Rect.fromLTWH(10, 0, 30, 20));
    session.tools
      ..restriction = null
      ..color = _red;
    photo.actions.onPick!(const Offset(9.9, 3));
    expect(session.tools.color, _red);
    photo.actions.onPick!(const Offset(10.1, 0));
    expect(session.tools.color.color, session.photo[0]);

    // And in Compare, with room for what was added.
    await tester.tap(find.text('Compare'));
    await waitUntil(tester, () => true);
    final views = tester.widgetList<PhotoView>(find.byType(PhotoView)).toList();
    expect(views, hasLength(2));
    for (final view in views) {
      expect(view.photoSize, const Size(160, 80));
    }
    expect(views.first.covered, const Rect.fromLTWH(40, 0, 120, 80));
    expect(views.last.covered, const Rect.fromLTWH(0, 0, 140, 80));

    // A view of a part that is cut off comes back to what is left.
    views.last.position
      ..zoomTo(20)
      ..moveTo(const Offset(150, 70));
    session.tools.resize(const CanvasChange(left: -10, right: -10));
    await waitUntil(tester, () => true);
    expect(views.last.position.center, const Offset(120, 70));
    await stopSaving(tester, session);
  });
}
