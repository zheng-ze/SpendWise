import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/sheets/sheet_navigation_scope.dart';

import '../../../support/ui_test_timeout.dart';

const _reader = Directionality(
  textDirection: TextDirection.ltr,
  child: _NavigationReader(),
);

class _NavigationReader extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) =>
      SheetNavigationScope.maybeOf(context) ?? const Text('no navigation');
}

void main() {
  testWidgets('a sheet outside a host finds no navigation', (tester) async {
    await tester.pumpWidget(_reader);

    expect(find.text('no navigation'), findsOneWidget);
  }, timeout: uiTestTimeout);

  testWidgets('a sheet follows the navigation its host supplies', (
    tester,
  ) async {
    await tester.pumpWidget(
      const SheetNavigationScope(navigation: Text('first'), child: _reader),
    );
    expect(find.text('first'), findsOneWidget);

    await tester.pumpWidget(
      const SheetNavigationScope(navigation: Text('second'), child: _reader),
    );

    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);
  }, timeout: uiTestTimeout);
}
