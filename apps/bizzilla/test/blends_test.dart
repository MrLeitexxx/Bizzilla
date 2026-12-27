import 'package:bizzilla/export/threads_in_use.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/project.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/shopping_list.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/screens/color_chooser.dart';
import 'package:bizzilla/widgets/color_names.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show encodeOxs;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

Thread _dmc(String code) => ThreadList.dmc.withCode(code)!;
final _blend = blendOf(_dmc('310'), _dmc('3799'));
StitchColor _plain(String code) =>
    StitchColor(_dmc(code).color, ThreadBrand.dmc);

Future<ProjectSession> _canvas() async => ProjectSession.blank(
  temporaryStorage(),
  title: 'Test',
  size: const StitchedSize(30, 20),
  brand: ThreadBrand.dmc,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a photo gets blends of its own threads, which are saved', () async {
    final session = await testSession();
    session.choice
      ..count = 12
      ..blends = 6;
    await session.createColors();
    final version = session.project.versions.single;
    expect(version.blends, hasLength(6));
    expect(version.colors, hasLength(18));
    expect(session.right.label, contains('12 DMC colours, 6 blends'));
    await session.createPattern(version);
    final pattern = version.patterns.single;
    final blends = pattern.editor.pattern.palette
        .where((color) => threadsOfBlend(color) != null)
        .toSet();
    expect(blends, isNotEmpty);
    expect(version.blends.values, containsAll(blends));
    final finished = session.finish(pattern);

    final again = await ProjectSession.fromProject(
      (await session.encode()).bytes,
      'Cat',
      session.storage,
    );
    final read = again.project.versions.single;
    expect(read.blends, version.blends);
    expect(
      read.patterns.single.editor.pattern.uses().keys.toSet(),
      pattern.editor.pattern.uses().keys.toSet(),
    );
    // It is remembered, but free colours have no threads to blend.
    expect(again.choice.blends, 6);
    again.choice.brand = null;
    expect(again.choice.blends, 0);

    // Everything else that uses the threads.
    final chart = finished.chart;
    final (needed, _) = needsOf(chart);
    expect(needed.every((thread) => thread.brand == ThreadBrand.dmc), isTrue);
    expect({for (final n in needed) n.code}, hasLength(needed.length));
    final listed = threadsInUse(chart).where((t) => t.threadCount == 2);
    expect(listed, hasLength(blends.length));
    expect(listed.first.number, matches(r'^DMC \w+ \+ DMC \w+$'));
    final (oxs, leftOut) = await readOxs(encodeOxs(chart));
    expect(leftOut, isEmpty);
    expect(
      editorFromChart(oxs).pattern.uses().keys.toSet(),
      editorFromChart(chart).pattern.uses().keys.toSet(),
    );
  });

  test('damaged blends are left out', () {
    final colors = [
      for (final code in ['310', '3799', '321']) _dmc(code).color,
    ];
    for (final saved in <Object?>[
      null,
      'x',
      [1],
      {
        'a': ['310', '3799'],
        '-1': ['310', '3799'],
        '9999': ['310', '3799'],
        '0': ['310'],
        '1': ['310', 'zz'],
        '2': 3,
      },
    ]) {
      final version = PhotoColors(
        number: 1,
        brand: 'DMC',
        colors: colors,
        extra: {'blends': saved},
      );
      expect(version.blends, isEmpty);
    }
  });

  test('the brand allows a blend of its threads', () async {
    final session = await _canvas();
    final tools = session.tools..start();
    tools.color = _blend;
    expect(tools.color, _blend);
    expect(describeColor(_blend), 'DMC 310 + 3799');
    tools.restrictTo(ThreadBrand.anchor);
    expect(tools.color.brand, ThreadBrand.anchor);
    // Only with threads that the user has.
    session.storage.myThreads.add(ThreadBrand.dmc, '310');
    tools
      ..restrictTo(ThreadBrand.dmc, onlyMine: true)
      ..color = _blend;
    expect(tools.color.thread, _dmc('310'));
    session.storage.myThreads.add(ThreadBrand.dmc, '3799');
    tools.color = _blend;
    expect(tools.color, _blend);
    await session.storage.set('test', true);
  });

  testWidgets('makes a blend by hand, and stitches with it', (tester) async {
    final session = (await tester.runAsync(_canvas))!;
    await showProject(tester, session);
    final tools = session.tools
      ..tool = EditTool.draw
      ..color = _plain('321');
    await waitUntil(tester, () => true);
    await tester.tap(find.text('DMC 321 Red').last);
    await waitUntil(tester, () => true);
    await tester.tap(find.byType(DropdownButtonFormField<ColorSource>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A blend of two threads').last);
    await waitUntil(tester, () => true);
    // At first the nearest to the colour that was there.
    expect(find.textContaining(RegExp(r'^DMC \w+ \+ \w+$')), findsOneWidget);

    Future<void> choose(String slot, String code) async {
      await tester.tap(find.byTooltip(slot));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), code);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(code).last);
      await tester.pump(const Duration(milliseconds: 300));
    }

    await choose('Second thread', '3799');
    await choose('First thread', '310');
    expect(find.text('DMC 310 + 3799'), findsOneWidget);
    await tester.tap(find.text('Use'));
    await waitUntil(tester, () => true);
    expect(tools.color, _blend);
    tools.paintEach({0: _blend, 1: _blend, 2: _plain('310')});
    await waitUntil(tester, () => tools.settling.isEmpty);
    expect(tools.pattern.uses(), hasLength(2));

    await stopSaving(tester, session);
  });
}
