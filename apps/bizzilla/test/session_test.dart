import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/photo.dart';
import 'package:bizzilla/project/background.dart';
import 'package:bizzilla/project/color_choice.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/stitched_size.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/saving/safe_file.dart';
import 'package:bizzilla_format/bizzilla_format.dart' show BizzillaFile;
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

int Function(void Function(double)) _endless() => (progress) {
  for (var i = 0; ; i++) {
    if (i % 100000 == 0) progress(0.5);
  }
};

int Function(void Function(double)) _failing() =>
    (_) => throw const FormatException('Bad');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('background work can be cancelled, and reports errors', () async {
    final canceller = Canceller();
    await expectLater(
      runInBackground(
        _endless(),
        onProgress: (_) => canceller.cancel(),
        canceller: canceller,
      ),
      throwsA(isA<Cancelled>()),
    );
    await expectLater(runInBackground(_failing()), throwsFormatException);
  });

  test('settings changed at the same time are all kept', () async {
    final storage = temporaryStorage();
    await Future.wait([
      for (var i = 0; i < 50; i++) storage.set('$i', i),
      Future.microtask(() => storage.set('late', true)),
    ]);
    final read = Storage(storage.folder);
    expect(
      [for (var i = 0; i < 50; i++) read.get<int>('$i')],
      [for (var i = 0; i < 50; i++) i],
    );
    expect(read.get<bool>('late'), isTrue);
  });

  test('large photos are reduced', () {
    expect(workingSize(4000, 3000), (width: 4000, height: 3000));
    final (:width, :height) = workingSize(8000, 6000);
    expect(width * height, inInclusiveRange(11900000, maxPhotoPixels));
    expect(workingSize(20000, 100), (width: 8192, height: 40));
  });

  test('a saved project opens as it was', () async {
    final storage = temporaryStorage();
    final session = await testSession(storage: storage);
    expect(session.hasChanges, isFalse);
    session.choice.count = 12;
    session.choice.pick(session.photo[0]);
    await session.createColors();
    session.squareSize = 7;
    await session.createPattern(session.project.versions.single);
    expect(session.hasChanges, isTrue);
    expect(session.images, hasLength(3));
    expect(session.right.label, '1.1: 17 × 11 stitches');

    final path = '${storage.folder.path}/cat.bizzilla';
    final encoded = await session.encode();
    await writeSafely(path, encoded.bytes);
    await session.markSaved(path, encoded);
    expect(session.hasChanges, isFalse);
    expect(await storage.autosave.find(), isEmpty);
    expect(Storage(storage.folder).recentProjects(), [
      (path: path, title: 'Cat'),
    ]);

    final opened = await ProjectSession.fromProject(
      File(path).readAsBytesSync(),
      path,
      storage,
      savedPath: path,
    );
    expect(opened.hasChanges, isFalse);
    expect(opened.right, session.right);
    expect(opened.squareSize, 7);
    final (before, after) = (
      session.right.pattern!.editor.pattern,
      opened.right.pattern!.editor.pattern,
    );
    expect(after.cells, before.cells);
    expect(opened.right.colors!.colors, session.right.colors!.colors);
    final picture = await opened.pictureOf(opened.images[1]);
    expect((picture.width, picture.height), (120, 80));
  });

  test('changes made while saving still count as unsaved', () async {
    final storage = temporaryStorage();
    final session = await testSession(storage: storage);
    session.rename('First');
    final encoded = await session.encode();
    session.rename('Second');
    await session.markSaved('${storage.folder.path}/a.bizzilla', encoded);
    expect(session.hasChanges, isTrue);
    await storage.autosave.flush();
    expect(await storage.autosave.find(), hasLength(1));
  });

  test('unsaved work can be recovered', () async {
    final storage = temporaryStorage();
    final session = await testSession(storage: storage);
    session.choice.count = 5;
    await session.createColors();
    await storage.autosave.flush();
    final copy = (await storage.autosave.find()).single;
    final opened = await ProjectSession.fromProject(
      copy.file.readAsBytesSync(),
      copy.file.path,
      storage,
      hasChanges: true,
    );
    expect(opened.project.id, session.project.id);
    expect(opened.project.title, 'Cat');
    expect(opened.hasChanges, isTrue);
    await storage.autosave.discard(opened.project.id);
  });

  test('colours stay for as long as a pattern needs them', () async {
    final session = await testSession();
    session.choice.count = 5;
    await session.createColors();
    final version = session.project.versions.single;
    await session.createPattern(version);
    session.remove(session.images[1]);
    expect(session.images.map((i) => i.pattern != null), [false, true]);
    session.remove(session.images[1]);
    expect(session.images, [ProjectImage.photo]);
    expect(session.right, ProjectImage.photo);
    expect(session.project.versions, isEmpty);
    await session.storage.autosave.discard(session.project.id);
  });

  test('picked colours become threads', () async {
    final session = await testSession();
    final choice = session.choice..mode = ColorMode.countDmc;
    final color = choice.pick(session.photo[500]);
    expect(choice.mode.threads!.withColor(color), isNotNull);
    choice.pick(session.photo[500]);
    expect(choice.picked, [color]);
    choice.mode = ColorMode.countFree;
    expect(choice.picked, isEmpty);
    expect(choice.pick(session.photo[500]), session.photo[500]);
  });

  test('numbers from the photo picker do not become names', () async {
    final session = await ProjectSession.fromPhoto(
      await testPhoto(8, 8),
      '40.jpg',
      temporaryStorage(),
    );
    expect(session.project.title, 'My pattern');
  });

  test('damaged files are refused', () async {
    for (final bytes in [
      <int>[],
      [0x50, 0x4b, 3, 4, 5],
      List.filled(500, 7),
    ]) {
      await expectLater(
        ProjectSession.fromProject(
          Uint8List.fromList(bytes),
          'x.bizzilla',
          temporaryStorage(),
        ),
        throwsA(isA<Exception>()),
      );
    }
  });

  test('settings saved together are all kept', () async {
    final storage = temporaryStorage();
    await Future.wait([for (var i = 0; i < 20; i++) storage.set('key$i', i)]);
    final opened = Storage(storage.folder);
    expect(
      [for (var i = 0; i < 20; i++) opened.get<int>('key$i')],
      [for (var i = 0; i < 20; i++) i],
    );
  });

  test('settings survive damage', () async {
    final storage = temporaryStorage();
    await storage.set('unit', 'cm');
    expect(Storage(storage.folder).get<String>('unit'), 'cm');
    expect(Storage(storage.folder).get<int>('unit'), isNull);
    File('${storage.folder.path}/settings.json').writeAsStringSync('{oops');
    expect(Storage(storage.folder).get<String>('unit'), isNull);
  });

  test('a pattern can have any size', () async {
    final storage = temporaryStorage();
    final session = await testSession(storage: storage);
    session.choice.count = 5;
    await session.createColors();
    session.exactSize = StitchedSize.withWidth(120, 80, 50);
    await session.createPattern(session.project.versions.single);
    expect(session.right.label, '1.1: 50 × 33 stitches');

    final file = BizzillaFile.decode((await session.encode()).bytes);
    final saved = file.colorVersions.single.squareVersions.single;
    // Version 1.0 uses this, so it must stay inside the photo.
    expect((saved.squareSize, saved.exact), (2, true));
    final opened = await ProjectSession.fromProject(
      file.encode(),
      'cat',
      storage,
    );
    expect('${opened.exactSize}', '50 × 33');
    opened.tools.start();
    expect(opened.tools.photoColors(50 * 33 - 1), isNotEmpty);
    opened.tools.mark([0, 50 * 33 - 1]);
    opened.tools.addDetail();
    opened.squareSize = 4;
    expect('${opened.stitchedSize}', '30 × 20');
  });

  test('projects on phones get their own names', () async {
    final storage = temporaryStorage(ownsProjects: true);
    final first = await storage.newProjectPath('My: cat?');
    File(first).writeAsStringSync('');
    expect(first, endsWith('/projects/My  cat.bizzilla'));
    expect(
      await storage.newProjectPath('My: cat?'),
      endsWith('/My  cat (2).bizzilla'),
    );
    expect(storage.recentProjects().single.title, 'My  cat');
    expect(fileNameFor('con'), 'Pattern con');
    expect(fileNameFor('...'), 'Pattern');
    expect(titleOf(r'C:\photos.old\cat'), 'cat');
  });

  test('finds the stitches for a finished size', () {
    const fabric = Fabric(LengthUnit.inch, 14);
    expect(fabric.stitchesFor(10), 140);
    expect(fabric.stitchesFor(0.01), 1);
    String wide(int width) => '${StitchedSize.withWidth(800, 533, width)}';
    expect(wide(120), '120 × 80');
    // No more stitches than pixels.
    expect(wide(9999), '800 × 533');
    expect(wide(1), '1 × 1');
    expect('${StitchedSize.withHeight(800, 533, 80)}', '120 × 80');
    expect(fabric.describe(StitchedSize.of(1400, 703, 10)), '10 × 5 in');
  });

  test('estimates how many skeins are needed', () {
    expect(skeinsFor(1, 14), 1);
    // With two strands on 14 count fabric, a skein is enough for about 2000.
    expect(skeinsFor(2000, 14), 1);
    expect(skeinsFor(2100, 14), 2);
    // Finer fabric needs less.
    expect(skeinsFor(2600, 18), 1);
  });

  test('notices when a Cstitch photo is read differently', () async {
    final photo = await testPhoto(8, 6);
    Future<bool> differs(int count) async {
      final xml =
          '<cstitch version="0.9.8.84"><color_count>$count</color_count>'
          '</cstitch>';
      final length = ByteData(4)..setUint32(0, photo.length);
      final session = await ProjectSession.fromProject(
        Uint8List.fromList([
          ...utf8.encode('$xml\n'),
          ...length.buffer.asUint8List(),
          ...photo,
        ]),
        'old.xst',
        temporaryStorage(),
      );
      await session.storage.autosave.discard(session.project.id);
      return session.photoDiffers;
    }

    // Every pixel of the test photo has its own colour.
    expect(await differs(48), false);
    expect(await differs(47), true);
    // Cstitch hadn't counted them.
    expect(await differs(0), false);
  });

  test('a photo without a real name becomes “My pattern”', () async {
    final photo = await testPhoto(8, 6);
    for (final (name, title) in [
      ('Cat.jpg', 'Cat'),
      ('Facade.jpg', 'Facade'),
      ('IMG_20261223.jpg', 'IMG_20261223'),
      ('1000012345.jpg', 'My pattern'),
      ('0d9a7f3e-1b2c-4d5e-8f90-a1b2c3d4e5f6.jpg', 'My pattern'),
    ]) {
      final session = await ProjectSession.fromPhoto(
        photo,
        name,
        temporaryStorage(),
      );
      expect(session.project.title, title);
    }
  });
}
