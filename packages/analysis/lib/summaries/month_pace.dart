import 'package:analysis/budgets/budget_spend.dart';
import 'package:analysis/insights/usual_baseline.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

class DaySpend extends Equatable {
  const DaySpend({required this.day, required this.cumulative});

  final DateTime day;

  final Decimal cumulative;

  @override
  List<Object?> get props => [day, cumulative];
}

class UsualPace extends Equatable {
  const UsualPace({
    required this.usualMonth,
    required this.usualByToday,
    required this.gap,
  });

  final Decimal usualMonth;

  final Decimal usualByToday;

  final Decimal gap;

  Decimal get usualByMonthEnd => usualMonth;

  @override
  List<Object?> get props => [usualMonth, usualByToday, gap];
}

class MonthPace extends Equatable {
  const MonthPace({
    required this.month,
    required this.today,
    required this.daysInMonth,
    required this.daysAfterToday,
    required this.cumulativeSpend,
    required this.spentSoFar,
    required this.completeMonthCount,
    required this.usual,
  });

  final DateTime month;

  final DateTime today;

  final int daysInMonth;

  final int daysAfterToday;

  final List<DaySpend> cumulativeSpend;

  final Decimal spentSoFar;

  final int completeMonthCount;

  final UsualPace? usual;

  @override
  List<Object?> get props => [
    month,
    today,
    daysInMonth,
    daysAfterToday,
    cumulativeSpend,
    spentSoFar,
    completeMonthCount,
    usual,
  ];
}

MonthPace monthPace({
  required Iterable<AnalysisItem> items,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final day = startOfDayUtc(today);
  final month = monthWindow(day).start;
  final monthDays = daysInMonth(month);
  final baselineMonths = usualBaselineMonths(
    firstRecordMonth: firstRecordMonth,
    today: day,
  );
  final elapsedWindow = DateRange(month, addDays(day, 1));
  final elapsedItems = items
      .where((i) => elapsedWindow.contains(i.date))
      .toList();
  final spentSoFar = monthExpenseSpend(YearMonth.fromUtc(month), elapsedItems);
  final baselineTotal = _baselineTotal(baselineMonths, items);
  final usual = _usualPace(
    baselineTotal: baselineTotal,
    monthCount: baselineMonths.length,
    daysInMonth: monthDays,
    dayOfMonth: day.day,
    spentSoFar: spentSoFar,
  );

  return MonthPace(
    month: month,
    today: day,
    daysInMonth: monthDays,
    daysAfterToday: monthDays - day.day,
    cumulativeSpend: _cumulativeSpend(month, day.day, elapsedItems),
    spentSoFar: spentSoFar,
    completeMonthCount: baselineMonths.length,
    usual: usual,
  );
}

Decimal _baselineTotal(List<DateTime> months, Iterable<AnalysisItem> items) {
  final first = months.firstOrNull;
  final last = months.lastOrNull;
  if (first == null || last == null) return Decimal.zero;
  final span = DateRange(first, monthWindow(last).end);
  final inSpan = items.where((i) => span.contains(i.date)).toList();
  return months.fold(
    Decimal.zero,
    (sum, m) => sum + monthExpenseSpend(YearMonth.fromUtc(m), inSpan),
  );
}

UsualPace? _usualPace({
  required Decimal baselineTotal,
  required int monthCount,
  required int daysInMonth,
  required int dayOfMonth,
  required Decimal spentSoFar,
}) {
  if (monthCount < usualMinimumCompleteMonths) return null;
  final usualMonth = roundedCents(baselineTotal, monthCount);
  final usualByToday = roundedCents(
    baselineTotal * Decimal.fromInt(dayOfMonth),
    monthCount * daysInMonth,
  );
  return UsualPace(
    usualMonth: usualMonth,
    usualByToday: usualByToday,
    gap: spentSoFar - usualByToday,
  );
}

List<DaySpend> _cumulativeSpend(
  DateTime month,
  int elapsedDays,
  List<AnalysisItem> elapsedItems,
) {
  final daily = List.filled(elapsedDays, Decimal.zero);
  for (final item in elapsedItems) {
    if (item.kind != CategoryKind.expense) continue;
    daily[item.date.day - 1] += item.amount;
  }
  var running = Decimal.zero;
  final series = <DaySpend>[];
  for (var i = 0; i < elapsedDays; i++) {
    running += daily[i];
    series.add(
      DaySpend(
        day: DateTime.utc(month.year, month.month, i + 1),
        cumulative: running,
      ),
    );
  }
  return List.unmodifiable(series);
}
