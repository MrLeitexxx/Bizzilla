import 'package:material_ui/material_ui.dart';

import 'backup/backup.dart';
import 'l10n/texts.dart';
import 'project/storage.dart';
import 'screens/home_screen.dart';

/// The app's name. Screens use this, so that it is easy to change.
const appName = 'Bizzilla';

const websiteUrl = 'https://mrleitexxx.github.io/Bizzilla-site/';
const privacyUrl = '${websiteUrl}privacy.html';
const sourceUrl = 'https://github.com/MrLeitexxx/Bizzilla';

class BizzillaApp extends StatefulWidget {
  const BizzillaApp({super.key, required this.storage, this.backup});

  final Storage storage;

  /// Null if this build has no Google Drive backup.
  final Backup? backup;

  @override
  State<BizzillaApp> createState() => _BizzillaAppState();
}

class _BizzillaAppState extends State<BizzillaApp> {
  /// Such as `it`, or null for the language of the device.
  late String? _language = widget.storage.get<String>('language');

  void _setLanguage(String? language) {
    widget.storage.set('language', language);
    setState(() => _language = language);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    darkTheme: appTheme(Brightness.dark),
    locale: _language == null ? null : Locale(_language!),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    builder: (context, child) {
      texts = AppLocalizations.of(context);
      return child!;
    },
    home: HomeScreen(
      storage: widget.storage,
      backup: widget.backup,
      language: _language,
      onLanguage: _setLanguage,
    ),
  );
}

ThemeData appTheme(Brightness brightness) {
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
