import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'google_auth.dart';
import 'protected_file.dart';

/// Signs in with the browser, which returns to a web server on this computer.
///
/// See https://developers.google.com/identity/protocols/oauth2/native-app.
class GoogleAuthDesktop implements GoogleAuth {
  GoogleAuthDesktop(
    this._client,
    this._refreshToken, {
    required this._clientId,
    required this._clientSecret,
    this._openBrowser = launchUrl,
  });

  static const _tokenUrl = 'https://oauth2.googleapis.com/token';

  final http.Client _client;

  /// Gives new access tokens until the user withdraws access.
  final ProtectedFile _refreshToken;
  final String _clientId;

  /// Google expects this, although it can't be secret in a desktop app. The
  /// code verifier is what protects the sign-in.
  final String _clientSecret;
  final Future<bool> Function(Uri url) _openBrowser;

  Completer<Uri?>? _answer;
  ({String token, DateTime expiresAt})? _access;

  @override
  Future<({String token, String? email})?> connect() async {
    cancel();
    final answer = _answer = Completer<Uri?>();
    final verifier = _random();
    final state = _random();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final redirect = 'http://127.0.0.1:${server.port}';
    final requests = server.listen((request) => _handle(request, state));
    final Uri? uri;
    try {
      final url = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': _clientId,
        'redirect_uri': redirect,
        'response_type': 'code',
        'scope': driveScope,
        'state': state,
        'code_challenge': _encode(sha256.convert(ascii.encode(verifier)).bytes),
        'code_challenge_method': 'S256',
        'access_type': 'offline',
        // Without this, Google only gives a refresh token the first time.
        'prompt': 'select_account consent',
      });
      if (!await _openBrowser(url)) {
        throw const BackupException('Could not open the browser.');
      }
      uri = await answer.future.timeout(
        const Duration(minutes: 10),
        onTimeout: () => null,
      );
    } finally {
      await requests.cancel();
      await server.close();
      if (identical(_answer, answer)) _answer = null;
    }
    final code = uri?.queryParameters['code'];
    if (code == null) return null;

    final tokens = await _requestTokens({
      'grant_type': 'authorization_code',
      'code': code,
      'code_verifier': verifier,
      'redirect_uri': redirect,
    });
    final scopes = (tokens['scope'] as String? ?? '').split(' ');
    if (!scopes.contains(driveScope)) {
      throw const BackupException(
        'Bizzilla did not get access to Google Drive. Connect again and '
        'allow it.',
      );
    }
    await _refreshToken.write(tokens['refresh_token'] as String);
    return (token: _access!.token, email: null);
  }

  Future<void> _handle(HttpRequest request, String state) async {
    final uri = request.uri;
    final response = request.response;
    final answer = _answer;
    // Anything on this computer can send requests, and browsers ask for icons.
    if (uri.queryParameters['state'] != state || answer == null) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }
    final title = uri.queryParameters.containsKey('code')
        ? 'Almost done'
        : 'Not connected';
    response.headers.contentType = ContentType.html;
    response.write(
      '<!DOCTYPE html><html lang="en"><meta charset="utf-8">'
      '<title>Bizzilla</title>'
      '<body style="font-family:system-ui;margin:4rem;color-scheme:light dark">'
      '<h1>$title</h1>'
      '<p>You can close this page and go back to Bizzilla.</p>',
    );
    await response.close();
    if (!answer.isCompleted) answer.complete(uri);
  }

  @override
  void cancel() {
    final answer = _answer;
    if (answer != null && !answer.isCompleted) answer.complete(null);
  }

  @override
  Future<String> accessToken(String email, {String? expired}) async {
    final access = _access;
    if (access != null &&
        access.token != expired &&
        access.expiresAt.isAfter(DateTime.now())) {
      return access.token;
    }
    final refreshToken = await _refreshToken.read();
    if (refreshToken == null) throw const SignedOutException();
    await _requestTokens({
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
    });
    return _access!.token;
  }

  Future<Map<String, Object?>> _requestTokens(Map<String, String> data) async {
    final response = await _client
        .post(
          Uri.parse(_tokenUrl),
          body: {
            ...data,
            'client_id': _clientId,
            'client_secret': _clientSecret,
          },
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      // The user withdrew access, or Google ended it.
      if (response.body.contains('invalid_grant')) {
        await disconnect();
        throw const SignedOutException();
      }
      throw BackupException(
        'Google returned an error (${response.statusCode}) while signing in. '
        'Try again later.',
        mayRetry: response.statusCode >= 500,
      );
    }
    final tokens = jsonDecode(response.body) as Map<String, Object?>;
    final seconds = tokens['expires_in'] as int;
    _access = (
      token: tokens['access_token'] as String,
      // A minute less, so that it doesn't expire on the way.
      expiresAt: DateTime.now().add(Duration(seconds: seconds - 60)),
    );
    return tokens;
  }

  @override
  Future<void> disconnect() async {
    _access = null;
    await _refreshToken.delete();
  }

  static String _random() {
    final random = Random.secure();
    return _encode([for (var i = 0; i < 32; i++) random.nextInt(256)]);
  }

  static String _encode(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}
