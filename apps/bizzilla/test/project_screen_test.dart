import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/widgets/photo_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  for (final (name, size) in [
    ('PC', const Size(1200, 800)),
    ('phone', const Size(360, 720)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    testWidgets('turns a photo into a pattern on a $name', (tester) async {
      final session = (await tester.runAsync(testSession))!;
      await showProject(tester, session, size: size);

      // Tapping the middle of the photo picks its colour.
      await tester.tap(find.byType(PhotoView));
      await tester.pump();
      expect(session.choice.picked, hasLength(1));

      await tester.enterText(find.byType(TextField), '10');
      await tester.pump();
      await tester.ensureVisible(find.text('Create'));
      await tester.tap(find.text('Create'));
      await waitUntil(tester, () => session.images.length == 2);
      expect(session.right.colors!.colors.length, inInclusiveRange(2, 11));

      await tester.tap(find.text('Make pattern'));
      await waitUntil(tester, () => session.images.length == 3);
      expect(session.right.label, '1.1: 20 × 13 stitches');
      expect(find.text('1.1: 20 × 13 stitches'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Delete this version').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await waitUntil(tester, () => session.images.length == 2);
      await stopSaving(tester, session);
    });
  }

  testWidgets('the user can choose the finished size', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    await tester.runAsync(session.createColors);
    await tester.runAsync(() => session.storage.set('unit', 'inch'));
    await showProject(tester, session);
    await tester.tap(find.byTooltip('Finished size'));
    await tester.pumpAndSettle();
    // At 14 per inch.
    await tester.enterText(find.widgetWithText(TextField, 'Width'), '2,9');
    await tester.pump();
    expect(find.textContaining('41 × 27 stitches'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Width in stitches'),
      '500',
    );
    await tester.pump();
    expect(find.textContaining('at most 120 × 80'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Height in stitches'),
      '30',
    );
    await tester.pump();
    expect(find.textContaining('45 × 30 stitches'), findsOneWidget);
    await tester.tap(find.text('Use this size'));
    await tester.pumpAndSettle();
    expect('${session.stitchedSize}', '45 × 30');
    expect(find.text('2.7 px per stitch'), findsOneWidget);
    await tester.tap(find.byTooltip('Larger squares'));
    await tester.pump();
    expect('${session.stitchedSize}', '40 × 26');
    // The fabric is remembered for next time.
    await waitUntil(
      tester,
      () =>
          Storage(session.storage.folder).get<num>('fabricCount')?.toInt() ==
          14,
    );
    expect(tester.takeException(), isNull);
    await stopSaving(tester, session);
  });

  testWidgets('asks before closing with unsaved changes', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    await showProject(tester, session);
    session.rename('Dog');
    await tester.pump();
    expect(find.text('Dog •'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('has changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Dog •'), findsOneWidget);
    await stopSaving(tester, session);
  });

  testWidgets('zooming keeps the point under the pointer in place', (
    tester,
  ) async {
    final picture = (await tester.runAsync(testSession))!.photoPicture;
    final position = ViewPosition();
    final tapped = <(int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: PhotoView(
          picture: picture,
          photoSize: const Size(120, 80),
          position: position,
          label: 'Photo',
          actions: PhotoActions(
            onTap: (point) => tapped.add((point.dx.floor(), point.dy.floor())),
          ),
        ),
      ),
    );
    // The test window is 800 × 600, so the photo is 800 × 533.
    const point = Offset(603, 403);
    await tester.tapAt(point);
    await tester.sendEventToBinding(
      const PointerScrollEvent(position: point, scrollDelta: Offset(0, -400)),
    );
    await tester.pump();
    await tester.tapAt(point);
    expect(tapped, [(90, 55), (90, 55)]);

    // Elsewhere, the picture did move.
    await tester.tapAt(const Offset(400, 300));
    expect(tapped.last, isNot((60, 40)));
    position.fit();
    await tester.tapAt(const Offset(403, 303));
    expect(tapped.last, (60, 40));
    // Outside the photo there is nothing to tap.
    await tester.tapAt(const Offset(400, 5));
    expect(tapped, hasLength(4));
  });
}
