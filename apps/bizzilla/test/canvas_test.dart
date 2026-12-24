import 'package:bizzilla/app.dart';
import 'package:bizzilla/export/pattern_pdf.dart';
import 'package:bizzilla/export/pdf_options.dart';
import 'package:bizzilla/project/edit_tools.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/screens/edit_screen.dart';
import 'package:bizzilla/screens/pattern_screen.dart';
import 'package:bizzilla/screens/project_screen.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show BizzillaFile;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

void main() {
  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('starts without a photo, $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final storage = temporaryStorage();
      await tester.pumpWidget(BizzillaApp(storage: storage));
      await waitUntil(tester, () => true);
      final button = find.widgetWithText(OutlinedButton, 'Blank canvas');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final width = find.widgetWithText(TextField, 'Width in stitches');
      await tester.enterText(width, '2001');
      await tester.pump();
      expect(find.textContaining('up to 2000'), findsOneWidget);
      await tester.enterText(width, '30');
      await tester.pump();
      await tester.tap(find.text('Start'));
      await waitUntil(
        tester,
        () => find.byType(EditScreen).evaluate().isNotEmpty,
      );
      final session = tester
          .widget<ProjectScreen>(find.byType(ProjectScreen))
          .session;
      expect(session.stitchedSize.toString(), '30 × 100');
      expect(find.text('Compare'), findsNothing);
      expect(find.text('Hold to see the photo'), findsNothing);
      expect(find.byTooltip(EditTool.detail.label), findsNothing);

      // There is nothing to give symbols to yet.
      await tester.tap(find.text('Pattern').last, warnIfMissed: false);
      await waitUntil(tester, () => true);
      expect(find.byType(EditScreen), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      final tools = session.tools;
      expect(tools.tool, EditTool.draw);
      expect(tools.color.thread!.code, '310');
      tools.tap(const Offset(3.5, 4.5));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      tools.tap(const Offset(0.5, 0.5));
      await tester.pump(const Duration(seconds: 1));
      expect(tools.pattern.stitchCounts().values, [30 * 100]);
      expect(find.text('Eraser'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
      tools.tap(const Offset(3.5, 4.5));
      await tester.pump(const Duration(seconds: 1));
      expect(tools.pattern.stitchCounts().values, [30 * 100 - 1]);

      await tester.tap(find.text('Pattern').last);
      await waitUntil(tester, () => true);
      expect(find.byType(PatternScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await stopSaving(tester, session);
    });
  }

  test('opens again without a photo, and has nothing about one', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final storage = temporaryStorage();
    final session = await ProjectSession.blank(
      storage,
      title: 'Heart',
      size: const StitchedSize(20, 10),
      brand: ThreadBrand.anchor,
    );
    expect(session.hasChanges, isFalse);
    expect(session.openSteps, 3);
    session.tools
      ..start()
      ..tool = EditTool.draw
      ..tap(const Offset(1.5, 1.5));
    expect(session.openSteps, 4);
    final bytes = (await session.encode()).bytes;
    // What version 1.0 needs: a photo with one pixel for each stitch.
    final file = BizzillaFile.decode(bytes);
    expect(file.photoSize, (width: 20, height: 10));
    expect(file.colorVersions.single.squareVersions.single.squareSize, 1);

    final opened = await ProjectSession.fromProject(bytes, 'Heart', storage);
    expect(opened.project.isBlank, isTrue);
    expect(opened.project.title, 'Heart');
    opened.tools.start();
    expect(opened.tools.restriction, ThreadBrand.anchor);
    expect(opened.tools.pattern.stitchCounts().values, [1]);

    // Even an empty pattern can be finished and saved as a PDF.
    opened.tools.undo();
    final image = opened.images.last;
    final chart = opened.finish(image.pattern!).chart;
    final pdf = await makePdf(chart, const PdfOptions(title: 'Heart'), (
      text: await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
      symbols: await rootBundle.load('assets/fonts/BizzillaSymbols.ttf'),
    ), finishedSize: '1 × 1 cm');
    expect(pdf, isNotEmpty);
    for (final each in [session, opened]) {
      await each.storage.autosave.discard(each.project.id);
    }
  });
}
