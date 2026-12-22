import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/value_selection_notifier.dart';
import 'package:spendwise/ui/shell/shell_providers.dart';

enum MoneySegment { budgets, accounts, plans }

class MoneySegmentNotifier extends ValueSelectionNotifier<MoneySegment> {
  @override
  MoneySegment initial() => MoneySegment.accounts;

  @override
  MoneySegment build() {
    ref.listen(selectedDestinationProvider, (_, next) {
      if (next != ShellDestination.money) state = MoneySegment.accounts;
    });
    return super.build();
  }

  void openAt(MoneySegment segment) {
    state = segment;
    ref.read(selectedDestinationProvider.notifier).value =
        ShellDestination.money;
  }
}

final NotifierProvider<MoneySegmentNotifier, MoneySegment>
moneySegmentProvider =
    NotifierProvider.autoDispose<MoneySegmentNotifier, MoneySegment>(
      MoneySegmentNotifier.new,
    );
