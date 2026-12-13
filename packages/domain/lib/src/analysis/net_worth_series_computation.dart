import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting.dart';
import 'package:domain/src/analysis/first_record_month.dart';
import 'package:domain/src/analysis/net_worth_series.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/time/calendar_day.dart';
import 'package:domain/src/time/calendar_month.dart';

const int _seriesMonths = 12;

NetWorthSeries netWorthSeries({
  required LedgerState ledger,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final current = startOfMonthUtc(day);
  final first = firstRecordMonth(ledger);
  if (first == null) {
    return NetWorthSeries(points: const []);
  }

  final earliest = DateTime.utc(
    current.year,
    current.month - _seriesMonths + 1,
  );
  final start = first.isAfter(earliest) ? first : earliest;
  final tomorrow = day.add(const Duration(days: 1));
  final points = <NetWorthPoint>[];
  for (
    var month = start;
    !month.isAfter(current);
    month = DateTime.utc(month.year, month.month + 1)
  ) {
    final cutoff = month == current ? tomorrow : monthWindow(month).end;
    points.add(
      NetWorthPoint(month: month, value: _valueBefore(ledger, cutoff)),
    );
  }
  final lastValue = points.lastOrNull?.value;
  return NetWorthSeries(
    points: points,
    excludesDatedAhead:
        lastValue != null && _valueBefore(ledger, null) != lastValue,
  );
}

Decimal _valueBefore(LedgerState ledger, DateTime? cutoff) {
  final worth = Accounting.netWorth(ledger, before: cutoff);
  return worth.asset - worth.liability;
}
