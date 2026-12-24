import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/exports.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/screens/adjust_screen.dart';
import 'package:bizzilla/screens/size_calculator.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart' show PhotoAdjustment;

import 'helpers.dart';

/// A project with something to show in every step.
Future<ProjectSession> _session() async {
  final session = await testSession();
  session.choice.count = 8;
  await session.createColors();
  await session.createPattern(session.project.versions.single);
  session.finish(session.project.versions.single.patterns.single);
  return session;
}

Future<void> _press(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool control = true,
  bool shift = false,
}) async {
  if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await tester.sendKeyEvent(key);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await waitUntil(tester, () => true);
}

const _stages = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
];

void main() {
  for (final (name, size) in [
    ('PC', const Size(1200, 800)),
    ('phone', const Size(360, 720)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    for (final (language, scale) in [('it', 1.0), ('it', 2.0), ('en', 2.0)]) {
      testWidgets('every step fits on a $name, $language, text × $scale', (
        tester,
      ) async {
        final session = (await tester.runAsync(_session))!;
        await showProject(
          tester,
          session,
          size: size,
          language: language,
          textScale: scale,
        );
        for (final (i, key) in _stages.indexed) {
          await _press(tester, key);
          expect(tester.takeException(), isNull, reason: 'step ${i + 1}');
        }
        await stopSaving(tester, session);
      });
    }
  }

  for (final brightness in Brightness.values) {
    for (final size in const [Size(1200, 800), Size(360, 720)]) {
      testWidgets('everything can be read and pressed, $brightness, $size', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final session = (await tester.runAsync(_session))!;
        await showProject(tester, session, size: size, brightness: brightness);
        for (final key in _stages) {
          await _press(tester, key);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
        await stopSaving(tester, session);
        handle.dispose();
      });
    }
  }

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('adjusting a photo fits and can be read, $size', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final picture = (await tester.runAsync(testSession))!.photoPicture;
      for (final (language, scale) in [('en', 1.0), ('en', 2.0), ('it', 2.0)]) {
        await showScreen(
          tester,
          AdjustScreen(picture, const PhotoAdjustment(degrees: -12.5)),
          size: size,
          language: language,
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$language $scale');
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      handle.dispose();
    });
  }

  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('dialogs fit and can be read, $size', (tester) async {
      final handle = tester.ensureSemantics();
      final session = (await tester.runAsync(_session))!;
      for (final (language, scale) in [('en', 1.0), ('en', 2.0), ('it', 2.0)]) {
        for (final show in <void Function(BuildContext)>[
          (context) => showSizeCalculator(context, session),
        ]) {
          await showScreen(
            tester,
            Builder(
              builder: (context) => TextButton(
                onPressed: () => show(context),
                child: const Text('Show'),
              ),
            ),
            size: size,
            language: language,
            textScale: scale,
          );
          await tester.tap(find.text('Show'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$language $scale');
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
        }
      }
      await stopSaving(tester, session);
      handle.dispose();
    });
  }

  testWidgets('the keyboard can do the work', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    session.choice.count = 8;
    await showProject(tester, session);
    await _press(tester, LogicalKeyboardKey.enter);
    await waitUntil(tester, () => session.images.length == 2);
    // Now under Compare.
    await _press(tester, LogicalKeyboardKey.enter);
    await waitUntil(tester, () => session.images.length == 3);
    expect(session.right.pattern, isNotNull);
    await _press(
      tester,
      LogicalKeyboardKey.arrowUp,
      control: false,
      shift: true,
    );
    expect(session.right.pattern, isNull);

    ViewPosition position() =>
        tester.widget<PhotoView>(find.byType(PhotoView).last).position;
    final fitted = position().scale;
    await _press(tester, LogicalKeyboardKey.equal);
    expect(position().scale, closeTo(fitted * 1.5, 0.001));
    await _press(tester, LogicalKeyboardKey.minus);
    expect(position().scale, closeTo(fitted, 0.001));
    final view = tester.getSize(find.byType(PhotoView).last);
    await _press(tester, LogicalKeyboardKey.digit8);
    expect(position().scale, closeTo(view.width / 120, 0.001));
    await _press(tester, LogicalKeyboardKey.digit9);
    expect(position().scale, closeTo(view.height / 80, 0.001));
    await _press(tester, LogicalKeyboardKey.digit0);
    expect(position().scale, closeTo(fitted, 0.001));

    await _press(tester, LogicalKeyboardKey.digit3);
    await _press(tester, LogicalKeyboardKey.digit2, control: false);
    expect(session.tools.tool, EditTool.draw);
    await _press(tester, LogicalKeyboardKey.keyI);
    expect(find.textContaining('On screen: 1.1: 20 × 13'), findsOneWidget);
    expect(find.textContaining('260 stitches'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Makes the pattern with symbols.
    await _press(tester, LogicalKeyboardKey.digit4);
    await _press(tester, LogicalKeyboardKey.enter);
    expect(find.text('Export…'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.f1, control: false);
    expect(find.textContaining('Each colour now has a symbol'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });

  testWidgets('a pattern is enlarged to look good elsewhere', (tester) async {
    await tester.runAsync(() async {
      final session = await _session();
      final picture = await session.pictureOf(session.images.last);
      final large = await enlarged(picture);
      expect((large.width, large.height), (400, 260));
      final small = (await picture.toByteData())!;
      final data = (await large.toByteData())!;
      for (final (x, y) in [(0, 0), (19, 0), (7, 5), (19, 12)]) {
        final expected = small.getUint32((y * 20 + x) * 4);
        for (final (dx, dy) in [(0, 0), (19, 19), (10, 3)]) {
          final at = (y * 20 + dy) * 400 + x * 20 + dx;
          expect(data.getUint32(at * 4), expected);
        }
      }
      await session.storage.autosave.discard(session.project.id);
    });
  });
}
