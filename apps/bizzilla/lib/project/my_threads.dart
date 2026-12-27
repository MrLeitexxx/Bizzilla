import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:stitch_engine/stitch_engine.dart';

import 'storage.dart';

/// How many skeins the user has of each thread, by its number. 0 if they have
/// the thread, but didn't say how much.
typedef ThreadStock = Map<ThreadBrand, Map<String, int>>;

/// The threads that the user has. They belong to the device, not to a project.
class MyThreads extends ChangeNotifier {
  MyThreads(this._storage) {
    final saved = _storage.get<Map<String, Object?>>(_setting) ?? const {};
    for (final brand in ThreadBrand.values) {
      if (saved[brand.name] case final Map<String, Object?> codes) {
        _stock[brand] = {
          for (final MapEntry(key: code, value: skeins) in codes.entries)
            if (skeins is int) code: skeins.clamp(0, maxSkeins),
        };
      }
    }
  }

  static const _setting = 'myThreads';
  static const maxSkeins = 999;

  final Storage _storage;
  final ThreadStock _stock = {};
  final _lists = <ThreadBrand, ThreadList>{};

  /// The threads of [brand] that the user has. May be empty.
  ThreadList listOf(ThreadBrand brand) =>
      _lists[brand] ??= ThreadList.of(brand)
          .only(_stock[brand]?.keys ?? const []);

  bool hasAny(ThreadBrand brand) => listOf(brand).threads.isNotEmpty;

  bool has(ThreadBrand brand, String code) =>
      _stock[brand]?.containsKey(code) ?? false;

  /// The number of skeins, or 0 if that isn't known.
  int skeinsOf(ThreadBrand brand, String code) => _stock[brand]?[code] ?? 0;

  /// Whether there is enough for [needed] skeins, as far as is known.
  bool hasEnough(ThreadBrand brand, String code, int needed) {
    final skeins = skeinsOf(brand, code);
    return has(brand, code) && (skeins == 0 || skeins >= needed);
  }

  void add(ThreadBrand brand, String code, [int skeins = 0]) =>
      _change(() => (_stock[brand] ??= {})[code] = skeins.clamp(0, maxSkeins));

  void remove(ThreadBrand brand, String code) =>
      _change(() => _stock[brand]?.remove(code));

  /// Adds every thread of [brand] that isn't there yet.
  void addAll(ThreadBrand brand) => _change(() {
    final codes = _stock[brand] ??= {};
    for (final thread in ThreadList.of(brand).threads) {
      codes.putIfAbsent(thread.code, () => 0);
    }
  });

  void clear(ThreadBrand brand) => _change(() => _stock.remove(brand));

  /// Adds [stock], or puts it in place of everything there is.
  void take(ThreadStock stock, {required bool replace}) => _change(() {
    if (replace) _stock.clear();
    stock.forEach((brand, codes) => (_stock[brand] ??= {}).addAll(codes));
  });

  void _change(void Function() change) {
    change();
    _lists.clear();
    unawaited(
      _storage.set(_setting, {
        for (final MapEntry(key: brand, value: codes) in _stock.entries)
          brand.name: {...codes},
      }),
    );
    notifyListeners();
  }

  bool get isEmpty => !ThreadBrand.values.any(hasAny);

  /// A table that spreadsheets can open too.
  String toCsv() => [
    'Brand,Number,Name,Skeins',
    for (final brand in ThreadBrand.values)
      for (final Thread(:code, :name) in listOf(brand).threads)
        [
          brand.label,
          code,
          name,
          if (skeinsOf(brand, code) case final skeins when skeins > 0)
            '$skeins'
          else
            '',
        ].map(_quoted).join(','),
    '',
  ].join('\r\n');

  static String _quoted(String text) => text.contains(RegExp('[",\r\n]'))
      ? '"${text.replaceAll('"', '""')}"'
      : text;

  /// Reads what [toCsv] wrote, also after a spreadsheet saved it again. Says
  /// how many lines had a thread that isn't known. Throws a [FormatException]
  /// if there are no threads at all.
  static (ThreadStock, int unknown) fromCsv(String text) {
    final lines = text
        .replaceFirst('\ufeff', '')
        .split(RegExp('\r\n|\r|\n'))
        .where((line) => line.trim().isNotEmpty);
    final brands = {
      for (final brand in ThreadBrand.values) brand.label.toLowerCase(): brand,
    };
    final stock = <ThreadBrand, Map<String, int>>{};
    var unknown = 0;
    for (final (i, line) in lines.indexed) {
      final cells = _cellsOf(line);
      final brand = brands[cells.first.toLowerCase()];
      final code = cells.length < 2 ? null : _codeOf(brand, cells[1]);
      if (code == null) {
        // The first line has the names of the columns.
        if (i > 0) unknown++;
        continue;
      }
      final skeins = num.tryParse(cells.elementAtOrNull(3) ?? '') ?? 0;
      (stock[brand!] ??= {})[code] = skeins.clamp(0, maxSkeins).ceil();
    }
    if (stock.isEmpty) throw const FormatException('Not a list of threads');
    return (stock, unknown);
  }

  /// Spreadsheets take the zeros from numbers such as `01`.
  static String? _codeOf(ThreadBrand? brand, String text) {
    if (brand == null) return null;
    final list = ThreadList.of(brand);
    for (final code in [text, '0$text', '00$text', text.toUpperCase()]) {
      if (list.withCode(code) != null) return code;
    }
    return null;
  }

  /// Some countries use semicolons, since they need the comma for numbers.
  static List<String> _cellsOf(String line) => [
    for (final cell in RegExp(
      '(?:^|[,;\t])("(?:[^"]|"")*"|[^,;\t]*)',
    ).allMatches(line))
      switch (cell[1]!.trim()) {
        final text when text.length > 1 && text.startsWith('"') =>
          text.substring(1, text.length - 1).replaceAll('""', '"').trim(),
        final text => text,
      },
  ];
}
