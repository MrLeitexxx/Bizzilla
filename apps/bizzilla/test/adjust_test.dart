import 'dart:ui' as ui;

import 'package:bizzilla/photo.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/screens/adjust_screen.dart';
import 'package:bizzilla/screens/colors_screen.dart';
import 'package:bizzilla/screens/compare_screen.dart';
import 'package:bizzilla/widgets/crop_view.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _half = PhotoAdjustment(crop: (left: 0.5, top: 0, right: 1, bottom: 1));

Future<ProjectSession> _adjusted(
  ProjectSession session,
  PhotoAdjustment adjustment,
) async => session.adjusted((await session.photoToAdjust()).$1, adjustment);

ProjectSession _shown(WidgetTester tester) =>
    tester.widget<ColorsScreen>(find.byType(ColorsScreen)).session;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('dragging', () {
    const frame = Size(200, 100);
    const all = Rect.fromLTWH(0, 0, 200, 100);
    const part = Rect.fromLTWH(50, 20, 100, 50);

    test('moves one side, a corner or everything', () {
      expect(
        dragCrop(all, const Offset(30, 99), frame, left: true),
        const Rect.fromLTRB(30, 0, 200, 100),
      );
      expect(
        dragCrop(part, const Offset(10, 5), frame, right: true, bottom: true),
        const Rect.fromLTRB(50, 20, 160, 75),
      );
      expect(
        dragCrop(part, const Offset(-20, 10), frame),
        part.shift(const Offset(-20, 10)),
      );
    });

    test('never leaves the photo or becomes too small', () {
      for (final ratio in [null, 1.0, 0.8, 1.5]) {
        for (var sides = 0; sides < 16; sides++) {
          final left = sides & 1 != 0, right = !left && sides & 2 != 0;
          final top = sides & 4 != 0, bottom = !top && sides & 8 != 0;
          for (final dx in [-500.0, -7.0, 0.0, 31.0, 500.0]) {
            for (final dy in [-500.0, -9.0, 0.0, 13.0, 500.0]) {
              final start = ratio == null
                  ? part
                  : cropWithRatio(part, frame, ratio);
              final area = dragCrop(
                start,
                Offset(dx, dy),
                frame,
                left: left,
                right: right,
                top: top,
                bottom: bottom,
                ratio: ratio,
              );
              final reason = '$ratio $sides $dx $dy: $area';
              expect(area.left, greaterThanOrEqualTo(-1e-6), reason: reason);
              expect(area.top, greaterThanOrEqualTo(-1e-6), reason: reason);
              expect(area.right, lessThan(200.0001), reason: reason);
              expect(area.bottom, lessThan(100.0001), reason: reason);
              expect(area.width, greaterThan(15.9), reason: reason);
              expect(area.height, greaterThan(15.9), reason: reason);
              if (ratio != null) {
                expect(area.width / area.height, closeTo(ratio, 1e-6));
              }
            }
          }
        }
      }
    });

    test('a shape is as large as fits', () {
      expect(
        cropWithRatio(part, frame, 1),
        const Rect.fromLTWH(50, 0, 100, 100),
      );
      expect(cropWithRatio(all, frame, 4).size, const Size(200, 50));
    });
  });

  test('an adjusted photo is saved with the project', () async {
    final storage = temporaryStorage();
    final session = await testSession(storage: storage);
    session.choice.count = 7;
    final adjusted = await _adjusted(session, _half);
    expect((adjusted.photo.width, adjusted.photo.height), (60, 80));
    expect(adjusted.project.id, session.project.id);
    expect(adjusted.hasChanges, isTrue);
    expect(adjusted.choice.count, 7);
    // The test photo is a PNG, so nothing is lost.
    expect(adjusted.photo[0], session.photo[60]);

    final opened = await ProjectSession.fromProject(
      (await adjusted.encode()).bytes,
      'Cat',
      storage,
    );
    expect(opened.photo.bytes, adjusted.photo.bytes);
    await storage.autosave.discard(session.project.id);
  });

  test('adjusting again starts from the original photo', () async {
    final session = await testSession();
    final original = session.photo.bytes;
    final once = await _adjusted(session, _half);
    expect((await once.photoToAdjust()).$1.bytes, original);
    final brighter = await _adjusted(
      once,
      const PhotoAdjustment(brightness: 0.5),
    );
    expect((brighter.photo.width, brighter.photo.height), (120, 80));
    final undone = await _adjusted(brighter, const PhotoAdjustment());
    expect(undone.project.photoFile, session.project.photoFile);
    expect(undone.photo.bytes, original);
    await session.storage.autosave.discard(session.project.id);
  });

  test('a photograph stays a small file, and reads back the same', () async {
    final storage = temporaryStorage();
    final png = img.decodePng(await testPhoto(120, 80))!;
    final session = await ProjectSession.fromPhoto(
      img.encodeJpg(png),
      'Cat.jpg',
      storage,
    );
    final adjusted = await _adjusted(session, _half);
    final file = adjusted.project.photoFile;
    expect(img.findFormatForData(file), img.ImageFormat.jpg);
    expect((await decodePhoto(file)).bytes, adjusted.photo.bytes);
    await storage.autosave.discard(session.project.id);
  });

  testWidgets('crops by dragging', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    await showProject(tester, session);
    await tester.tap(find.text('Crop and adjust photo…'));
    await tester.pumpAndSettle();
    expect(find.text('Photo: 120 × 80 pixels'), findsOneWidget);

    final area = tester.getRect(find.byType(CropView));
    // The photo is as wide as the view, apart from the margins.
    final left = Offset(area.left + 24, area.center.dy);
    await tester.dragFrom(left, Offset((area.width - 48) / 2, 0));
    await tester.pumpAndSettle();
    expect(find.text('Photo: 60 × 80 pixels'), findsOneWidget);
    await tester.tap(find.byTooltip('Turn right'));
    await tester.pumpAndSettle();
    expect(find.text('Photo: 80 × 60 pixels'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await waitUntil(tester, () => !identical(_shown(tester), session));
    final adjusted = _shown(tester);
    expect((adjusted.photo.width, adjusted.photo.height), (80, 60));
    expect(tester.takeException(), isNull);

    // The screen now works with the new photo.
    await tester.enterText(find.byType(TextField), '5');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await waitUntil(tester, () => adjusted.images.length == 2);
    expect(find.byType(CompareScreen), findsOneWidget);
    await stopSaving(tester, adjusted);
  });

  testWidgets('with versions, starts a new project', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    session.choice.count = 5;
    await tester.runAsync(session.createColors);
    await showProject(tester, session);
    await tester.tap(find.text('Colours'));
    await waitUntil(tester, () => true);
    await tester.tap(find.text('Crop and adjust photo…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await waitUntil(tester, () => true);
    expect(find.byType(AdjustScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Turn left'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await waitUntil(tester, () => true);
    // The old project has changes that aren't saved.
    await tester.tap(find.text('Don’t save'));
    await waitUntil(tester, () => !identical(_shown(tester), session));
    final adjusted = _shown(tester);
    expect(adjusted.project.id, isNot(session.project.id));
    expect(adjusted.project.versions, isEmpty);
    expect((adjusted.photo.width, adjusted.photo.height), (80, 120));
    expect(tester.takeException(), isNull);
    await stopSaving(tester, adjusted);
  });

  testWidgets('what the user sees is what they get', (tester) async {
    final session = (await tester.runAsync(testSession))!;
    const adjustment = PhotoAdjustment(
      quarterTurns: 1,
      degrees: 10,
      brightness: 0.2,
      contrast: 0.3,
      saturation: -0.5,
    );
    final result = adjustPhoto(session.photo, adjustment);
    // Each pixel of the photo is five on screen. The margins take 48.
    const size = Size(80 * 5 + 48, 120 * 5 + 48);
    final key = GlobalKey();
    await showScreen(
      tester,
      RepaintBoundary(
        key: key,
        child: CropView(
          picture: session.photoPicture,
          adjustment: adjustment,
          onCrop: (_) {},
          label: '',
        ),
      ),
      size: size,
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final shot = (await tester.runAsync(boundary.toImage))!;
    final data = (await tester.runAsync(
      () => shot.toByteData(format: ui.ImageByteFormat.rawRgba),
    ))!;
    // Red and green change slowly over the test photo, blue doesn't.
    for (final (x, y) in [(10, 10), (70, 15), (35, 50), (12, 100), (65, 110)]) {
      final at = ((24 + y * 5 + 2) * shot.width + 24 + x * 5 + 2) * 4;
      final expected = result[y * 80 + x];
      expect(data.getUint8(at) - expected.r, inInclusiveRange(-25, 25));
      expect(data.getUint8(at + 1) - expected.g, inInclusiveRange(-25, 25));
    }
  });
}
