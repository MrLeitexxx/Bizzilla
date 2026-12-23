import 'dart:convert';
import 'dart:io';

import 'package:bizzilla/app.dart';
import 'package:bizzilla/l10n/texts.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/screens/help_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Map<String, String> _texts(String language) {
  final file = File('lib/l10n/app_$language.arb').readAsStringSync();
  return {
    for (final MapEntry(:key, :value)
        in (jsonDecode(file) as Map<String, dynamic>).entries)
      if (!key.startsWith('@')) key: value as String,
  };
}

void main() {
  test('every text has an Italian translation', () {
    final english = _texts('en');
    final italian = _texts('it');
    expect(italian.keys.toSet(), english.keys.toSet());
    final placeholder = RegExp(r'\{(\w+)[,}]');
    for (final key in english.keys) {
      Set<String> names(String text) => {
        for (final match in placeholder.allMatches(text)) match[1]!,
      };
      expect(names(italian[key]!), names(english[key]!), reason: key);
    }
  });

  testWidgets('the language can be changed, and is remembered', (tester) async {
    addTearDown(() => texts = lookupAppLocalizations(const Locale('en')));
    final storage = temporaryStorage();
    await tester.pumpWidget(BizzillaApp(storage: storage));
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Italiano'));
    await tester.pumpAndSettle();
    expect(find.text('Nuovo da una foto'), findsOneWidget);
    expect(find.text('New from a photo'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(BizzillaApp(storage: storage));
    await tester.pumpAndSettle();
    expect(find.text('Nuovo da una foto'), findsOneWidget);
    await waitUntil(
      tester,
      () => Storage(storage.folder).get<String>('language') == 'it',
    );
  });

  for (final language in ['en', 'it']) {
    testWidgets('all help fits on a phone with large text ($language)', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(360, 720)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      addTearDown(() => texts = lookupAppLocalizations(const Locale('en')));
      final storage = temporaryStorage();
      await tester.runAsync(() => storage.set('language', language));
      await tester.pumpWidget(BizzillaApp(storage: storage));
      expect(tester.takeException(), isNull);
      for (final topic in HelpTopic.values) {
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        showHelp(navigator.context, topic);
        await tester.pumpAndSettle();
        expect(find.text(topic.title), findsOneWidget);
        expect(tester.takeException(), isNull, reason: '$topic');
        navigator.pop();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('F1 opens the help', (tester) async {
    await tester.pumpWidget(BizzillaApp(storage: temporaryStorage()));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.pumpAndSettle();
    expect(find.text('How it works'), findsOneWidget);
  });
}
