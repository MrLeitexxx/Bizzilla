import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'project/storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(BizzillaApp(storage: await Storage.open()));
}
