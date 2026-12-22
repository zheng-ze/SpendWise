import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/inputs/amount_field.dart';
import 'package:spendwise/ui/format/money_format.dart';

import '../../../support/ui_test_timeout.dart';

void main() {
  testWidgets('the currency prefix follows whether there is text', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final field = AmountField(controller: controller, allowsNegative: false);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: field)));
    String? prefix() =>
        tester.widget<TextField>(find.byType(TextField)).decoration?.prefixText;

    expect(prefix(), isNull);

    controller.text = '5';
    await tester.pump();

    expect(prefix(), currencySymbol);
  }, timeout: uiTestTimeout);
}
