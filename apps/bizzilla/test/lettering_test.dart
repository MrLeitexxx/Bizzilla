import 'dart:io';

import 'package:bizzilla/lettering/device_fonts.dart';
import 'package:bizzilla/lettering/font_file.dart';
import 'package:bizzilla/lettering/font_letters.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show TooLargeException;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'helpers.dart';

const _red = StitchColor(Rgb(255, 0, 0));

Uint8List _dejaVu() => File('assets/fonts/DejaVuSans.ttf').readAsBytesSync();

String _look(Piece piece) => [
  for (var y = 0; y < piece.height; y++)
    [
      for (var x = 0; x < piece.width; x++)
        piece.stitches[y * piece.width + x] == null ? '.' : '#',
    ].join(),
].join('\n');

/// Fonts of which only those that the test adds exist.
DeviceFonts _fonts() =>
    DeviceFonts(Directory('${temporaryStorage().folder.path}/fonts'), const []);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads what a font has', () {
    final bytes = _dejaVu();
    final font = FontFile.of(bytes)!;
    expect(font.name, 'DejaVu Sans');
    expect(font.missingFrom('Għid “żgħir” 漢 Ω ♥️\n\u{1F600}!'), {'漢'});

    // Damaged in any place, it's refused or read, without an error.
    for (var length = 0; length < 3000; length += 7) {
      expect(FontFile.of(Uint8List.sublistView(bytes, 0, length)), isNull);
    }
    for (var i = 0; i < 400; i++) {
      FontFile.of(Uint8List.fromList(bytes)..[i] ^= 0xff);
    }
  });

  test('keeps the fonts that the user adds', () async {
    final folder = Directory('${temporaryStorage().folder.path}/fonts');
    final fonts = DeviceFonts(folder, [Directory('assets/nothing')]);
    await fonts.load();
    expect(fonts.all, isEmpty);
    await expectLater(
      fonts.add(Uint8List.fromList([1, 2, 3, 4, 5])),
      throwsFormatException,
    );
    final font = await fonts.add(_dejaVu());
    // Not twice.
    expect(await fonts.add(_dejaVu()), font);
    expect(fonts.isOwn(font), isTrue);
    final again = DeviceFonts(folder, [Directory('assets/fonts')]);
    await again.load();
    // The one in the app's folder comes first.
    final own = again.all!.singleWhere((font) => font.name == 'DejaVu Sans');
    expect(again.isOwn(own), isTrue);
    await again.remove(own);
    expect(again.all!.where(again.isOwn), isEmpty);
    expect(folder.listSync(), isEmpty);
  });

  test('writes with a font', () async {
    final fonts = _fonts();
    final font = (await DeviceFonts.open(await fonts.add(_dejaVu())))!;
    expect(font.capitalHeight, closeTo(0.729, 0.003));
    for (final height in [5, 7, 12, 24, 25, 60]) {
      final letter = await writeWithFont('H', font, _red, height: height);
      expect(letter!.height, height);
      // Both legs, from top to bottom.
      final rows = _look(letter).split('\n');
      expect(rows.every((row) => row[0] == '#' && row.endsWith('#')), isTrue);
    }
    expect(_look((await writeWithFont('L', font, _red, height: 7))!), '''
#...
#...
#...
#...
#...
#...
####''');
    final plain = (await writeWithFont('a&b\nc', font, _red, height: 12))!;
    final thick = (await writeWithFont(
      'a&b\nc',
      font,
      _red,
      height: 12,
      thickness: 3,
    ))!;
    int count(Piece piece) => piece.stitches.nonNulls.length;
    expect(count(thick), greaterThan(count(plain) * 1.2));
    // The second line is below the first, in the middle.
    expect(plain.height, greaterThan(20));
    expect(plain.stitches[(plain.height - 1) * plain.width], isNull);

    // Wider than the pictures from which it's made.
    final long = await writeWithFont('I' * 100, font, _red, height: 40);
    final bars = _look(long!).split('\n').first;
    expect(RegExp('#+').allMatches(bars).map((m) => m[0]!.length).toSet(), {
      for (final n in [5, 6])
        if (bars.contains('.${'#' * n}.')) n,
    });
    expect(RegExp('#+').allMatches(bars), hasLength(100));

    expect(await writeWithFont(' \n ', font, _red, height: 12), isNull);
    expect(await writeWithFont('', font, _red, height: 12), isNull);
    await expectLater(
      writeWithFont('W' * 200, font, _red, height: 100),
      throwsA(isA<TooLargeException>()),
    );
  });

  testWidgets('chooses a font and remembers it', (tester) async {
    final session = (await tester.runAsync(
      () async => ProjectSession.blank(
        temporaryStorage(),
        title: 'Test',
        size: const StitchedSize(60, 40),
      ),
    ))!;
    final fonts = session.storage.fonts;
    await tester.runAsync(() => fonts.add(_dejaVu()));
    await showProject(tester, session);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit6);
    await waitUntil(tester, () => true);

    Future<void> open() async {
      await tester.tap(find.text('Insert'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Text…'));
      await waitUntil(tester, () => true);
    }

    await open();
    await tester.enterText(find.byType(TextField), 'Hx');
    await waitUntil(tester, () => true);
    expect(find.text('11 × 7 stitches'), findsOneWidget);

    await tester.tap(find.text('Cross stitch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Backstitch (').last);
    await waitUntil(tester, () => true);
    expect(find.text('5 × 5 stitches'), findsOneWidget);

    await tester.tap(find.textContaining('Backstitch (').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('A font').last);
    await waitUntil(
      tester,
      () => find.byIcon(Icons.font_download_outlined).evaluate().isNotEmpty,
    );
    // The first font of the device is chosen already. On Linux it may be this
    // one, and then it is ready at once.
    final isLoaded = find.text('DejaVu Sans').evaluate().isNotEmpty;
    await tester.tap(find.byIcon(Icons.font_download_outlined));
    await waitUntil(tester, () => true);
    await tester.enterText(find.byType(TextField).last, 'dejavu sans');
    await waitUntil(tester, () => true);
    await tester.tap(find.text('DejaVu Sans').last);
    await tester.pump();
    // Not before the font is ready, or the old one would be used.
    final use = find.widgetWithText(FilledButton, 'Use').last;
    bool isReady() => tester.widget<FilledButton>(use).enabled;
    expect(isReady(), isLoaded);
    await waitUntil(tester, isReady);
    await tester.tap(use);
    await waitUntil(
      tester,
      () => find.text('DejaVu Sans').evaluate().isNotEmpty,
    );
    expect(find.text('Capitals 15 stitches tall'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Smaller letters'));
    await tester.tap(find.byTooltip('Smaller letters'));
    await waitUntil(
      tester,
      () => find.textContaining('× 14 stitches').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('Use'));
    await waitUntil(tester, () => true);
    expect(session.tools.area.piece!.height, 14);

    session.tools.area.place();
    await waitUntil(tester, () => session.tools.settling.isEmpty);
    await open();
    await waitUntil(
      tester,
      () => find.text('DejaVu Sans').evaluate().isNotEmpty,
    );
    expect(find.text('Capitals 14 stitches tall'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'H漢');
    await waitUntil(tester, () => true);
    expect(
      find.textContaining('doesn’t have these characters'),
      findsOneWidget,
    );
    await stopSaving(tester, session);
  });
}
