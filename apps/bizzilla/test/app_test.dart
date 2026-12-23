import 'package:bizzilla/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the name, and credits Cstitch under About', (
    tester,
  ) async {
    await tester.pumpWidget(const BizzillaApp());
    expect(find.text('Bizzilla'), findsOneWidget);

    await tester.tap(find.byTooltip('About Bizzilla'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cstitch by Tom Klein'), findsOneWidget);
    expect(find.textContaining('GNU GPL, version 3 or later'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
