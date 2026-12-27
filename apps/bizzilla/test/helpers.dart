import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bizzilla/app.dart';
import 'package:bizzilla/l10n/texts.dart';
import 'package:bizzilla/photo.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/screens/project_screen.dart';
import 'package:bizzilla/project/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

/// Storage in a new folder that is deleted after the test.
Storage temporaryStorage({bool ownsProjects = false}) {
  final folder = Directory.systemTemp.createTempSync('bizzilla_test');
  addTearDown(() async {
    // Windows can't delete a file that is still being written.
    for (var tries = 0; folder.existsSync(); tries++) {
      try {
        folder.deleteSync(recursive: true);
      } on FileSystemException {
        if (tries == 500) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  });
  return Storage(folder, ownsProjects: ownsProjects);
}

/// A PNG file with many colours.
Future<Uint8List> testPhoto(int width, int height) async {
  final picture = await pictureFromRgba(
    width,
    height,
    toRgba(
      width * height,
      (i) => Rgb(
        (i % width) * 255 ~/ width,
        (i ~/ width) * 255 ~/ height,
        (i * 7) % 256,
      ),
    ),
  );
  final data = await picture.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

Future<ProjectSession> testSession({
  Storage? storage,
  int width = 120,
  int height = 80,
}) async => ProjectSession.fromPhoto(
  await testPhoto(width, height),
  'Cat.png',
  storage ?? temporaryStorage(),
);

/// A project with something to show in every step.
Future<ProjectSession> finishedSession() async {
  final session = await testSession();
  session.choice.count = 8;
  await session.createColors();
  await session.createPattern(session.project.versions.single);
  session.finish(session.project.versions.single.patterns.single);
  return session;
}

/// Shows the project in a window of the given size.
Future<void> showProject(
  WidgetTester tester,
  ProjectSession session, {
  Size size = const Size(1200, 800),
  String language = 'en',
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) => showScreen(
  tester,
  ProjectScreen(session),
  size: size,
  language: language,
  textScale: textScale,
  brightness: brightness,
);

Future<void> showScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(1200, 800),
  String language = 'en',
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(() => texts = lookupAppLocalizations(const Locale('en')));
  await tester.pumpWidget(
    MaterialApp(
      theme: appTheme(brightness),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      builder: (context, child) {
        texts = AppLocalizations.of(context);
        return MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        );
      },
      home: screen,
    ),
  );
  await waitUntil(tester, () => true);
}

/// Lets background work go on until [done].
Future<void> waitUntil(WidgetTester tester, bool Function() done) async {
  final watch = Stopwatch()..start();
  // A busy disk can take 15 seconds to write one small file.
  var tries = 0;
  for (; watch.elapsed < const Duration(seconds: 60); tries++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (tries > 3 && done()) {
      await tester.pump(const Duration(seconds: 1));
      return;
    }
  }
  final shown = [
    for (final element in find.byType(Text).evaluate())
      (element.widget as Text).data,
  ];
  fail(
    'Waited ${watch.elapsed}, $tries times, for too long. On screen: $shown',
  );
}

/// Deletes the automatic copy of [session], and waits until nothing is being
/// written any more. Files that are still open can't be deleted, and the clock
/// stops when the test ends.
Future<void> stopSaving(WidgetTester tester, ProjectSession session) async {
  var done = false;
  final storage = session.storage;
  unawaited(
    // Settings are written in order, so this one comes last.
    Future.wait([
      storage.set('test', true),
      storage.autosave.discard(session.project.id),
    ]).then((_) => done = true),
  );
  await waitUntil(tester, () => done);
}
