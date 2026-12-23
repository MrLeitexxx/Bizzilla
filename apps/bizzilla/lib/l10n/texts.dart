import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

/// Everything the app says, in the language it's shown in.
///
/// It isn't tied to a screen, so that files and messages can use it too. The
/// app sets it when the language changes. A background task starts in English
/// and must be given the right one.
AppLocalizations texts = AppLocalizationsEn();
