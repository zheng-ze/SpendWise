import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';

// MARK: - Constants
const _rangeSeparator = ' - ';

// MARK: - Types
class OverviewSpendingOverTime extends Equatable {
  OverviewSpendingOverTime({
    required this.rangeTitle,
    required List<OverviewSpendingMonth> months,
    required this.isEmpty,
  }) : months = List.unmodifiable(months);

  final String rangeTitle;
  final List<OverviewSpendingMonth> months;
  final bool isEmpty;

  @override
  List<Object?> get props => [rangeTitle, months, isEmpty];
}

class OverviewSpendingMonth extends Equatable {
  const OverviewSpendingMonth({
    required this.label,
    required this.semanticLabel,
    required this.value,
  });

  final String label;
  final String semanticLabel;
  final double value;

  @override
  List<Object?> get props => [label, semanticLabel, value];
}

// MARK: - Spending over time
OverviewSpendingOverTime overviewSpendingOverTime(MonthSpread spread) {
  final slots = spread.slots;
  final first = formatMonthLabel(slots.first.month);
  final last = formatMonthLabel(slots.last.month);
  return OverviewSpendingOverTime(
    rangeTitle: '$first$_rangeSeparator$last',
    months: [for (final slot in slots) _spendingMonth(slot)],
    isEmpty: slots.every((slot) => slot.total == Decimal.zero),
  );
}

OverviewSpendingMonth _spendingMonth(MonthSlot slot) {
  return OverviewSpendingMonth(
    label: formatMonthInitial(slot.month),
    semanticLabel: formatMonthNameYear(slot.month),
    value: chartValue(slot.total),
  );
}
