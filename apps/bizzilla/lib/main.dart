import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'project/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DejaVu Sans',
      'Bizzilla Symbols',
    ], await rootBundle.loadString('assets/fonts/DEJAVU_LICENSE.txt'));
  });
  runApp(BizzillaApp(storage: await Storage.open()));
}
