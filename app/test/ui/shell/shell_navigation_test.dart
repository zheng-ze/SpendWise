import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/shell/shell_navigation.dart';
import 'package:spendwise/ui/transactions/history_trends_request.dart';

import '../../support/select_destination.dart';

void main() {
  late ProviderContainer container;
  late ShellNavigator navigator;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    container
      ..listen(selectedDestinationProvider, (_, _) {})
      ..listen(moneySegmentProvider, (_, _) {})
      ..listen(moneySegmentResetProvider, (_, _) {})
      ..listen(pendingBudgetSelectionProvider, (_, _) {})
      ..listen(historyTrendsRequestProvider, (_, _) {})
      ..listen(newPlanEntryRequestProvider, (_, _) {});
    navigator = container.read(shellNavigatorProvider);
  });

  test('openHistory selects History without asking for Trends', () {
    navigator.openHistory();

    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.history,
    );
    expect(container.read(historyTrendsRequestProvider), isNull);
  });

  test('openHistoryTrends stores a request and selects History', () {
    navigator.openHistoryTrends();

    expect(container.read(historyTrendsRequestProvider), isNotNull);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.history,
    );
  });

  test('openNewPlanEntry stores a request and leaves the destination', () {
    navigator.openNewPlanEntry();

    expect(container.read(newPlanEntryRequestProvider), isNotNull);
    expect(container.read(historyTrendsRequestProvider), isNull);
    expect(
      container.read(selectedDestinationProvider),
      ShellDestination.overview,
    );
  });

  test('leaving Money resets the segment to Accounts', () {
    selectDestination(container, ShellDestination.money);
    container.read(moneySegmentProvider.notifier).value = MoneySegment.plans;

    selectDestination(container, ShellDestination.history);

    expect(container.read(moneySegmentProvider), MoneySegment.accounts);
  });

  for (final segment in [MoneySegment.budgets, MoneySegment.plans]) {
    test('openMoney selects Money and keeps the ${segment.name} segment', () {
      navigator.openMoney(segment);

      expect(
        container.read(selectedDestinationProvider),
        ShellDestination.money,
      );
      expect(container.read(moneySegmentProvider), segment);
    });
  }

  test('openMoney replaces the segment already shown', () {
    navigator
      ..openMoney(MoneySegment.plans)
      ..openMoney(MoneySegment.budgets);

    expect(container.read(moneySegmentProvider), MoneySegment.budgets);
  });

  test('openBudget leaves the budget pending and shows Budgets in Money', () {
    navigator.openBudget('b1');

    expect(container.read(pendingBudgetSelectionProvider), 'b1');
    expect(container.read(moneySegmentProvider), MoneySegment.budgets);
    expect(container.read(selectedDestinationProvider), ShellDestination.money);
  });
}
