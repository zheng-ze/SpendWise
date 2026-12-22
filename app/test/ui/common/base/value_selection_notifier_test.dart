import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

class _Count extends ValueSelectionNotifier<int> {
  @override
  int initial() => 1;
}

final _countProvider = NotifierProvider<_Count, int>(_Count.new);

void main() {
  test('starts at the initial value and keeps the assigned one', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(_countProvider.notifier);

    expect(notifier.value, 1);

    notifier.value = 2;

    expect(notifier.value, 2);
    expect(container.read(_countProvider), 2);
  });
}
