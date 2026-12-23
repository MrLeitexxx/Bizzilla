import 'dart:async';

import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/screens/colors_screen.dart';
import 'package:bizzilla/screens/compare_screen.dart';
import 'package:bizzilla/screens/edit_screen.dart';
import 'package:bizzilla/screens/pattern_screen.dart';
import 'package:bizzilla/widgets/dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  for (final size in const [Size(1200, 800), Size(360, 720), Size(740, 360)]) {
    testWidgets('steps open one after the other, $size', (tester) async {
      final session = (await tester.runAsync(testSession))!;
      session.choice.count = 8;
      await showProject(tester, session, size: size);

      Future<void> go(String step) async {
        await tester.tap(find.text(step).last, warnIfMissed: false);
        await waitUntil(tester, () => true);
      }

      for (final step in ['Compare', 'Edit', 'Pattern']) {
        await go(step);
        expect(find.byType(ColorsScreen), findsOneWidget, reason: step);
      }
      await tester.runAsync(session.createColors);
      for (final step in ['Edit', 'Pattern']) {
        await go(step);
        expect(find.byType(ColorsScreen), findsOneWidget, reason: step);
      }
      await go('Compare');
      expect(find.byType(CompareScreen), findsOneWidget);

      await tester.runAsync(
        () => session.createPattern(session.project.versions.single),
      );
      await go('Pattern');
      expect(find.byType(CompareScreen), findsOneWidget);
      await go('Edit');
      expect(find.byType(EditScreen), findsOneWidget);
      await go('Pattern');
      expect(find.byType(PatternScreen), findsOneWidget);

      // Everything stays open from now on.
      await go('Colours');
      await go('Pattern');
      expect(find.byType(PatternScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Stops the automatic copies, so that nothing is left running.
      var done = false;
      unawaited(
        session.storage.autosave
            .discard(session.project.id)
            .then((_) => done = true),
      );
      await waitUntil(tester, () => done);
    });
  }

  test('a finished project has all steps open', () async {
    final session = await testSession();
    session.choice.count = 8;
    await session.createColors();
    final version = session.project.versions.single;
    await session.createPattern(version);
    expect(session.openSteps, 3);
    session.finish(version.patterns.single);
    expect(session.openSteps, 4);
    session
      ..removeFinished(
        ProjectImage.finished(
          version,
          version.patterns.single,
          version.patterns.single.patterns.single,
        ),
      )
      ..remove(ProjectImage.pattern(version, version.patterns.single));
    expect(session.openSteps, 2);
    await session.storage.autosave.discard(session.project.id);
  });

  testWidgets('a notice goes away when the user presses elsewhere', (
    tester,
  ) async {
    var opened = 0, pressed = 0;
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (inner) {
              context = inner;
              return Center(
                child: TextButton(
                  onPressed: () => pressed++,
                  child: const Text('Elsewhere'),
                ),
              );
            },
          ),
        ),
      ),
    );
    Future<void> show() async {
      showNotice(
        ScaffoldMessenger.of(context),
        'Saved',
        onOpen: () => opened++,
      );
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsOneWidget);
    }

    await show();
    await tester.tap(find.text('Elsewhere'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect((opened, pressed), (0, 1));

    await show();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(opened, 0);

    await show();
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    expect(opened, 1);
  });
}
