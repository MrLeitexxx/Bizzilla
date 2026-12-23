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
        if (tries == 200) rethrow;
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

/// Shows the project in a window of the given size.
Future<void> showProject(
  WidgetTester tester,
  ProjectSession session, {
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
      home: ProjectScreen(session),
    ),
  );
  await waitUntil(tester, () => true);
}

/// Lets background work go on until [done].
Future<void> waitUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 400; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i > 3 && done()) {
      await tester.pump(const Duration(seconds: 1));
      return;
    }
  }
  fail('Waited too long');
}
