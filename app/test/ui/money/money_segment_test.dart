import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/money/money_segment.dart';

void main() {
  test('Money starts on Accounts and shows the chosen segment', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(moneySegmentProvider, (_, _) {});

    expect(container.read(moneySegmentProvider), MoneySegment.accounts);

    container.read(moneySegmentProvider.notifier).value = MoneySegment.plans;

    expect(container.read(moneySegmentProvider), MoneySegment.plans);
  });
}
