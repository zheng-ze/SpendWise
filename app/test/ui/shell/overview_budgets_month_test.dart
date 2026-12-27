import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/budgets/budget_list/budgets_month.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';

import '../overview/overview_fixture.dart';

void main() {
  test(
    'the budget watch reads today month even when the Budgets month is changed',
    () async {
      final ledger = Ledger(state: seedWithBudgets(seedLimits));
      final container = overviewContainer(ledger)
        ..listen(overviewViewModelProvider, (_, _) {})
        ..listen(budgetsMonthChoiceProvider, (_, _) {})
        ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(
          2026,
          3,
        );
      await settleAnalysis(container, ledger);

      final watch = OverviewSnapshot(container).budgetWatch.valueOrNull!.cards;

      expect(watch.first.amounts, r'S$83.90 of S$350.00');
    },
  );

  test('top categories read the month of today even when the Budgets month changes', () async {
    final ledger = Ledger(state: defaultState());
    final container = overviewContainer(ledger)
      ..listen(overviewViewModelProvider, (_, _) {})
      ..listen(budgetsMonthChoiceProvider, (_, _) {})
      ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(2026, 3);
    await settleAnalysis(container, ledger);

    final top = OverviewSnapshot(container).topCategories.valueOrNull!;

    expect(top.caption, 'October so far');
    expect(top.rows, isNotEmpty);
  });

  test('spending over time reads the month of today even when the Budgets month changes', () async {
    final ledger = Ledger(state: defaultState());
    final container = overviewContainer(ledger)
      ..listen(overviewViewModelProvider, (_, _) {})
      ..listen(budgetsMonthChoiceProvider, (_, _) {})
      ..read(budgetsMonthChoiceProvider.notifier).value = DateTime.utc(2026, 3);
    await settleAnalysis(container, ledger);

    final spending = OverviewSnapshot(container).spendingOverTime.valueOrNull!;

    expect(spending.rangeTitle, 'Nov 2025 - Oct 2026');
  });
}
