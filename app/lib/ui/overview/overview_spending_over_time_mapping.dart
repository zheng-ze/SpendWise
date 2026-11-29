import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';

import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ui/format/date_format.dart';

// MARK: - Constants
const _rangeSeparator = ' - ';

// MARK: - Types
@immutable
class OverviewSpendingOverTime {
  OverviewSpendingOverTime({
    required this.rangeTitle,
    required List<OverviewSpendingMonth> months,
    required this.isEmpty,
  }) : months = List.unmodifiable(months);

  final String rangeTitle;
  final List<OverviewSpendingMonth> months;
  final bool isEmpty;

  @override
  bool operator ==(Object other) {
    return other is OverviewSpendingOverTime &&
        other.rangeTitle == rangeTitle &&
        listEquals(other.months, months) &&
        other.isEmpty == isEmpty;
  }

  @override
  int get hashCode => Object.hash(rangeTitle, Object.hashAll(months), isEmpty);
}

@immutable
class OverviewSpendingMonth {
  const OverviewSpendingMonth({
    required this.label,
    required this.semanticLabel,
    required this.value,
  });

  final String label;
  final String semanticLabel;
  final double value;

  @override
  bool operator ==(Object other) {
    return other is OverviewSpendingMonth &&
        other.label == label &&
        other.semanticLabel == semanticLabel &&
        other.value == value;
  }

  @override
  int get hashCode => Object.hash(label, semanticLabel, value);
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
    value: slot.total.toDouble(),
  );
}
