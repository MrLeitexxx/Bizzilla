import 'dart:math';

/// A new random ID for a project or chart.
String newId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

final _valid = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Returns [id] if it's safe to use in a file name. Otherwise throws a
/// [FormatException].
String checkId(Object? id) => id is String && _valid.hasMatch(id)
    ? id
    : throw FormatException('Bad ID', id);
