import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:spendwise/ui/format/chart_value.dart';
import 'package:spendwise/ui/format/date_format.dart';

const _rangeSeparator = ' - ';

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

OverviewSpendingOverTime overviewSpendingOverTime(MonthSpread spread) {
  final slots = spread.slots;
  final first = slots.firstOrNull;
  final last = slots.lastOrNull;
  final rangeTitle = first == null || last == null
      ? ''
      : '${formatMonthLabel(first.month)}$_rangeSeparator'
            '${formatMonthLabel(last.month)}';
  return OverviewSpendingOverTime(
    rangeTitle: rangeTitle,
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
