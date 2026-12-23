import 'dart:convert';
import 'dart:io';

import 'package:bizzilla/backup/google_auth.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Answers like Google's servers, as far as the app uses them.
class FakeGoogle {
  late final http.Client client = MockClient(_answer);

  /// Metadata by file ID, with the contents under `content`.
  final files = <String, Map<String, Object?>>{};
  int _nextId = 0;

  /// The only access token that works.
  String token = 'token';

  /// The forms sent to get tokens, and the next answer to them.
  final tokenForms = <Map<String, String>>[];
  int tokenStatus = 200;
  Map<String, Object?> tokenAnswer = {};

  /// Answers every Drive request with this error, if set.
  (int, String)? error;
  bool isOffline = false;

  /// Loses the end of uploads.
  bool cutsUploads = false;

  /// Smaller than the app asks for, so that tests see several pages.
  int pageSize = 2;

  Iterable<Map<String, Object?>> get folders =>
      files.values.where((file) => '${file['mimeType']}'.contains('folder'));

  /// Every backup that isn't in the bin.
  List<Map<String, Object?>> get backups => [
    for (final file in files.values)
      if (file['appProperties'] != null && file['trashed'] == false) file,
  ];

  Map<String, Object?> _add(Map<String, Object?> metadata) {
    final id = 'id${_nextId++}';
    return files[id] = {
      'id': id,
      'trashed': false,
      'createdTime': DateTime.utc(2026, 12, 1, 0, _nextId).toIso8601String(),
      ...metadata,
    };
  }

  bool _matches(Map<String, Object?> file, String query) {
    for (final [_, key!, value!] in [
      for (final match in RegExp(
        r"key='(\w+)' and value='([^']*)'",
      ).allMatches(query))
        match.groups([0, 1, 2]),
    ]) {
      if ((file['appProperties'] as Map?)?[key] != value) return false;
    }
    for (final [_, key!, value!] in [
      for (final match in RegExp(
        r"(name|mimeType) = '([^']*)'",
      ).allMatches(query))
        match.groups([0, 1, 2]),
    ]) {
      if (file[key] != value) return false;
    }
    return file['trashed'] == false;
  }

  Future<http.Response> _answer(http.Request request) async {
    if (isOffline) throw const SocketException('offline');
    final uri = request.url;
    if (uri.host == 'oauth2.googleapis.com') {
      tokenForms.add(request.bodyFields);
      return _json(tokenAnswer, status: tokenStatus);
    }
    if (error case (final status, final reason)) {
      return _json({
        'error': {
          'errors': [
            {'reason': reason},
          ],
        },
      }, status: status);
    }
    if (request.headers['Authorization'] != 'Bearer $token') {
      return _json({'error': 'unauthorized'}, status: 401);
    }
    final query = uri.queryParameters;
    Map<String, Object?> body() =>
        jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, Object?>;
    switch ((request.method, uri.path)) {
      case ('GET', '/drive/v3/about'):
        return _json({
          'user': {'emailAddress': 'ash@example.com'},
        });
      case ('GET', '/drive/v3/files'):
        final found = [
          for (final file in files.values)
            if (_matches(file, query['q']!)) {...file}..remove('content'),
        ];
        if (query['orderBy']!.endsWith('desc')) {
          found.sort(
            (a, b) => '${b['createdTime']}'.compareTo('${a['createdTime']}'),
          );
        }
        final start = int.parse(query['pageToken'] ?? '0');
        final end = start + pageSize;
        return _json({
          'files': found.skip(start).take(pageSize).toList(),
          if (end < found.length) 'nextPageToken': '$end',
        });
      case ('POST', '/drive/v3/files'):
        return _json(_add(body()));
      case ('POST', '/upload/drive/v3/files'):
        // The file only exists once its contents arrive.
        final session = base64Url.encode(request.bodyBytes);
        return http.Response(
          '',
          200,
          headers: {
            'location': 'https://www.googleapis.com/session?data=$session',
          },
        );
      case ('PUT', '/session'):
        final metadata =
            jsonDecode(utf8.decode(base64Url.decode(query['data']!))) as Map;
        final length = request.bodyBytes.length - (cutsUploads ? 1 : 0);
        final content = request.bodyBytes.sublist(0, length);
        final file = _add({
          ...metadata.cast(),
          'content': content,
          'size': '$length',
        });
        return _json({'id': file['id'], 'size': file['size']});
      case ('PATCH', final path):
        return _json(
          files[path.split('/').last]!
            ..addAll(body())
            ..['patched'] = true,
          only: const {'id'},
        );
      case ('GET', final path):
        final file = files[path.split('/').last];
        if (file == null) return _json({'error': 'notFound'}, status: 404);
        return http.Response.bytes(file['content']! as List<int>, 200);
    }
    throw UnimplementedError('${request.method} $uri');
  }

  static http.Response _json(
    Map<String, Object?> body, {
    int status = 200,
    Set<String>? only,
  }) => http.Response.bytes(
    utf8.encode(
      jsonEncode({
        for (final MapEntry(:key, :value) in body.entries)
          if (only == null || only.contains(key)) key: value,
      }),
    ),
    status,
  );
}

class FakeAuth implements GoogleAuth {
  String? token = 'token';
  String? renewedToken;
  bool isCancelled = false;

  @override
  Future<({String token, String? email})?> connect() async =>
      isCancelled ? null : (token: token!, email: null);

  @override
  void cancel() {}

  @override
  Future<String> accessToken(String email, {String? expired}) async =>
      (expired == null ? token : renewedToken) ??
      (throw const SignedOutException());

  @override
  Future<void> disconnect() async {}
}
