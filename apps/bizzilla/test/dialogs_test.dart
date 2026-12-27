import 'dart:async';

import 'package:bizzilla/screens/canvas_dialog.dart';
import 'package:bizzilla/screens/canvas_size_dialog.dart';
import 'package:bizzilla/screens/color_chooser.dart';
import 'package:bizzilla/screens/confetti_screen.dart';
import 'package:bizzilla/screens/font_chooser.dart';
import 'package:bizzilla/screens/motif_dialog.dart';
import 'package:bizzilla/screens/motifs_screen.dart';
import 'package:bizzilla/screens/my_threads_screen.dart';
import 'package:bizzilla/screens/shopping_screen.dart';
import 'package:bizzilla/screens/size_calculator.dart';
import 'package:bizzilla/screens/text_dialog.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/widgets/fabric_color.dart';
import 'package:bizzilla/widgets/fabric_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

void main() {
  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('dialogs fit and can be read, $size', (tester) async {
      final handle = tester.ensureSemantics();
      final session = (await tester.runAsync(finishedSession))!;
      session.storage.myThreads.addAll(ThreadBrand.dmc);
      session.tools.start();
      unawaited(session.storage.set('colorSource', ColorSource.blend.name));
      for (final (language, scale) in [('en', 1.0), ('en', 2.0), ('it', 2.0)]) {
        for (final show in <void Function(BuildContext)>[
          (context) => showSizeCalculator(context, session),
          (context) => chooseCanvas(context, session.storage),
          (context) => chooseCanvasSize(context, session, session.images.last),
          (context) => chooseFabric(
            context,
            Fabric.load(session.storage),
            const Rgb(30, 42, 74),
          ),
          (context) => showMyThreads(context, session.storage),
          (context) => showShoppingList(
            context,
            session,
            session.project.versions.single.patterns.single.patterns.single,
          ),
          (context) => chooseFabricColor(context, const Rgb(1, 2, 3)),
          (context) => chooseText(
            context,
            session.storage,
            const StitchColor(Rgb(0, 0, 0)),
          ),
          (context) => chooseFont(context, session.storage.fonts),
          (context) => chooseColor(
            context,
            session,
            current: session.tools.color,
            title: 'Colour',
          ),
          (context) => showMotifs(context, session),
          (context) => chooseMotifPlace(
            context,
            session,
            name: 'Flower',
            piece: BuiltInMotif.flower.piece,
            usesColor: true,
            isBorder: true,
          ),
          (context) => showConfettiScreen(
            context,
            session.project.versions.single.patterns.single.editor.pattern,
            fabric: const Rgb(255, 255, 255),
          ),
        ]) {
          // Closes the one before.
          await tester.pumpWidget(const SizedBox());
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
          await waitUntil(tester, () => true);
          expect(tester.takeException(), isNull, reason: '$language $scale');
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
      }
      await stopSaving(tester, session);
      handle.dispose();
    });
  }
}
