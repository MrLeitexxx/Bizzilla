import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';

/// The app's name. Screens use this, so that it is easy to change.
const appName = 'Bizzilla';

class BizzillaApp extends StatelessWidget {
  const BizzillaApp({super.key});

  static const _seed = Color(0xFF00696E);

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: _seed)),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.dark,
      ),
    ),
    home: const HomeScreen(),
  );
}
