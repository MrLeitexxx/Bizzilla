import 'package:bizzilla/app.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  testWidgets('shows the name, and credits Cstitch under About', (
    tester,
  ) async {
    await tester.pumpWidget(BizzillaApp(storage: temporaryStorage()));
    expect(find.text('Bizzilla'), findsOneWidget);
    expect(find.text('New from a photo'), findsOneWidget);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About Bizzilla'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cstitch by Tom Klein'), findsOneWidget);
    expect(find.textContaining('GNU GPL, version 3 or later'), findsOneWidget);
    expect(find.text('Source code'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
