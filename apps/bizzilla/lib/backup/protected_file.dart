import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Keeps one secret in a file that only this Windows user can decrypt.
class ProtectedFile {
  const ProtectedFile(this._file);

  /// CRYPTPROTECT_UI_FORBIDDEN, which the package does not have.
  static const _noDialogs = 0x1;

  final File _file;

  /// Null if there is none, or if it comes from another user or computer.
  Future<String?> read() async {
    if (!await _file.exists()) return null;
    final bytes = _convert(await _file.readAsBytes(), protect: false);
    return bytes == null ? null : utf8.decode(bytes);
  }

  Future<void> write(String secret) async {
    final bytes = _convert(utf8.encode(secret), protect: true);
    if (bytes == null) {
      throw const FileSystemException('Windows could not encrypt the sign-in.');
    }
    await _file.writeAsBytes(bytes, flush: true);
  }

  Future<void> delete() async {
    if (await _file.exists()) await _file.delete();
  }

  static Uint8List? _convert(Uint8List bytes, {required bool protect}) =>
      using((arena) {
        final data = arena<Uint8>(bytes.length);
        data.asTypedList(bytes.length).setAll(0, bytes);
        final input = arena<CRYPT_INTEGER_BLOB>();
        input.ref
          ..cbData = bytes.length
          ..pbData = data;
        final output = arena<CRYPT_INTEGER_BLOB>();
        final result = protect
            ? CryptProtectData(input, null, null, null, _noDialogs, output)
            : CryptUnprotectData(input, null, null, null, _noDialogs, output);
        if (!result.value) return null;
        final converted = Uint8List.fromList(
          output.ref.pbData.asTypedList(output.ref.cbData),
        );
        LocalFree(HLOCAL(output.ref.pbData));
        return converted;
      });
}
