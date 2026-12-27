import 'package:flutter_test/flutter_test.dart';

import '../../../support/number_pad_support.dart';

const _testTimeout = Timeout(Duration(seconds: 30));

void main() {
  testWidgets('a screen reader tap activates every kind of key', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final taps = await pumpNumberPad(tester);

    for (final label in ['7', '0', 'Decimal point', 'Backspace']) {
      tester.semantics.tap(find.semantics.byLabel(label));
    }
    await tester.pump();

    expect(taps.digits, ['7', '0']);
    expect(taps.decimals, 1);
    expect(taps.backspaces, 1);
    handle.dispose();
  }, timeout: _testTimeout);

  testWidgets('a disabled pad offers a screen reader no tap', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpNumberPad(tester, enabled: false);

    expect(
      tester.getSemantics(find.bySemanticsLabel('7')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    handle.dispose();
  }, timeout: _testTimeout);
}
