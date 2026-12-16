import 'package:domain/domain.dart';

import 'package:spendwise/ui/format/money_format.dart';

// MARK: - Constants
const _unknownAccountLabel = 'Unknown';

// MARK: - Projection
DateTime? lastAddedDate(RecurringPlan plan) {
  return plan
      .occurrences(
        after: subtractDays(plan.anchor, 1),
        upTo: plan.lastResolvedDate,
      )
      .lastOrNull;
}

AmountKind planAmountKind(EntryTemplate template) {
  if (template.destinationID != null) return AmountKind.transfer;
  return template.amount < Decimal.zero
      ? AmountKind.expense
      : AmountKind.income;
}

String planAccountName(LedgerView state, String id) =>
    state.sourceName(id) ?? _unknownAccountLabel;
