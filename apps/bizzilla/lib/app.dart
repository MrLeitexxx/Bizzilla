import 'package:material_ui/material_ui.dart';

import 'project/storage.dart';
import 'screens/home_screen.dart';

/// The app's name. Screens use this, so that it is easy to change.
const appName = 'Bizzilla';

class BizzillaApp extends StatelessWidget {
  const BizzillaApp({super.key, required this.storage});

  final Storage storage;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: HomeScreen(storage: storage),
  );

  ThemeData _theme(Brightness brightness) {
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00696E),
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: colors,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
