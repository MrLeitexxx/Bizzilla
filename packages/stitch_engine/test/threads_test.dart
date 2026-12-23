import 'dart:io';

import 'package:stitch_engine/stitch_engine.dart';
import 'package:test/test.dart';

import '../tool/generate_threads.dart';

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
    expect(ThreadList.dmc.threads, hasLength(454));
    expect(ThreadList.anchor.threads, hasLength(444));
    expect(ThreadList.oldDmc.threads, hasLength(427));
    expect(ThreadList.dmc.threads.first.code, 'White');
  });

  test('finds threads by number and by colour', () {
    final black = ThreadList.dmc.withCode('310')!;
    expect('$black', 'DMC 310');
    expect(black.name, 'Black');
    expect(ThreadList.dmc.withColor(black.color), same(black));
    expect(ThreadList.dmc.withCode('nope'), isNull);
  });

  test('every thread is the closest to its own colour', () {
    for (final list in [ThreadList.dmc, ThreadList.anchor, ThreadList.oldDmc]) {
      for (final thread in list.threads) {
        expect(list.closestTo(thread.color).color, thread.color);
      }
    }
  });
}
