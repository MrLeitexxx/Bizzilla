import 'dart:convert';
import 'dart:typed_data';

import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:test/test.dart';

Uint8List file(String xml, [List<int> rest = const [10, 0, 0, 0, 2, 7, 8]]) =>
    Uint8List.fromList([...utf8.encode(xml), ...rest]);

String square(String inner) =>
    '''
<cstitch version="0.9.8"><color_compare><color_compare_image>
<index>3</index><hidden>true</hidden><creation_mode>DMC</creation_mode>
<color_list>(1,2,3);(255,255,255)</color_list>
<square_window><square_window_image><index>1</index><hidden>false</hidden>
<creation_mode>mode</creation_mode>$inner
</square_window_image></square_window>
</color_compare_image></color_compare></cstitch>''';

void main() {
  test('reads the photo and the versions', () {
    final p = CstitchProject.parse(
      file(square('<square_dimension>4</square_dimension>')),
    );
    expect(p.photo, [7, 8]);
    expect(p.photoColorCount, 0);
    final colors = p.colorVersions.single;
    expect((colors.index, colors.hidden), (3, true));
    expect(colors.mode, CstitchColorMode.allDmc);
    expect(colors.colors, [0x010203, 0xffffff]);
    final pattern = colors.squareVersions.single;
    expect((pattern.squareSize, pattern.useMedian), (4, false));
    expect(pattern.edits, isEmpty);
  });

  test('compares versions as Cstitch does', () {
    bool newer(String version) =>
        CstitchProject.parse(file('<cstitch version="$version"></cstitch>'))
            .isNewerThan('0.9.5.29');
    expect(newer('0.9.5.30'), isTrue);
    expect(newer('0.9.10'), isTrue);
    expect(newer('0.9.5.29'), isFalse);
    expect(newer('0.9.5.3'), isFalse);
  });

  test('refuses damaged files with a FormatException', () {
    const ok = '<cstitch version="1"></cstitch>';
    final bad = {
      'empty': Uint8List(0),
      'another kind': file('hello'),
      'no photo': file(ok, []),
      'half a photo': file(ok, [10, 0, 0, 0, 9, 7]),
      'huge photo': file(ok, [10, 255, 255, 255, 255, 7]),
      'bad XML': file('<cstitch version="1"><a></cstitch>'),
      'bad text': Uint8List.fromList([0xff, 0xfe, ...file(ok)]),
      'no version': file('<cstitch></cstitch>'),
      'no square size': file(square('')),
      'square size 0': file(square('<square_dimension>0</square_dimension>')),
      'bad colour': file(
        square('<square_dimension>4</square_dimension>')
            .replaceFirst('255,255,255', '256,0,0'),
      ),
      'bad mode': file(
        square('<square_dimension>4</square_dimension>')
            .replaceFirst('>DMC<', '>XYZ<'),
      ),
      'bad tool': file(
        square(
          '<square_dimension>4</square_dimension><history><backward_history>'
          '<history_item><tool>x</tool></history_item></backward_history>'
          '</history>',
        ),
      ),
    };
    bad.forEach((name, bytes) {
      expect(
        () => CstitchProject.parse(bytes),
        throwsFormatException,
        reason: name,
      );
    });
  });
}
