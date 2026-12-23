import 'dart:convert';
import 'dart:typed_data';

/// Reads values from a JSON object, and throws a [FormatException] if one is
/// missing or of the wrong kind.
extension type JsonObject._(Map<String, Object?> map) {
  JsonObject.parse(Uint8List bytes) : this.from(jsonDecode(utf8.decode(bytes)));

  JsonObject.from(Object? value)
    : map = value is Map<String, Object?>
          ? value
          : throw const FormatException('Expected an object');

  T get<T>(String key) => switch (map[key]) {
    final T value => value,
    _ => throw FormatException('"$key" is missing or wrong'),
  };

  int integer(String key, {int min = 0, int max = 0x7fffffff}) {
    final value = get<int>(key);
    if (value < min || value > max) {
      throw FormatException('"$key" is out of range: $value');
    }
    return value;
  }

  /// An array, or an empty list if it's missing.
  List<T> list<T>(String key, T Function(Object? item) read) => [
    for (final item in get<List<Object?>?>(key) ?? const []) read(item),
  ];

  /// The first of [values] whose name is stored under [key].
  T name<T extends Enum>(String key, List<T> values) {
    final name = get<String>(key);
    return values.asNameMap()[name] ??
        (throw FormatException('Unknown $key "$name"'));
  }

  /// Everything except [known], to be written back unchanged. This keeps what
  /// newer versions add.
  Map<String, Object?> without(Set<String> known) => {
    for (final MapEntry(:key, :value) in map.entries)
      if (!known.contains(key)) key: value,
  };
}

Uint8List encodeJson(Object? value) => utf8.encode(jsonEncode(value));

String colorToJson(int color) =>
    '#${color.toRadixString(16).padLeft(6, '0').toUpperCase()}';

int colorFromJson(Object? value) {
  if (value is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    return int.parse(value.substring(1), radix: 16);
  }
  throw FormatException('Bad colour', value);
}
