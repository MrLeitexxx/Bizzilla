import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'google_auth.dart';

/// One backup of a project in the user's Google Drive.
class DriveBackup {
  const DriveBackup({
    required this.id,
    required this.projectId,
    required this.title,
    required this.time,
    required this.size,
    required this.hash,
    required this.device,
    required this.deviceName,
  });

  /// Drive's ID for the file.
  final String id;
  final String projectId;
  final String title;
  final DateTime time;
  final int size;

  /// The SHA-256 of the file, in hexadecimal.
  final String hash;

  /// Tells devices apart. A random ID, which says nothing about the device.
  final String device;

  /// Such as `Windows`.
  final String deviceName;
}

/// Keeps backups in a visible folder in the user's own Google Drive.
///
/// Every backup is a new file. Throws a [BackupException] if something goes
/// wrong, and a [SignedOutException] if the user has to connect again.
class Drive {
  Drive(this._client, this._auth);

  static const _folderName = 'Bizzilla';
  static const _folderType = 'application/vnd.google-apps.folder';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _uploadApi = 'https://www.googleapis.com/upload/drive/v3';

  final http.Client _client;
  final GoogleAuth _auth;

  /// The account to use, by its email address.
  String? email;

  /// Asks the user to sign in. Returns false if they cancelled.
  Future<bool> connect() => _explain(() async {
    final result = await _auth.connect();
    if (result == null) return false;
    email = result.email ?? await _emailOf(result.token);
    return true;
  });

  void cancelConnecting() => _auth.cancel();

  Future<void> disconnect() async {
    email = null;
    await _auth.disconnect();
  }

  Future<void> upload(
    Uint8List bytes, {
    required String name,
    required String projectId,
    required String title,
    required String hash,
    required String device,
    required String deviceName,
  }) => _explain(() async {
    final folder = await _folder();
    // Unlike the simpler ways to upload, this one has no limit of 5 MB. The
    // file only appears in Drive once all of it has arrived.
    final session = await _send(
      'POST',
      '$_uploadApi/files',
      query: {'uploadType': 'resumable', 'fields': 'id,size'},
      json: {
        'name': name,
        'description': title,
        'mimeType': 'application/octet-stream',
        'parents': [folder],
        'appProperties': {
          'bizzilla': 'backup',
          'project': projectId,
          'hash': hash,
          'device': device,
          'deviceName': deviceName,
        },
      },
    );
    final stored = _json(
      await _send(
        'PUT',
        session.headers['location'] ??
            (throw const BackupException('Google Drive gave no address.')),
        bytes: bytes,
      ),
    );
    if (stored['size'] != '${bytes.length}') {
      throw const BackupException(
        'Google Drive didn’t store the whole file.',
        mayRetry: true,
      );
    }
  });

  /// All backups of the user, the newest first. Also finds them if the user
  /// moved them or renamed the folder. With [projectId], only those of one
  /// project.
  Future<List<DriveBackup>> list({String? projectId}) => _explain(() async {
    final files = await _find(
      "appProperties has { key='bizzilla' and value='backup' } "
      '${projectId == null ? '' : "and appProperties has { key='project' "
                "and value='$projectId' } "}'
      'and trashed = false',
      orderBy: 'createdTime desc',
    );
    return [for (final file in files) ?_backupFrom(file)];
  });

  static DriveBackup? _backupFrom(Map<String, Object?> file) => switch (file) {
    {
      'id': final String id,
      'name': final String name,
      'createdTime': final String time,
      'appProperties':
          {'project': final String projectId, 'hash': final String hash} &&
          final Map<Object?, Object?> own,
    } =>
      DriveBackup(
        id: id,
        projectId: projectId,
        title: file['description'] as String? ?? name,
        time: DateTime.parse(time),
        size: int.tryParse('${file['size']}') ?? 0,
        hash: hash,
        device: '${own['device'] ?? ''}',
        deviceName: '${own['deviceName'] ?? ''}',
      ),
    _ => null,
  };

  Future<Uint8List> download(String id) => _explain(() async {
    final response = await _send(
      'GET',
      '$_api/files/$id',
      query: {'alt': 'media'},
    );
    return response.bodyBytes;
  });

  /// Moves a backup to Drive's bin, where it stays for 30 days.
  Future<void> bin(String id) => _explain(
    () => _send('PATCH', '$_api/files/$id', json: {'trashed': true}),
  );

  /// The ID of the folder, which is created if it does not exist.
  Future<String> _folder() async {
    final folders = await _find(
      "name = '$_folderName' and mimeType = '$_folderType' "
      'and trashed = false',
      orderBy: 'createdTime',
    );
    if (folders.isNotEmpty) return folders.first['id']! as String;
    final response = await _send(
      'POST',
      '$_api/files',
      json: {'name': _folderName, 'mimeType': _folderType},
    );
    return _json(response)['id']! as String;
  }

  Future<List<Map<String, Object?>>> _find(
    String query, {
    required String orderBy,
  }) async {
    final files = <Map<String, Object?>>[];
    String? page;
    do {
      final answer = _json(
        await _send(
          'GET',
          '$_api/files',
          query: {
            'q': query,
            'orderBy': orderBy,
            'fields':
                'nextPageToken,'
                'files(id,name,description,createdTime,size,appProperties)',
            'pageSize': '100',
            'pageToken': ?page,
          },
        ),
      );
      files.addAll((answer['files']! as List).cast());
      page = answer['nextPageToken'] as String?;
    } while (page != null);
    return files;
  }

  Future<String> _emailOf(String token) async {
    final response = await _client.get(
      Uri.parse('$_api/about?fields=user(emailAddress)'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (response.statusCode != 200) throw _errorFrom(response);
    final user = _json(response)['user']! as Map<String, Object?>;
    return user['emailAddress']! as String;
  }

  static Map<String, Object?> _json(http.Response response) =>
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, Object?>;

  Future<http.Response> _send(
    String method,
    String url, {
    Map<String, String>? query,
    Object? json,
    Uint8List? bytes,
  }) async {
    final account = email;
    if (account == null) throw const SignedOutException();
    Future<http.Response> send(String token) async {
      var uri = Uri.parse(url);
      if (query != null) uri = uri.replace(queryParameters: query);
      final request = http.Request(method, uri)
        ..headers['Authorization'] = 'Bearer $token';
      if (json != null) {
        request
          ..headers['Content-Type'] = 'application/json; charset=UTF-8'
          ..bodyBytes = utf8.encode(jsonEncode(json));
      } else if (bytes != null) {
        request
          ..headers['Content-Type'] = 'application/octet-stream'
          ..bodyBytes = bytes;
      }
      return http.Response.fromStream(
        await _client.send(request),
        // Long enough for a large photo on a slow connection.
      ).timeout(const Duration(minutes: 10));
    }

    final token = await _auth.accessToken(account);
    var response = await send(token);
    if (response.statusCode == 401) {
      response = await send(await _auth.accessToken(account, expired: token));
    }
    if (response.statusCode >= 300) throw _errorFrom(response);
    return response;
  }

  /// Turns errors of the connection into messages for the user.
  Future<T> _explain<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception catch (error) {
      if (error is SocketException ||
          error is http.ClientException ||
          error is HttpException ||
          error is HandshakeException ||
          error is TimeoutException) {
        throw const BackupException(
          'Google Drive can’t be reached. Check your internet connection.',
          mayRetry: true,
        );
      }
      rethrow;
    }
  }

  static BackupException _errorFrom(http.Response response) {
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final status = response.statusCode;
    if (body.contains('storageQuotaExceeded')) {
      return const BackupException('Your Google Drive is full.');
    }
    if (body.contains('accessNotConfigured')) {
      return const BackupException(
        'The Google Drive API is turned off for this app.',
      );
    }
    if (status == 401 ||
        body.contains('insufficientPermissions') ||
        body.contains('ACCESS_TOKEN_SCOPE_INSUFFICIENT')) {
      return const BackupException(
        'Bizzilla has no access to Google Drive. Disconnect, connect again '
        'and allow it.',
      );
    }
    if (status == 404) {
      return const BackupException('This file is no longer in Google Drive.');
    }
    return BackupException(
      'Google returned an error ($status). Try again later.',
      mayRetry: status == 429 || status == 403 || status >= 500,
    );
  }
}
