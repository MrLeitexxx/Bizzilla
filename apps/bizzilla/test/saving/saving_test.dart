import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/saving/autosave.dart';
import 'package:bizzilla/saving/safe_file.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List text(String s) => utf8.encode(s);

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('bizzilla'));
  tearDown(() => folder.deleteSync(recursive: true));
  List<String> names() =>
      [for (final f in folder.listSync()) f.path.split(RegExp(r'[/\\]')).last]
        ..sort();

  group('writeSafely', () {
    test('creates and replaces a file, and leaves nothing else', () async {
      final path = '${folder.path}/a.bizzilla';
      await writeSafely(path, text('one'));
      await writeSafely(path, text('two'));
      expect(File(path).readAsStringSync(), 'two');
      expect(names(), ['a.bizzilla']);
    });

    test('keeps the old file if writing fails', () async {
      final path = '${folder.path}/a.bizzilla';
      File(path).writeAsStringSync('old');
      // A folder with this name makes writing the temporary file impossible.
      Directory('$path.saving').createSync();
      File('$path.saving/x').createSync();
      await expectLater(
        writeSafely(path, text('new')),
        throwsA(isA<FileSystemException>()),
      );
      expect(File(path).readAsStringSync(), 'old');
    });

    test('cleans up if the file cannot be put in place', () async {
      final path = '${folder.path}/a.bizzilla';
      Directory(path).createSync();
      File('$path/x').createSync();
      await expectLater(
        writeSafely(path, text('new')),
        throwsA(isA<FileSystemException>()),
      );
      expect(names(), ['a.bizzilla']);
    });
  });

  group('Autosave', () {
    test(
      'writes once for several quick changes, with the last state',
      () async {
        final autosave = Autosave(
          folder,
          delay: const Duration(milliseconds: 50),
        );
        var state = '1', count = 0;
        for (state in ['1', '2', '3']) {
          autosave.changed('p', () {
            count++;
            return text(state);
          });
        }
        expect(names(), isEmpty);
        await Future<void>.delayed(const Duration(milliseconds: 60));
        await autosave.flush();
        expect(File('${folder.path}/p.bizzilla').readAsStringSync(), '3');
        expect(count, 1);
      },
    );

    test('finds unsaved work after a restart', () async {
      final autosave = Autosave(folder)
        ..changed('new', () => text('a'))
        ..changed(
          'old',
          () => text('b'),
          savedPath: r'C:\x\my "pattern".bizzilla',
        );
      await autosave.flush();
      final found = {for (final p in await Autosave(folder).find()) p.id: p};
      expect(found.keys, unorderedEquals(['new', 'old']));
      expect(found['new']!.savedPath, isNull);
      expect(found['old']!.savedPath, r'C:\x\my "pattern".bizzilla');
      expect(found['old']!.file.readAsStringSync(), 'b');
    });

    test(
      'discarding cancels a waiting copy and removes a written one',
      () async {
        final autosave = Autosave(folder)..changed('p', () => text('a'));
        await autosave.discard('p');
        await autosave.flush();
        expect(names(), isEmpty);
        autosave.changed('p', () => text('a'));
        // Discarded while the copy is still being written.
        final writing = autosave.flush();
        await autosave.discard('p');
        await writing;
        expect(names(), isEmpty);
      },
    );

    test('reports an error and carries on', () async {
      final errors = <Object>[];
      final autosave = Autosave(folder, onError: errors.add)
        ..changed('bad', () => throw StateError('no'))
        ..changed('good', () => text('a'));
      await autosave.flush();
      expect(errors, [isA<StateError>()]);
      expect((await autosave.find()).single.id, 'good');
    });

    test('refuses IDs that could leave the folder', () {
      expect(
        () => Autosave(folder).changed('../x', () => text('a')),
        throwsFormatException,
      );
    });
  });

  test('waits while another program reads the file', () async {
    final folder = Directory.systemTemp.createTempSync('bizzilla_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/settings.json')..writeAsStringSync('old');
    final reader = file.openSync();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 300), reader.closeSync),
    );
    await writeSafely(file.path, Uint8List.fromList('new'.codeUnits));
    expect(file.readAsStringSync(), 'new');
    expect(folder.listSync(), hasLength(1));
  });
}
