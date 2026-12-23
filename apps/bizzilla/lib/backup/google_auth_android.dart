import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'google_auth.dart';

/// Uses the Google accounts of the Android device.
class GoogleAuthAndroid implements GoogleAuth {
  GoogleAuthAndroid({required this._webClientId});

  final String _webClientId;

  late final Future<void> _ready = GoogleSignIn.instance.initialize(
    serverClientId: _webClientId,
  );

  @override
  Future<({String token, String? email})?> connect() async {
    await _ready;
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = await _authorize(account.email, mayAsk: true);
      return token == null ? null : (token: token, email: account.email);
    } on GoogleSignInException catch (error) {
      final details = error.description ?? '';
      // 16 is what Google Play services call a refusal to give access.
      if (error.code == GoogleSignInExceptionCode.canceled ||
          details.contains(' 16: ')) {
        return null;
      }
      throw BackupException(
        details.startsWith('No credential available')
            ? 'Add a Google account in the settings of your device first.'
            : _explain(error),
      );
    }
  }

  @override
  void cancel() {}

  @override
  Future<String> accessToken(String email, {String? expired}) async {
    await _ready;
    final platform = GoogleSignInPlatform.instance;
    if (expired != null) {
      await platform.clearAuthorizationToken(
        ClearAuthorizationTokenParams(accessToken: expired),
      );
    }
    try {
      return await _authorize(email, mayAsk: false) ??
          (throw const SignedOutException());
    } on GoogleSignInException catch (error) {
      throw BackupException(_explain(error), mayRetry: true);
    }
  }

  static String _explain(GoogleSignInException error) =>
      'Could not sign in with Google. Check your internet connection and try '
      'again. (${error.code.name}: ${error.description})';

  /// `GoogleSignIn` only does this for an account that signed in since the app
  /// started, and would show a dialog for that every time.
  Future<String?> _authorize(String email, {required bool mayAsk}) async {
    final result = await GoogleSignInPlatform.instance
        .clientAuthorizationTokensForScopes(
          ClientAuthorizationTokensForScopesParameters(
            request: AuthorizationRequestDetails(
              scopes: const [driveScope],
              userId: null,
              email: email,
              promptIfUnauthorized: mayAsk,
            ),
          ),
        );
    return result?.accessToken;
  }

  @override
  Future<void> disconnect() async {
    await _ready;
    // Not `disconnect()`, which would also end the access of the user's other
    // devices.
    await GoogleSignIn.instance.signOut();
  }
}
