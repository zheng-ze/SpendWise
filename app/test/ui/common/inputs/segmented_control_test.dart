import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/inputs/segmented_control.dart';

import '../../../support/pump_app.dart';
import '../../../support/ui_test_timeout.dart';

void main() {
  testWidgets('a disabled segment ignores taps and says so', (tester) async {
    final semantics = tester.ensureSemantics();
    final chosen = <int>[];
    final control = SegmentedControl<int>(
      value: 1,
      onChanged: chosen.add,
      options: const [
        SegmentedOption(value: 1, label: 'One'),
        SegmentedOption(value: 2, label: 'Two', enabled: false),
      ],
    );
    await pumpApp(tester, Material(child: control));

    await tester.tap(find.text('Two'));

    expect(chosen, isEmpty);
    expect(
      tester.getSemantics(find.text('One')),
      isSemantics(isSelected: true, isEnabled: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.text('Two')),
      isSemantics(isSelected: false, isEnabled: false, isButton: true),
    );
    semantics.dispose();
  }, timeout: uiTestTimeout);
}
