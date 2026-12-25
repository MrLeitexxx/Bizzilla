import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/screens/outlines_screen.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:bizzilla/photo.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'dart:ui' as ui;

import 'helpers.dart';

/// A blue triangle with a black outline, on white.
Future<ProjectSession> _drawing({int size = 240, int stitch = 12}) async {
  final picture = await pictureFromRgba(
    size,
    size,
    toRgba(size * size, (i) {
      final x = i % size, y = i ~/ size;
      final inside = size * 5 ~/ 6 - y;
      final edge = [
        x - size ~/ 6,
        y - size ~/ 6,
        inside - x + size ~/ 6,
      ].reduce((a, b) => a < b ? a : b);
      if (edge < 0) return const Rgb(255, 255, 255);
      return edge < 3 ? const Rgb(0, 0, 0) : const Rgb(40, 90, 200);
    }),
  );
  final data = await picture.toByteData(format: ui.ImageByteFormat.png);
  final session = await ProjectSession.fromPhoto(
    data!.buffer.asUint8List(),
    'Triangle.png',
    temporaryStorage(),
  );
  session.choice.count = 3;
  await session.createColors();
  session.squareSize = stitch;
  return session;
}

void main() {
  Finder switchOf(String title) => find.widgetWithText(SwitchListTile, title);

  /// Waits until everything has been looked for.
  Future<void> ready(WidgetTester tester) => waitUntil(
    tester,
    () => find.textContaining('divided square').evaluate().isNotEmpty,
  );

  for (final (size, language, scale) in const [
    (Size(1200, 800), 'en', 1.0),
    (Size(360, 720), 'en', 1.0),
    (Size(740, 360), 'en', 1.0),
    (Size(360, 720), 'it', 2.0),
  ]) {
    testWidgets('fits on a screen of $size ($language, $scale)', (
      tester,
    ) async {
      final session = (await tester.runAsync(_drawing))!;
      await showScreen(
        tester,
        OutlinesScreen(session, session.project.versions.single),
        size: size,
        language: language,
        textScale: scale,
      );
      await waitUntil(
        tester,
        () => tester
            .widgetList<FilledButton>(find.byType(FilledButton))
            .every((button) => button.onPressed != null),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PhotoView)).height, greaterThan(150));
      await stopSaving(tester, session);
    });
  }

  testWidgets('details can be switched on and off, and become a version', (
    tester,
  ) async {
    final session = (await tester.runAsync(_drawing))!;
    await showProject(tester, session);
    await tester.tap(find.text('Compare').last);
    await waitUntil(tester, () => true);
    await tester.tap(find.text('Outlines and edges…'));
    await ready(tester);
    expect(find.textContaining('No backstitches'), findsNothing);

    // Off and on again.
    await tester.tap(switchOf('Outlines in backstitch'));
    await ready(tester);
    expect(find.textContaining('No backstitches'), findsOneWidget);
    await tester.tap(switchOf('Smoother slanted edges'));
    await ready(tester);
    expect(find.text('No backstitches, no divided squares'), findsOneWidget);
    await tester.tap(switchOf('Outlines in backstitch'));
    await ready(tester);
    expect(find.textContaining('No backstitches'), findsNothing);

    // Another strength.
    tester.widget<Slider>(find.byType(Slider).first).onChanged!(5);
    await ready(tester);

    // The photo, for as long as the button is held.
    PhotoView view() => tester.widget(find.byType(PhotoView));
    final hold = await tester.startGesture(
      tester.getCenter(find.text('Hold to see: Photo')),
    );
    await tester.pump();
    expect(view().picture, session.photoPicture);
    await hold.up();
    await tester.pump();
    expect(view().picture, isNot(session.photoPicture));
    expect(view().paintOver, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Make pattern'));
    await waitUntil(tester, () => true);
    expect(find.byType(OutlinesScreen), findsNothing);
    final made = session.project.versions.single.patterns.single;
    expect(made.details, const PhotoDetails(outlines: 5));
    expect(made.editor.pattern.backstitches, isNotEmpty);
    expect(made.editor.pattern.partStitches, isEmpty);
    expect(session.right.label, endsWith(', outlines'));
    expect(session.storage.get<bool>('edges'), isFalse);
    expect(session.storage.get<int>('outlineStrength'), 5);
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });

  testWidgets('going back changes nothing', (tester) async {
    final session = (await tester.runAsync(_drawing))!;
    await showProject(tester, session);
    await tester.tap(find.text('Compare').last);
    await waitUntil(tester, () => true);
    await tester.tap(find.text('Outlines and edges…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // Still looking.
    await tester.tap(find.byTooltip('Close'));
    await waitUntil(tester, () => true);
    expect(session.project.versions.single.patterns, isEmpty);
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });

  testWidgets('says when there are too few pixels', (tester) async {
    final session = (await tester.runAsync(() => _drawing(stitch: 3)))!;
    await showScreen(
      tester,
      OutlinesScreen(session, session.project.versions.single),
    );
    await ready(tester);
    expect(find.textContaining('too few pixels'), findsOneWidget);
    expect(find.text('No backstitches, no divided squares'), findsOneWidget);
    await stopSaving(tester, session);
  });

  testWidgets('screen readers can switch the pictures', (tester) async {
    final handle = tester.ensureSemantics();
    final session = (await tester.runAsync(_drawing))!;
    await showScreen(
      tester,
      OutlinesScreen(session, session.project.versions.single),
    );
    await ready(tester);
    final node = tester.getSemantics(
      find.bySemanticsLabel('Hold to see: Photo'),
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await stopSaving(tester, session);
  });

  test('a project remembers which details were added', () async {
    final session = await _drawing();
    final version = session.project.versions.single;
    final plain = await session.squaresOf(version);
    expect(plain.hasDetails, isFalse);
    const details = PhotoDetails(outlines: 3, edges: 2);
    final pattern = await session.detailed(version, plain, details);
    expect(pattern.hasDetails, isTrue);
    session.addPattern(version, pattern, details);
    await session.createPattern(version);
    final encoded = await session.encode();
    final opened = await ProjectSession.fromProject(
      encoded.bytes,
      'Triangle.bizzilla',
      session.storage,
    );
    final [first, second] = opened.project.versions.single.patterns;
    expect(first.details, details);
    expect(
      first.editor.pattern.backstitches.keys.toSet(),
      pattern.backstitches.keys.toSet(),
    );
    expect(
      first.editor.pattern.partStitches.keys.toSet(),
      pattern.partStitches.keys.toSet(),
    );
    expect(second.details, const PhotoDetails());
    expect(second.editor.pattern.hasDetails, isFalse);
    // Symbols, and the size of the pattern, work as for any other.
    expect(opened.finish(first).chart.backstitches, isNotEmpty);
    await session.storage.autosave.discard(session.project.id);
  });
}
