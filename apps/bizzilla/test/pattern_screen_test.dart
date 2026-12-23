import 'dart:async';

import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/widgets/mini_map.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:bizzilla/widgets/symbols.dart';
import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));

Future<ProjectSession> _session() async {
  final session = await testSession();
  session.choice.count = 12;
  await session.createColors();
  await session.createPattern(session.project.versions.single);
  return session;
}

/// A session with a pattern of 20 × 13 stitches, on the pattern screen.
Future<ProjectSession> _show(
  WidgetTester tester, {
  Size size = const Size(1300, 800),
}) async {
  final session = (await tester.runAsync(_session))!;
  await showProject(tester, session, size: size);
  // The pattern can only be opened after Edit.
  await tester.tap(find.text('Edit').last);
  await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);
  await tester.tap(find.text('Pattern').last);
  await waitUntil(tester, () => find.byType(PhotoView).evaluate().isNotEmpty);
  addTearDown(() => session.storage.autosave.discard(session.project.id));
  return session;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (name, size) in [
    ('PC', const Size(1300, 800)),
    ('phone', const Size(360, 720)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    testWidgets('makes a pattern and changes a symbol on a $name', (
      tester,
    ) async {
      final session = await _show(tester, size: size);
      final tools = session.patternTools;
      await _tap(tester, find.text('Make the pattern'));
      expect(tools.image!.label, startsWith('1.1.1: 20 × 13, '));
      expect(session.project.versions.single.patterns.single.patterns, [
        tools.finished,
      ]);
      await waitUntil(tester, () => true);

      // Point at a square, and change its symbol.
      await tester.tapAt(tester.getCenter(find.byType(PhotoView)));
      await tester.pump(const Duration(seconds: 1));
      final cell = tools.chart!.cells[6 * 20 + 10];
      expect(tools.selected!.cell, cell);
      final before = tools.symbolOf(cell);
      await _tap(
        tester,
        find.widgetWithText(OutlinedButton, '${tools.selected}'),
      );
      await _tap(
        tester,
        find
            .descendant(
              of: find.byType(GridView),
              matching: find.byType(SymbolBox),
            )
            .first,
      );
      final after = tools.symbolOf(cell);
      expect(after, isNot(before));
      await _tap(tester, find.byTooltip('Undo'));
      expect(tools.symbolOf(cell), before);
      await _tap(tester, find.byTooltip('Redo'));
      expect(tools.symbolOf(cell), after);

      if (name != 'PC') {
        await _tap(tester, find.text('Threads'));
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('${tools.threads.first}'),
          ),
          findsOneWidget,
        );
      }
    });
  }

  testWidgets('offers to update when the stitches change', (tester) async {
    final session = await _show(tester);
    final tools = session.patternTools;
    await _tap(tester, find.text('Make the pattern'));
    final id = tools.chart!.id;
    final symbols = {
      for (final thread in tools.threads)
        thread.color: tools.symbolOf(thread.cell),
    };

    void edit(StitchColor color, int cell) => session.editPattern(
      session.right,
      (editor) => editor.paint([cell], color),
    );
    Future<void> comeBack() async {
      await _tap(tester, find.text('Compare').last);
      await _tap(tester, find.text('Pattern').last);
      await waitUntil(tester, () => true);
    }

    edit(_red, 0);
    await comeBack();
    await _tap(tester, find.text('Update'));
    expect(find.text('Update'), findsNothing);
    expect(tools.chart!.id, id);
    expect(tools.threads.map((t) => t.color), contains(0xff0000));
    for (final thread in tools.threads) {
      if (symbols[thread.color] case final symbol?) {
        expect(tools.symbolOf(thread.cell), symbol);
      }
    }

    edit(_red, 1);
    await comeBack();
    await _tap(tester, find.text('Keep both'));
    expect(tools.image!.label, startsWith('1.1.2'));
    expect(tools.chart!.id, isNot(id));
    expect(tools.images, hasLength(2));

    await _tap(tester, find.byTooltip('Pattern options'));
    await _tap(tester, find.text('Delete…'));
    await _tap(tester, find.text('Delete'));
    expect(tools.images.single.id, id);
    expect(tools.isOutdated, isTrue);
  });

  testWidgets('the overview moves the pattern', (tester) async {
    await _show(tester);
    await _tap(tester, find.text('Make the pattern'));
    await waitUntil(tester, () => find.byType(MiniMap).evaluate().isNotEmpty);
    final position = tester.widget<PhotoView>(find.byType(PhotoView)).position;
    const size = Size(20, 13);
    expect(position.visiblePart(size), isNull);
    position.zoomTo(200);
    await tester.pump();
    final map = tester.getRect(find.byType(MiniMap));
    await tester.tapAt(map.topLeft + const Offset(8, 8));
    await tester.pump(const Duration(seconds: 1));
    final visible = position.visiblePart(size)!;
    expect(visible.topLeft, Offset.zero);
    expect(visible.right, lessThan(10));
  });

  testWidgets('chooses what the PDF looks like', (tester) async {
    for (final size in const [Size(1300, 800), Size(360, 720)]) {
      final session = await _show(tester, size: size);
      await _tap(tester, find.text('Make the pattern'));
      await _tap(tester, find.text('Export…'));
      await _tap(tester, find.text('PDF'));
      expect(
        find.text('Stitches across a page: 20 (symbols of 5.6 mm)'),
        findsOneWidget,
      );
      expect(find.text('4 pages'), findsOneWidget);
      await _tap(tester, find.byTooltip('Insert a licence'));
      await _tap(tester, find.text('CC BY 4.0'));
      expect(find.textContaining('Attribution 4.0'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpWidget(const SizedBox());
      await waitUntil(tester, () => true);
      expect(session.patternTools.finished, isNotNull);
    }
  });

  test('saves finished patterns, and only raises changed revisions', () async {
    final session = await _session();
    final square = session.right.pattern!;
    final finished = session.finish(square);
    session.changeChart(
      finished,
      changeSymbol(finished.chart, 0, StitchSymbol.all[99]),
    );
    final encoded = await session.encode();
    await session.markSaved('${session.storage.folder.path}/a', encoded);
    // Another chart, so this one's revision stays.
    session.finish(square, like: finished);

    final file = BizzillaFile.decode((await session.encode()).bytes);
    final patterns = file.colorVersions.single.squareVersions.single.patterns;
    expect(patterns.map((p) => p.number), [1, 2]);
    final charts = {for (final chart in file.charts) chart.id: chart};
    final [first, second] = [for (final p in patterns) charts[p.chartId]!];
    expect(first.revision, 1);
    expect(first.stage, ChartStage.pattern);
    expect(first.title, 'Cat');
    expect(first.palette[0].symbol!.id, StitchSymbol.all[99].id);
    expect(second.palette[0].symbol!.id, StitchSymbol.all[99].id);

    session.changeChart(
      finished,
      changeSymbol(finished.chart, 0, StitchSymbol.all[98]),
    );
    final again = BizzillaFile.decode((await session.encode()).bytes);
    expect(again.charts.firstWhere((c) => c.id == first.id).revision, 2);

    final opened = await ProjectSession.fromProject(
      encoded.bytes,
      'a.bizzilla',
      temporaryStorage(),
    );
    final tools = opened.patternTools..start();
    expect(tools.image!.label, startsWith('1.1.1'));
    expect(tools.isOutdated, isFalse);
    expect(tools.symbolOf(1), StitchSymbol.all[99]);
    unawaited(session.storage.autosave.discard(session.project.id));
  });
}
