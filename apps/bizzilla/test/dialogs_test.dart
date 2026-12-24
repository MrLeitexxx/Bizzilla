import 'package:bizzilla/screens/canvas_dialog.dart';
import 'package:bizzilla/screens/confetti_screen.dart';
import 'package:bizzilla/screens/size_calculator.dart';
import 'package:bizzilla/screens/text_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

void main() {
  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('dialogs fit and can be read, $size', (tester) async {
      final handle = tester.ensureSemantics();
      final session = (await tester.runAsync(finishedSession))!;
      for (final (language, scale) in [('en', 1.0), ('en', 2.0), ('it', 2.0)]) {
        for (final show in <void Function(BuildContext)>[
          (context) => showSizeCalculator(context, session),
          (context) => chooseCanvas(context, session.storage),
          (context) => chooseText(context, const StitchColor(Rgb(0, 0, 0))),
          (context) => showConfettiScreen(
            context,
            session.project.versions.single.patterns.single.editor.pattern,
          ),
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
