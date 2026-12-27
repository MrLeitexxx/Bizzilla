import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/io_client.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'backup/backup.dart';
import 'backup/drive.dart';
import 'backup/google_auth.dart';
import 'project/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DejaVu Sans',
      'Bizzilla Symbols',
    ], await rootBundle.loadString('assets/fonts/DEJAVU_LICENSE.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'CosmoToRGB',
    ], await rootBundle.loadString('assets/threads/COSMO_LICENSE.txt'));
  });
  final storage = await Storage.open();
  final client = IOClient(
    HttpClient()..connectionTimeout = const Duration(seconds: 20),
  );
  final auth = GoogleAuth.forThisDevice(storage.folder, client);
  runApp(
    BizzillaApp(
      storage: storage,
      backup: auth == null ? null : Backup(storage, Drive(client, auth)),
    ),
  );
}
