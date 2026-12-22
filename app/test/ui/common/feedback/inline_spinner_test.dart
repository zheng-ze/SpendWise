import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/feedback/inline_spinner.dart';

import '../../../support/ui_test_timeout.dart';

void main() {
  testWidgets('the spinner takes the requested size', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Center(child: InlineSpinner(size: 12))),
    );

    expect(tester.getSize(find.byType(InlineSpinner)), const Size.square(12));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  }, timeout: uiTestTimeout);
}
