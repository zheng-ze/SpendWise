import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart' show immutable;

import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_view_model.dart';
import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';
import 'package:spendwise/ui/plans/plan_projection.dart';

// MARK: - Constants
const _captionSeparator = ' / ';

// MARK: - Types
sealed class OverviewSubscriptions {
  const OverviewSubscriptions();
}

@immutable
class OverviewSubscriptionsEmpty extends OverviewSubscriptions {
  const OverviewSubscriptionsEmpty();

  @override
  bool operator ==(Object other) => other is OverviewSubscriptionsEmpty;

  @override
  int get hashCode => (OverviewSubscriptionsEmpty).hashCode;
}

@immutable
class OverviewSubscriptionsAvailable extends OverviewSubscriptions {
  OverviewSubscriptionsAvailable({
    required this.monthlyTotal,
    required this.planCountLabel,
    required List<OverviewUpcomingRow> rows,
  }) : rows = List.unmodifiable(rows);

  final String monthlyTotal;
  final String planCountLabel;
  final List<OverviewUpcomingRow> rows;
}

// MARK: - Mapping
OverviewSubscriptions overviewSubscriptions(
  Subscriptions subscriptions,
  LedgerState ledger,
) {
  if (subscriptions.planCount == 0) return const OverviewSubscriptionsEmpty();
  final rows = <OverviewUpcomingRow>[];
  for (final charge in subscriptions.nextCharges) {
    final plan = ledger.plans[charge.planID];
    if (plan == null) continue;
    rows.add(_chargeRow(charge, plan, ledger));
  }
  return OverviewSubscriptionsAvailable(
    monthlyTotal: formatMoney(subscriptions.monthlyTotal),
    planCountLabel: planCountLabel(subscriptions.planCount),
    rows: rows,
  );
}

// MARK: - Helpers
OverviewUpcomingRow _chargeRow(
  UpcomingCharge charge,
  RecurringPlan plan,
  LedgerState ledger,
) {
  final frequency = addFrequencyLabels[plan.frequency];
  final account = planAccountName(ledger, plan.template.sourceID);
  return OverviewUpcomingRow(
    day: '${charge.date.day}',
    month: formatMonthShort(charge.date),
    title: charge.name,
    caption: '$frequency$_captionSeparator$account',
    amount: -charge.amount,
    amountKind: AmountKind.expense,
  );
}
