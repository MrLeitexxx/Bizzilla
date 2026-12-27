import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:bizzilla/project/color_choice.dart';
import 'package:bizzilla/project/my_threads.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/shopping_list.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/screens/my_threads_screen.dart';
import 'package:bizzilla/screens/shopping_screen.dart';
import 'package:bizzilla_format/bizzilla_format.dart'
    show Chart, ChartColor, ChartThread;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _dmc = ThreadBrand.dmc, _anchor = ThreadBrand.anchor;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the list stays on the device', () async {
    final storage = temporaryStorage();
    storage.myThreads
      ..add(_dmc, '310')
      ..add(_dmc, '666', 3)
      ..add(_anchor, '403', 5000)
      ..add(_anchor, '1')
      ..remove(_anchor, '1');
    await storage.set('test', true);
    final mine = Storage(storage.folder).myThreads;
    expect([
      for (final t in mine.listOf(_dmc).threads) t.code,
    ], unorderedEquals(['310', '666']));
    expect((mine.skeinsOf(_dmc, '666'), mine.skeinsOf(_dmc, '310')), (3, 0));
    expect(mine.skeinsOf(_anchor, '403'), MyThreads.maxSkeins);
    expect(mine.has(_anchor, '1'), isFalse);

    // Enough, as far as is known.
    expect(mine.hasEnough(_dmc, '310', 9), isTrue);
    expect(mine.hasEnough(_dmc, '666', 3), isTrue);
    expect(mine.hasEnough(_dmc, '666', 4), isFalse);
    expect(mine.hasEnough(_dmc, '321', 1), isFalse);
  });

  test('damaged settings are left out', () async {
    final storage = temporaryStorage();
    await storage.set('myThreads', {
      'dmc': {'310': 'x', '666': -4, 'zz': 1, '321': 2},
      'anchor': [1, 2],
      'venus': {'1': 1},
    });
    final mine = Storage(storage.folder).myThreads;
    expect([
      for (final t in mine.listOf(_dmc).threads) t.code,
    ], unorderedEquals(['321', '666']));
    expect(mine.skeinsOf(_dmc, '666'), 0);
    expect(mine.hasAny(_anchor), isFalse);
  });

  group('as a file', () {
    test('everything comes back', () {
      final mine = temporaryStorage().myThreads;
      final random = Random(1);
      for (final brand in ThreadBrand.values) {
        for (final thread in ThreadList.of(brand).threads) {
          mine.add(brand, thread.code, random.nextInt(4));
        }
      }
      final (stock, unknown) = MyThreads.fromCsv(mine.toCsv());
      expect(unknown, 0);
      for (final brand in ThreadBrand.values) {
        expect(stock[brand], {
          for (final thread in ThreadList.of(brand).threads)
            thread.code: mine.skeinsOf(brand, thread.code),
        });
      }
    });

    test('after a spreadsheet changed it', () {
      // Without the zeros, with semicolons, quotes and other line ends.
      final (stock, unknown) = MyThreads.fromCsv(
        '\ufeffBrand;Number;Name;Skeins\n"DMC";1;"White; ""Tin""";2\r'
        'dmc;b5200;;1.5\nDMC;99999;Nothing;1\n\nVenus;1;Red;\nAnchor;403',
      );
      expect(stock, {
        _dmc: {'01': 2, 'B5200': 2},
        _anchor: {'403': 0},
      });
      expect(unknown, 2);
    });

    test('other files are refused', () {
      for (final text in [
        '',
        '\n',
        'Hello',
        'a,b,c\nd,e,f',
        '\u0000\ufffd,,',
      ]) {
        expect(() => MyThreads.fromCsv(text), throwsFormatException);
      }
    });
  });

  test('makes a pattern from only these threads', () async {
    final session = await testSession();
    final mine = session.storage.myThreads;
    const codes = ['310', '666', '702', '797', 'B5200'];
    for (final code in codes) {
      mine.add(_dmc, code);
    }
    session.choice
      ..onlyMine = true
      ..count = 30;
    final known = {for (final c in codes) ThreadList.dmc.withCode(c)!.color};
    // Even a picked colour is one of them.
    expect(known, contains(session.choice.pick(const Rgb(255, 160, 0))));
    await session.createColors();
    expect(session.project.versions.single.colors.toSet(), known);
    expect(session.right.label, '1: 5 DMC colours, my threads');

    // The Edit step keeps to them, also after opening the project again.
    session.squareSize = 4;
    await session.createPattern(session.project.versions.single);
    final bytes = (await session.encode()).bytes;
    final opened = await ProjectSession.fromProject(
      bytes,
      'cat',
      session.storage,
    );
    for (final tools in [session.tools, opened.tools]) {
      tools.start();
      expect(tools.onlyMine, isTrue);
      tools.color = const StitchColor(Rgb(250, 130, 0));
      expect(known, contains(tools.color.color));
      expect(tools.color.brand, _dmc);
      // Another DMC thread won't do.
      tools.color = StitchColor(ThreadList.dmc.withCode('321')!.color, _dmc);
      expect(tools.color.thread!.code, '666');
      tools
        ..mark([for (var i = 0; i < 40; i++) i])
        ..addDetail();
      expect({
        for (final color in tools.pattern.uses().keys) color.color,
      }, everyElement(isIn(known)));
      tools.restrictTo(_dmc);
      expect(tools.onlyMine, isFalse);
      tools.color = StitchColor(ThreadList.dmc.withCode('321')!.color, _dmc);
      expect(tools.color.thread!.code, '321');
    }

    // On another device, the list may be empty. All threads can be used then.
    final elsewhere = await ProjectSession.fromProject(
      bytes,
      'cat',
      temporaryStorage(),
    );
    elsewhere.tools.start();
    expect(elsewhere.tools.onlyMine, isFalse);
    expect(elsewhere.tools.restriction, _dmc);
  });

  test('a picked thread that the user no longer has is left out', () {
    final mine = temporaryStorage().myThreads
      ..add(_dmc, '310')
      ..add(_dmc, '666');
    final choice = ColorChoice(mine)
      ..onlyMine = true
      ..pick(const Rgb(255, 0, 0));
    expect(choice.picked, hasLength(1));
    mine.remove(_dmc, '666');
    expect(choice.picked, isEmpty);
    mine.remove(_dmc, '310');
    // Without any, it's all threads again.
    expect(choice.onlyMine, isFalse);
    expect(choice.threads, ThreadList.dmc);
  });

  test('adds up what a pattern needs', () {
    ChartThread thread(String brand, String code, [int strands = 2]) =>
        ChartThread(brand: brand, code: code, strands: strands);
    final chart = Chart(
      id: 'c',
      width: 100,
      height: 90,
      palette: [
        ChartColor(color: 0, threads: [thread('DMC', '310')]),
        ChartColor(
          color: 0x880000,
          threads: [thread('DMC', '310', 1), thread('DMC', '666', 1)],
        ),
        ChartColor(color: 0x123456, threads: [thread('Venus', '7')]),
        const ChartColor(color: 0xaabbcc),
        ChartColor(color: 0xff0000, threads: [thread('DMC', '666')]),
      ],
      cells: Uint16List.fromList([
        for (var i = 0; i < 9000; i++)
          i < 4000
              ? 1
              : i < 8000
              ? 2
              : i % 2 + 3,
      ]),
      ornaments: {
        StitchPoint(1, 1): const Ornament(OrnamentKind.bead, 5),
        StitchPoint(2, 1): const Ornament(OrnamentKind.bead, 5),
      },
    );
    final (threads, beads) = needsOf(chart);
    final skeins = {
      for (final t in threads) t.name.split(' ').take(2).join(' '): t.skeins,
    };
    // Half of the blended stitches count for each thread.
    expect(skeins.keys, ['DMC 310', 'DMC 666', 'Venus 7', '#AABBCC Similar']);
    expect(skeins['DMC 310'], greaterThan(2 * skeins['DMC 666']!));
    expect(beads.single.count, 2);

    final mine = temporaryStorage().myThreads;
    final black = threads.first;
    expect(black.missingFrom(mine), black.skeins);
    mine.add(_dmc, '310', 1);
    expect(black.missingFrom(mine), black.skeins - 1);
    mine.add(_dmc, '310');
    expect(black.missingFrom(mine), 0);
    expect(threads[2].brand, isNull);
    expect(threads[2].missingFrom(mine), threads[2].skeins);
  });

  testWidgets('chooses threads in the list', (tester) async {
    final storage = temporaryStorage();
    final mine = storage.myThreads;
    await showScreen(tester, MyThreadsScreen(mine, brand: _dmc));
    await tester.enterText(find.byType(TextField), '310');
    await tester.pump();
    await tester.tap(find.text('310 Black'));
    await tester.pump();
    expect(mine.has(_dmc, '310'), isTrue);
    await tester.tap(find.byTooltip('310 Black: one more'));
    await tester.pump();
    await tester.tap(find.byTooltip('310 Black: one more'));
    await tester.pump();
    await tester.tap(find.byTooltip('310 Black: one less'));
    await tester.pump();
    expect(mine.skeinsOf(_dmc, '310'), 1);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Only those I have'));
    await tester.pump();
    expect(find.byType(CheckboxListTile), findsOneWidget);
    // It stays in view, in case that was a mistake.
    await tester.tap(find.text('310 Black'));
    await tester.pump();
    expect(mine.has(_dmc, '310'), isFalse);
    expect(find.text('310 Black'), findsOneWidget);

    Future<void> choose(String item) async {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }

    await choose('I have all DMC threads');
    expect(mine.listOf(_dmc).threads, hasLength(489));
    await choose('Clear my DMC list…');
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(mine.isEmpty, isTrue);
    var done = false;
    unawaited(storage.set('test', true).then((_) => done = true));
    await waitUntil(tester, () => done);
  });

  testWidgets('the shopping list says what is missing', (tester) async {
    final session = (await tester.runAsync(finishedSession))!;
    final mine = session.storage.myThreads;
    final pattern =
        session.project.versions.single.patterns.single.patterns.single;
    final (threads, _) = needsOf(pattern.chart);
    mine.add(_dmc, threads.last.code);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await showScreen(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showShoppingList(context, session, pattern),
          child: const Text('Show'),
        ),
      ),
      size: const Size(800, 1400),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('To buy'), findsOneWidget);
    expect(find.text('You have these'), findsOneWidget);

    // Ticked threads stay where they are, but aren't on the list any more.
    await tester.tap(find.text(threads.first.name));
    await tester.pumpAndSettle();
    expect(mine.has(_dmc, threads.first.code), isTrue);
    await tester.tap(find.byTooltip('Copy what is missing'));
    await tester.pump();
    final lines = copied!.split('\n');
    expect(lines.first, session.project.title);
    expect(lines, hasLength(threads.length - 1));
    expect(lines[1], '${threads[1].name}: about 1 skein');
    expect(copied, isNot(contains(threads.first.name)));
    await tester.pump(const Duration(seconds: 5));
    await stopSaving(tester, session);
  });

  testWidgets('the Colours step asks for threads if there are none', (
    tester,
  ) async {
    final session = (await tester.runAsync(testSession))!;
    await showProject(tester, session);
    await tester.tap(find.text('Only my threads'));
    await waitUntil(tester, () => true);
    expect(find.byType(MyThreadsScreen), findsOneWidget);
    session.storage.myThreads
      ..add(_dmc, '310')
      ..add(_dmc, 'B5200');
    await tester.pageBack();
    await waitUntil(tester, () => true);
    expect(find.text('You have 2 DMC threads'), findsOneWidget);
    expect(find.text('Use all my DMC colours'), findsOneWidget);
    expect(session.choice.onlyMine, isTrue);
    await stopSaving(tester, session);
  });
}
