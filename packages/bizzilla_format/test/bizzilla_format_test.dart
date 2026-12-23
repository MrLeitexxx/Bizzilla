import 'package:bizzilla_format/bizzilla_format.dart';
import 'package:test/test.dart';

void main() {
  test('names the project file extension without a dot', () {
    expect(projectFileExtension, 'bizzilla');
  });
}
