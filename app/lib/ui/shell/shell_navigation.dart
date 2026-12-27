import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/ui/budgets/budget_list/budget_selection.dart';
import 'package:spendwise/ui/common/base/one_shot_request.dart';
import 'package:spendwise/ui/money/money_segment.dart';
import 'package:spendwise/ui/shell/selected_destination.dart';
import 'package:spendwise/ui/transactions/history_trends_request.dart';

final NotifierProvider<OneShotRequestNotifier, OneShotRequest?>
newPlanEntryRequestProvider =
    NotifierProvider.autoDispose<OneShotRequestNotifier, OneShotRequest?>(
      OneShotRequestNotifier.new,
    );

final Provider<void> shellNavigationLifetimeProvider =
    Provider.autoDispose<void>((ref) {
      ref
        ..listen(historyTrendsRequestProvider, (_, _) {})
        ..listen(moneySegmentProvider, (_, _) {})
        ..listen(pendingBudgetSelectionProvider, (_, _) {})
        ..listen(selectedDestinationProvider, (_, next) {
          if (next == ShellDestination.money) return;
          ref.read(moneySegmentProvider.notifier).value = MoneySegment.accounts;
        });
    });

final Provider<ShellNavigator> shellNavigatorProvider =
    Provider.autoDispose<ShellNavigator>(ShellNavigator.new);

class ShellNavigator {
  const new(this._ref);

  final Ref _ref;

  void openHistory() => _destination.value = ShellDestination.history;

  void openHistoryTrends() {
    _ref.read(historyTrendsRequestProvider.notifier).request();
    _destination.value = ShellDestination.history;
  }

  void openMoney(MoneySegment segment) {
    _ref.read(moneySegmentProvider.notifier).value = segment;
    _destination.value = ShellDestination.money;
  }

  void openBudget(String budgetID) {
    _ref.read(pendingBudgetSelectionProvider.notifier).value = budgetID;
    openMoney(MoneySegment.budgets);
  }

  void openNewPlanEntry() =>
      _ref.read(newPlanEntryRequestProvider.notifier).request();

  SelectedDestinationNotifier get _destination =>
      _ref.read(selectedDestinationProvider.notifier);
}
