@TestOn('windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:bizzilla/backup/google_auth.dart';
import 'package:bizzilla/backup/google_auth_desktop.dart';
import 'package:bizzilla/backup/protected_file.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_google.dart';

void main() {
  late Directory directory;
  late File file;
  late FakeGoogle google;
  late Uri opened;

  /// What the user does in the browser, with Google's redirect address.
  late Future<void> Function(Uri redirect, String state) user;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('bizzilla');
    file = File('${directory.path}/google.bin');
    google = FakeGoogle()
      ..tokenAnswer = {
        'access_token': 'access1',
        'refresh_token': 'secret-refresh',
        'expires_in': 3600,
        'scope': driveScope,
      };
  });
  tearDown(() => directory.deleteSync(recursive: true));

  GoogleAuthDesktop auth() => GoogleAuthDesktop(
    google.client,
    ProtectedFile(file),
    clientId: 'client',
    clientSecret: 'client-secret',
    openBrowser: (url) async {
      opened = url;
      final query = url.queryParameters;
      user(Uri.parse(query['redirect_uri']!), query['state']!).ignore();
      return true;
    },
  );

  Future<int> visit(Uri redirect, Map<String, String> query) async {
    final client = HttpClient();
    final request = await client.getUrl(
      redirect.replace(queryParameters: query),
    );
    final response = await request.close();
    await response.drain<void>();
    client.close();
    return response.statusCode;
  }

  test('signs in with the browser and stays signed in', () async {
    final statuses = <int>[];
    user = (redirect, state) async {
      // Not from Google, because it does not know the state.
      statuses.add(await visit(redirect, {'code': 'x', 'state': 'wrong'}));
      statuses.add(await visit(redirect, {'code': 'code1', 'state': state}));
    };
    final result = await auth().connect();
    expect(result!.token, 'access1');
    expect(statuses.first, 404);
    expect(opened.queryParameters['scope'], driveScope);

    final form = google.tokenForms.single;
    expect(form['code'], 'code1');
    expect(form['redirect_uri'], opened.queryParameters['redirect_uri']);
    expect(
      opened.queryParameters['code_challenge'],
      base64Url
          .encode(sha256.convert(ascii.encode(form['code_verifier']!)).bytes)
          .replaceAll('=', ''),
    );
    expect(latin1.decode(file.readAsBytesSync()), isNot(contains('secret')));

    // After a restart.
    google.tokenAnswer = {'access_token': 'access2', 'expires_in': 3600};
    final restarted = auth();
    expect(await restarted.accessToken('a@b.c'), 'access2');
    expect(google.tokenForms.last['refresh_token'], 'secret-refresh');
    await restarted.accessToken('a@b.c');
    expect(google.tokenForms, hasLength(2));
    await restarted.accessToken('a@b.c', expired: 'access2');
    expect(google.tokenForms, hasLength(3));
  });

  test('returns null if the user refuses or cancels', () async {
    user = (redirect, state) async {
      await visit(redirect, {'error': 'access_denied', 'state': state});
    };
    expect(await auth().connect(), isNull);

    late final GoogleAuthDesktop waiting;
    user = (_, _) async => waiting.cancel();
    waiting = auth();
    expect(await waiting.connect(), isNull);
    expect(file.existsSync(), isFalse);
  });

  test('needs the access to Drive', () async {
    user = (redirect, state) async {
      await visit(redirect, {'code': 'code1', 'state': state});
    };
    google.tokenAnswer = {...google.tokenAnswer, 'scope': 'openid'};
    await expectLater(auth().connect(), throwsA(isA<BackupException>()));
    expect(file.existsSync(), isFalse);
  });

  test('notices that access was withdrawn', () async {
    await ProtectedFile(file).write('old');
    google
      ..tokenStatus = 400
      ..tokenAnswer = {'error': 'invalid_grant'};
    await expectLater(
      auth().accessToken('a@b.c'),
      throwsA(isA<SignedOutException>()),
    );
    expect(file.existsSync(), isFalse);
  });

  test('passing trouble at Google does not sign the user out', () async {
    await ProtectedFile(file).write('old');
    google
      ..tokenStatus = 503
      ..tokenAnswer = {};
    await expectLater(
      auth().accessToken('a@b.c'),
      throwsA(isA<BackupException>().having((e) => e.mayRetry, '', isTrue)),
    );
    expect(await ProtectedFile(file).read(), 'old');
  });

  test('ignores a damaged file', () async {
    file.writeAsBytesSync([1, 2, 3]);
    expect(await ProtectedFile(file).read(), isNull);
  });
}
