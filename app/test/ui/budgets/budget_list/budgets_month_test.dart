import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/clock_providers.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:test_support/test_support.dart';

ProviderContainer _containerWith(DateTime Function() clock) {
  final container = ProviderContainer(
    overrides: [clockProvider.overrideWithValue(clock)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test(
    'Budgets month choice resets to the current month once its listener closes',
    () async {
      final container = ProviderContainer(
        overrides: [todayProvider.overrideWithValue(DateTime.utc(2026, 11, 2))],
      );
      addTearDown(container.dispose);

      final listener = container.listen(budgetsMonthProvider, (_, _) {});
      container.read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
        2026,
        9,
      );
      expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 9));

      listener.close();
      await container.pump();

      expect(container.read(budgetsMonthChoiceProvider.exists), isFalse);
      expect(container.read(budgetsMonthProvider.exists), isFalse);
      expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 11));
    },
  );

  test('an unset month follows today into a new month', () {
    var now = localDateTime(2026, 10, 3, 12);
    final container = _containerWith(() => now);

    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 10));

    now = localDateTime(2026, 11, 2, 9);
    container.invalidate(todayProvider);

    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 11));
  });

  test('a chosen month stays across a day rollover', () {
    var now = localDateTime(2026, 10, 3, 12);
    final container = _containerWith(() => now)
      ..listen(budgetsMonthProvider, (_, _) {});

    container.read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
      2026,
      9,
    );

    now = localDateTime(2026, 11, 2, 9);
    container.invalidate(todayProvider);

    expect(container.read(todayProvider), DateTime.utc(2026, 11, 2));
    expect(container.read(budgetsMonthProvider), DateTime.utc(2026, 9));
  });
}
