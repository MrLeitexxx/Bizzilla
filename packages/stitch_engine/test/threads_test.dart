import 'dart:io';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

import '../tool/generate_threads.dart';

final _lists = [
  for (final brand in ThreadBrand.values) ThreadList.of(brand),
  ThreadList.oldDmc,
  ThreadList.cstitchDmc,
  ThreadList.cstitchAnchor,
];

void main() {
  // Tests run from the package's folder or from the workspace's.
  final root = Directory('data').existsSync() ? '.' : '../..';

  test('thread_data.dart matches data/threads', () {
    final file = File('$root/packages/stitch_engine/lib/src/thread_data.dart');
    expect(
      file.readAsStringSync().replaceAll('\r\n', '\n'),
      generate('$root/data/threads'),
      reason: 'run tool/generate_threads.dart',
    );
  });

  test('has every thread, in order', () {
    expect(ThreadList.dmc.threads, hasLength(489));
    expect(ThreadList.anchor.threads, hasLength(444));
    expect(ThreadList.madeira.threads, hasLength(369));
    expect(ThreadList.cosmo.threads, hasLength(500));
    expect(ThreadList.oldDmc.threads, hasLength(427));
    expect(ThreadList.cstitchDmc.threads, hasLength(454));
    expect(ThreadList.cstitchAnchor.threads, hasLength(444));
    expect(ThreadList.dmc.threads.first.code, 'White');
  });

  test('finds threads by number and by colour', () {
    final black = ThreadList.dmc.withCode('310')!;
    expect('$black', 'DMC 310');
    expect(black.name, 'Black');
    expect(ThreadList.dmc.withColor(black.color), same(black));
    expect(ThreadList.dmc.withCode('nope'), isNull);
  });

  test('no two threads of a brand share a number or a colour', () {
    for (final brand in ThreadBrand.values) {
      final threads = ThreadList.of(brand).threads;
      expect(threads.map((t) => t.code).toSet(), hasLength(threads.length));
      expect(threads.map((t) => t.color).toSet(), hasLength(threads.length));
      for (final thread in threads) {
        expect(StitchColor(thread.color, brand).thread, same(thread));
      }
    }
  });

  test('threads from Cstitch keep their numbers', () {
    for (final list in [ThreadList.cstitchDmc, ThreadList.cstitchAnchor]) {
      for (final thread in list.threads) {
        expect(ThreadList.find(list.brand, thread.color)!.code, thread.code);
      }
    }
  });

  test('light threads look light and dark ones dark', () {
    // Cstitch shows some of these the other way round.
    int light(String code) => ThreadList.anchor.withCode(code)!.color.intensity;
    expect(light('1043'), greaterThan(light('1044')));
    expect(light('1042'), greaterThan(light('1044')));
    expect(ThreadList.anchor.withCode('1050')!.color, isNot(Rgb.fromValue(0)));
  });

  test('every thread is the closest to its own colour', () {
    for (final list in _lists) {
      for (final thread in list.threads) {
        expect(list.closestTo(thread.color).color, thread.color);
      }
    }
  });
}
