import 'package:analysis/read_models/subscriptions.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_constants.dart';
import 'package:spendwise/ui/overview/overview_row_types.dart';
import 'package:spendwise/ui/plans/plan_list/plan_list_view_model.dart';
import 'package:spendwise/ui/plans/plan_projection.dart';

sealed class OverviewSubscriptions {
  const OverviewSubscriptions();
}

class OverviewSubscriptionsEmpty extends OverviewSubscriptions with Equatable {
  const OverviewSubscriptionsEmpty();

  @override
  List<Object?> get props => [];
}

@immutable
class OverviewSubscriptionsAvailable extends OverviewSubscriptions
    with Equatable {
  OverviewSubscriptionsAvailable({
    required this.monthlyTotal,
    required this.planCountLabel,
    required List<OverviewUpcomingRow> rows,
  }) : rows = List.unmodifiable(rows);

  final String monthlyTotal;
  final String planCountLabel;
  final List<OverviewUpcomingRow> rows;

  @override
  List<Object?> get props => [monthlyTotal, planCountLabel, rows];
}

// MARK: - Mapping
OverviewSubscriptions overviewSubscriptions(
  Subscriptions subscriptions,
  LedgerView ledger,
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
  LedgerView ledger,
) {
  final frequency = addFrequencyLabels[plan.frequency];
  final account = planAccountName(ledger, plan.template.sourceID);
  return OverviewUpcomingRow(
    day: '${charge.date.day}',
    month: formatMonthShort(charge.date),
    title: charge.name,
    caption: '$frequency$overviewCaptionSeparator$account',
    amount: -charge.amount,
    amountKind: AmountKind.expense,
  );
}
