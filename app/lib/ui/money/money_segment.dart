import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:spendwise/ui/common/base/value_selection_notifier.dart';

enum MoneySegment { budgets, accounts, plans }

class MoneySegmentNotifier extends ValueSelectionNotifier<MoneySegment> {
  @override
  MoneySegment initial() => MoneySegment.accounts;
}

final NotifierProvider<MoneySegmentNotifier, MoneySegment>
moneySegmentProvider =
    NotifierProvider.autoDispose<MoneySegmentNotifier, MoneySegment>(
      MoneySegmentNotifier.new,
    );
