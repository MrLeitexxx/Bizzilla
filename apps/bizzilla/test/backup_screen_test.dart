import 'package:bizzilla/app.dart';
import 'package:bizzilla/backup/backup.dart';
import 'package:bizzilla/backup/drive.dart';
import 'package:bizzilla/project/storage.dart';
import 'package:bizzilla/saving/safe_file.dart';
import 'package:bizzilla/screens/project_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'backup/fake_google.dart';
import 'helpers.dart';

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, size) in [
    ('PC', const Size(1200, 800)),
    ('phone', const Size(360, 720)),
    ('sideways phone', const Size(740, 360)),
  ]) {
    testWidgets('backs up, deletes and restores a project on a $name', (
      tester,
    ) async {
      final google = FakeGoogle();
      final (storage, backup) = (await tester.runAsync(() async {
        final storage = temporaryStorage(ownsProjects: true);
        final session = await testSession(storage: storage);
        final path = await storage.newProjectPath('Cat');
        final encoded = await session.encode();
        await writeSafely(path, encoded.bytes);
        await session.markSaved(path, encoded);
        return (storage, Backup(storage, Drive(google.client, FakeAuth())));
      }))!;
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(BizzillaApp(storage: storage, backup: backup));
      await waitUntil(tester, () => true);

      await tester.tap(find.byTooltip('Backup'));
      await tester.pumpAndSettle();
      expect(find.textContaining('holds your photo'), findsOneWidget);
      await _scrollTo(tester, find.text('Connect Google Drive'));
      await tester.tap(find.text('Connect Google Drive'));
      await waitUntil(
        tester,
        () => find.text('Cat').evaluate().isNotEmpty && !backup.isRunning,
      );
      expect(find.text('ash@example.com'), findsOneWidget);
      expect(google.backups, hasLength(1));

      // Delete it on this device.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.byTooltip('Delete Cat'));
      await tester.tap(find.byTooltip('Delete Cat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await waitUntil(tester, () => find.text('Cat').evaluate().isEmpty);
      expect(storage.recentProjects(), isEmpty);

      // And get it back.
      await tester.tap(find.byTooltip('Backup'));
      await waitUntil(tester, () => find.text('Cat').evaluate().isNotEmpty);
      await _scrollTo(tester, find.text('Cat'));
      await tester.tap(find.text('Cat'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('Open a copy'));
      await tester.tap(find.text('Open a copy'));
      await waitUntil(
        tester,
        () => find.byType(ProjectScreen).evaluate().isNotEmpty,
      );
      expect(find.text('Cat •'), findsOneWidget);
      final session = tester
          .widget<ProjectScreen>(find.byType(ProjectScreen))
          .session;
      expect(session.savedPath, isNull);
      expect(session.project.photoWidth, 120);

      await tester.pumpWidget(const SizedBox());
      var done = false;
      storage.autosave.discard(session.project.id).whenComplete(() {
        done = true;
      }).ignore();
      await waitUntil(tester, () => done);
      backup.dispose();
    });
  }

  testWidgets('without Google values there is no backup button', (
    tester,
  ) async {
    await tester.pumpWidget(BizzillaApp(storage: temporaryStorage()));
    expect(find.byTooltip('Backup'), findsNothing);
  });

  test('a PC only takes projects off the list', () async {
    final storage = temporaryStorage();
    final path = '${storage.folder.path}/a.bizzilla';
    await writeSafely(path, await testPhoto(2, 2));
    await storage.addRecent(path, 'A');
    await storage.remove(path);
    expect(storage.recentProjects(), isEmpty);
    expect(titleOf(path), 'a');
    await expectLater(storage.addRecent(path, 'A'), completes);
    expect(storage.recentProjects(), hasLength(1));
  });
}
