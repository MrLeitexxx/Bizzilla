import 'dart:io';
import 'dart:typed_data';

import 'package:bizzilla/backup/backup.dart';
import 'package:bizzilla/backup/drive.dart';
import 'package:bizzilla/backup/google_auth.dart';
import 'package:bizzilla/project/session.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/saving/safe_file.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'fake_google.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeGoogle google;
  late FakeAuth auth;
  late Storage storage;
  setUp(() {
    google = FakeGoogle();
    auth = FakeAuth();
    storage = temporaryStorage(ownsProjects: true);
  });

  Backup backupFor(Storage storage, {Duration? retryAfter}) {
    final backup = Backup(
      storage,
      Drive(google.client, auth),
      retryAfter: retryAfter ?? const Duration(minutes: 5),
    );
    addTearDown(() async {
      await backup.run();
      backup.dispose();
      await storage.set('done', true);
    });
    return backup;
  }

  Future<String> save(ProjectSession session, [String? path]) async {
    final target = path ?? await session.storage.newProjectPath('Cat');
    final encoded = await session.encode();
    await writeSafely(target, encoded.bytes);
    await session.markSaved(target, encoded);
    return target;
  }

  test('does nothing until the user connects', () async {
    final backup = backupFor(storage);
    await save(await testSession(storage: storage));
    await backup.run();
    expect(backup.waitingCount, 0);
    expect(google.files, isEmpty);
  });

  test('connecting backs up what is there, and saving what follows', () async {
    final session = await testSession(storage: storage);
    final path = await save(session);
    final backup = backupFor(storage);
    expect(await backup.connect(), isTrue);
    await backup.run();
    expect(backup.account, 'ash@example.com');
    expect(google.folders.single['name'], 'Bizzilla');
    final file = google.backups.single;
    expect(file['content'], File(path).readAsBytesSync());
    expect(
      file['name'],
      matches(r'^Cat \d{4}-\d\d-\d\d \d\d\.\d\d\.bizzilla$'),
    );

    // The same again adds nothing.
    await backup.backUpAll();
    expect(google.backups, hasLength(1));

    session.rename('Dog');
    await save(session, path);
    await backup.run();
    final versions = await backup.list();
    expect(versions.map((v) => v.title), ['Dog', 'Cat']);
    expect(versions.map((v) => v.projectId).toSet(), {session.project.id});
    expect(google.folders, hasLength(1));
  });

  test('a cancelled sign-in changes nothing', () async {
    auth.isCancelled = true;
    final backup = backupFor(storage);
    expect(await backup.connect(), isFalse);
    expect(backup.isConnected, isFalse);
  });

  test('waits for a connection, also after a restart', () async {
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();
    google.isOffline = true;
    await save(await testSession(storage: storage));
    await backup.run();
    expect(backup.waitingCount, 1);
    expect(backup.problem, contains('internet connection'));
    // As if the app closed: only what is on disk goes on.
    await storage.set('flushed', true);

    google.isOffline = false;
    final restarted = backupFor(Storage(storage.folder, ownsProjects: true));
    await restarted.run();
    expect(restarted.problem, isNull);
    expect(restarted.waitingCount, 0);
    expect(google.backups, hasLength(1));
  });

  test('tries again by itself', () async {
    final backup = backupFor(
      storage,
      retryAfter: const Duration(milliseconds: 50),
    );
    await backup.connect();
    google.error = (503, 'backendError');
    await save(await testSession(storage: storage));
    await backup.run();
    expect(backup.waitingCount, 1);
    google.error = null;
    for (var i = 0; i < 100 && google.backups.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    expect(google.backups, hasLength(1));
  });

  test('keeps the last versions of each device', () async {
    final session = await testSession(storage: storage);
    final path = await save(session);
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();

    // The same project on another device.
    final other = temporaryStorage(ownsProjects: true);
    final otherBackup = backupFor(other);
    await otherBackup.connect();
    final copy = await ProjectSession.fromProject(
      File(path).readAsBytesSync(),
      'Cat',
      other,
    );
    copy.rename('From the other device');
    await save(copy);
    await otherBackup.run();

    for (var i = 1; i <= Backup.kept + 2; i++) {
      session.rename('Version $i');
      await save(session, path);
      await backup.run();
    }
    final titles = [for (final version in await backup.list()) version.title];
    expect(titles, [
      for (var i = Backup.kept + 2; i > 2; i--) 'Version $i',
      'From the other device',
    ]);
    // The others are in the bin, not gone.
    expect(
      google.files.values.where((f) => f['trashed'] == true),
      hasLength(3),
    );
  });

  test('never backs up a damaged project', () async {
    final path = await save(await testSession(storage: storage));
    final bytes = File(path).readAsBytesSync();
    File(path).writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();
    expect(google.backups, isEmpty);
    expect(backup.problem, contains('“Cat” can’t be read'));
    expect(backup.waitingCount, 0);
  });

  test('an incomplete upload removes no older versions', () async {
    final backup = backupFor(storage);
    await backup.connect();
    google.cutsUploads = true;
    await save(await testSession(storage: storage));
    await backup.run();
    expect(backup.waitingCount, 1);
    expect(google.files.values.where((f) => f['trashed'] == true), isEmpty);

    // Nor can it be opened.
    final [damaged] = await backup.list();
    await expectLater(
      backup.download(damaged),
      throwsA(isA<BackupException>()),
    );
  });

  test('says so when access is gone, and goes on after connecting', () async {
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();
    auth.token = null;
    await save(await testSession(storage: storage));
    await backup.run();
    expect(backup.isConnected, isFalse);
    expect(backup.problem, contains('Connect it again'));

    auth.token = 'token';
    await backup.connect();
    await backup.run();
    expect(backup.problem, isNull);
    expect(google.backups, hasLength(1));
  });

  test('renews an expired token', () async {
    final backup = backupFor(storage);
    await backup.connect();
    google.token = 'new';
    auth.renewedToken = 'new';
    await save(await testSession(storage: storage));
    await backup.run();
    expect(google.backups, hasLength(1));
  });

  test('disconnecting keeps the backups', () async {
    await save(await testSession(storage: storage));
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();
    await backup.disconnect();
    expect(backup.isConnected, isFalse);
    expect(storage.get<String>('googleAccount'), isNull);
    expect(google.backups, hasLength(1));
  });

  test('a restored project is identical', () async {
    final session = await testSession(storage: storage);
    session.choice.count = 12;
    await session.createColors();
    await session.createPattern(session.project.versions.single);
    session.finish(session.right.pattern!);
    final path = await save(session);
    final before = File(path).readAsBytesSync();
    final backup = backupFor(storage);
    await backup.connect();
    await backup.run();
    await storage.remove(path);
    expect(File(path).existsSync(), isFalse);

    final elsewhere = backupFor(temporaryStorage(ownsProjects: true));
    await elsewhere.connect();
    final Uint8List after = await elsewhere.download(
      (await elsewhere.list()).single,
    );
    expect(after, before);
  });
}
