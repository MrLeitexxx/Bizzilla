import 'dart:io';

import 'package:http/http.dart' as http;

import 'google_auth_android.dart';
import 'google_auth_desktop.dart';
import 'protected_file.dart';

/// Gives access to files that this app created, and to no others.
const driveScope = 'https://www.googleapis.com/auth/drive.file';

/// Whether the app offers the backup to Google Drive. It is hidden for now, and
/// nothing is uploaded. To try it, build with `--dart-define=DRIVE_BACKUP=true`.
const offersBackup = bool.fromEnvironment('DRIVE_BACKUP');

/// Something went wrong with a backup. The message is for the user.
class BackupException implements Exception {
  const BackupException(this.message, {this.mayRetry = false});

  final String message;

  /// Whether it may work later without the user doing anything.
  final bool mayRetry;

  @override
  String toString() => message;
}

/// The user has to connect Google Drive again.
class SignedOutException implements Exception {
  const SignedOutException();
}

/// Signs the user in with Google and gets access to their Drive.
abstract interface class GoogleAuth {
  /// Null if this build or platform has no Google Drive backup. The values
  /// come from `config/google.json`, see `docs/GOOGLE_SETUP.md`.
  static GoogleAuth? forThisDevice(Directory folder, http.Client client) {
    if (!offersBackup) return null;
    const webId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    const desktopId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
    const desktopSecret = String.fromEnvironment(
      'GOOGLE_DESKTOP_CLIENT_SECRET',
    );
    if (Platform.isAndroid && webId.isNotEmpty) {
      return GoogleAuthAndroid(webClientId: webId);
    }
    if (Platform.isWindows && desktopId.isNotEmpty) {
      return GoogleAuthDesktop(
        client,
        ProtectedFile(File('${folder.path}/google_sign_in.bin')),
        clientId: desktopId,
        clientSecret: desktopSecret,
      );
    }
    return null;
  }

  /// Asks the user to sign in and give access. Returns an access token and the
  /// email address if it is known, or null if the user cancelled.
  Future<({String token, String? email})?> connect();

  /// Stops waiting for the user, if [connect] still does.
  void cancel();

  /// An access token for the account of [email]. Pass the [expired] token to
  /// get another one. Throws a [SignedOutException] if there is no access.
  Future<String> accessToken(String email, {String? expired});

  /// Forgets the account on this device only.
  Future<void> disconnect();
}
