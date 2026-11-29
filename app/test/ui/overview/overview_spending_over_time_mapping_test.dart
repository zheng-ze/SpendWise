import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/summaries/month_spread.dart';
import 'package:spendwise/ui/overview/overview_spending_over_time_mapping.dart';

const _monthCount = 12;
const _lastSlotIndex = _monthCount - 1;
const _initials = ['N', 'D', 'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O'];

MonthSpread _spread(DateTime endMonth, {Map<int, String> totals = const {}}) {
  final slots = [
    for (var index = 0; index < _monthCount; index++)
      _slot(
        DateTime.utc(endMonth.year, endMonth.month - (_lastSlotIndex - index)),
        totals[index],
      ),
  ];
  return MonthSpread(
    endMonth: endMonth,
    kind: CategoryKind.expense,
    currentMonth: endMonth,
    earliestSpreadEndMonth: endMonth,
    slots: slots,
  );
}

MonthSlot _slot(DateTime month, String? total) {
  return MonthSlot(
    month: month,
    window: monthWindow(month),
    total: total == null ? Decimal.zero : Decimal.parse(total),
    itemCount: total == null ? 0 : 1,
  );
}

void main() {
  test('titles the range and labels the twelve months in order', () {
    final result = overviewSpendingOverTime(_spread(DateTime.utc(2026, 10)));

    expect(result.rangeTitle, 'Nov 2025 - Oct 2026');
    final labels = result.months.map((month) => month.label).toList();
    expect(labels, _initials);
    expect(result.months.first.semanticLabel, 'November 2025');
    expect(result.months.last.semanticLabel, 'October 2026');
  });

  test('titles a range that crosses the year end', () {
    final result = overviewSpendingOverTime(_spread(DateTime.utc(2027, 1)));

    expect(result.rangeTitle, 'Feb 2026 - Jan 2027');
  });

  test('keeps slot order and the total as a double', () {
    final totals = {0: '10.50', 5: '200', _lastSlotIndex: '3.25'};
    final result = overviewSpendingOverTime(
      _spread(DateTime.utc(2026, 10), totals: totals),
    );

    final values = result.months.map((month) => month.value).toList();
    expect(values, [10.5, 0, 0, 0, 0, 200, 0, 0, 0, 0, 0, 3.25]);
  });

  test('an all-zero spread is empty but keeps its title and months', () {
    final result = overviewSpendingOverTime(_spread(DateTime.utc(2026, 10)));

    expect(result.isEmpty, isTrue);
    expect(result.rangeTitle, 'Nov 2025 - Oct 2026');
    expect(result.months, hasLength(_monthCount));
  });

  test('a nonzero first slot makes the spread nonempty', () {
    final result = overviewSpendingOverTime(
      _spread(DateTime.utc(2026, 10), totals: {0: '1'}),
    );

    expect(result.isEmpty, isFalse);
  });

  test('a nonzero last slot makes the spread nonempty', () {
    final result = overviewSpendingOverTime(
      _spread(DateTime.utc(2026, 10), totals: {_lastSlotIndex: '1'}),
    );

    expect(result.isEmpty, isFalse);
  });
}
