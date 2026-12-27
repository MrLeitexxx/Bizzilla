// Copies data/threads/*.csv into lib/src/thread_data.dart, so that the lists
// are available on every platform without reading files.
import 'dart:io';

const _lists = {
  'dmcCsv': 'dmc.csv',
  'anchorCsv': 'anchor.csv',
  'madeiraCsv': 'madeira.csv',
  'cosmoCsv': 'cosmo.csv',
  'oldDmcCsv': 'dmc_before_0.9.5.30.csv',
  'cstitchAnchorCsv': 'anchor_cstitch.csv',
};

/// The text of thread_data.dart for the current lists in [folder].
String generate(String folder) {
  final out = StringBuffer(
    '// Made by tool/generate_threads.dart from data/threads. Do not edit.\n',
  );
  _lists.forEach((name, file) {
    final csv = File('$folder/$file').readAsStringSync();
    out.write("\nconst $name = r'''\n${csv.replaceAll('\r\n', '\n')}''';\n");
  });
  return out.toString();
}

void main() =>
    File('lib/src/thread_data.dart')
        .writeAsStringSync(generate('../../data/threads'));
