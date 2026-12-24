// Measures how long the slow steps take on this device. From apps/bizzilla:
//
//   flutter run --profile -t tool/speed_test.dart
//
// Debug builds are many times slower, so their results mean nothing.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:stitch_engine/stitch_engine.dart';

void main() {
  final lines = ValueNotifier('Running…');
  runApp(
    MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ValueListenableBuilder(
              valueListenable: lines,
              builder: (context, text, _) => SelectableText(text),
            ),
          ),
        ),
      ),
    ),
  );
  _runAll(lines);
}

Future<void> _runAll(ValueNotifier<String> lines) async {
  for (final (width, height) in [(1920, 1080), (4000, 3000)]) {
    final result = await Isolate.run(() => _measure(width, height));
    lines.value += '\n\n$result';
    debugPrint('SPEED $result');
  }
  lines.value += '\n\nFinished';
  debugPrint('SPEED finished');
  if (Platform.isWindows) exit(0);
}

String _measure(int width, int height) {
  final out = StringBuffer('$width x $height');
  final photo = _photo(width, height);
  T time<T>(String name, T Function() work) {
    final watch = Stopwatch()..start();
    final result = work();
    out.write(' | $name ${watch.elapsedMilliseconds} ms');
    return result;
  }

  final colors = time('colours (${photo.countColors()})', photo.countColors);
  assert(colors > 0);
  final chosen = time(
    'choose 50 DMC',
    () => chooseColors(photo, 50, threads: ThreadList.dmc),
  );
  time('match 50', () => matchColors(photo, chosen));
  final all = time(
    'match all DMC',
    () => matchColors(photo, ThreadList.dmc.colors),
  );
  for (final size in [2, 10, 50]) {
    time(
      'square $size',
      () => squareImage(photo, all, SquareGrid.whole(width, height, size)),
    );
  }
  time(
    'square 10 most common',
    () => squareImage(
      photo,
      all,
      SquareGrid.whole(width, height, 10),
      method: SquareMethod.mostCommon,
    ),
  );
  return '$out';
}

/// Smooth areas with a little noise, like a photo, and just as many colours.
RgbImage _photo(int width, int height) {
  final random = Random(1);
  final bytes = Uint8List(width * height * 3);
  for (var y = 0, i = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final u = x / width * 6, v = y / height * 6;
      for (final wave in [
        sin(u + v),
        sin(u * 1.7 - v + 1),
        cos(v * 1.3 + u * 0.4),
      ]) {
        bytes[i++] = (127 + 105 * wave + random.nextInt(16)).toInt();
      }
    }
  }
  return RgbImage(width, height, bytes);
}
