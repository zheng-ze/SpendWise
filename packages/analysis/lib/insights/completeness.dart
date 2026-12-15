import 'package:analysis/read_models/first_record_month.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

enum PeriodCompleteness { preRecord, complete, incomplete }

class PeriodCompletenessResult extends Equatable {
  const PeriodCompletenessResult({
    required this.window,
    required this.firstRecordMonth,
    required this.today,
    required this.state,
  });

  final DateRange window;

  final DateTime? firstRecordMonth;

  final DateTime today;

  final PeriodCompleteness state;

  @override
  List<Object?> get props => [window, firstRecordMonth, today, state];
}

// MARK: - Classification

PeriodCompleteness classifyPeriod({
  required DateRange window,
  required DateTime? firstRecordMonth,
  required DateTime today,
}) {
  final start = startOfDayUtc(window.start);
  final end = startOfDayUtc(window.end);
  final day = startOfDayUtc(today);
  if (firstRecordMonth == null || start.isBefore(firstRecordMonth)) {
    return PeriodCompleteness.preRecord;
  }
  if (!end.isAfter(day)) return PeriodCompleteness.complete;
  return PeriodCompleteness.incomplete;
}

// MARK: - Windows

DateRange weekWindow(DateTime containingDay) {
  final day = startOfDayUtc(containingDay);
  final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
  return DateRange(monday, monday.add(const Duration(days: 7)));
}

// MARK: - Evaluation

PeriodCompletenessResult periodCompleteness({
  required LedgerView ledger,
  required DateRange window,
  required DateTime today,
}) {
  final first = firstRecordMonth(ledger);
  return PeriodCompletenessResult(
    window: window,
    firstRecordMonth: first,
    today: today,
    state: classifyPeriod(
      window: window,
      firstRecordMonth: first,
      today: today,
    ),
  );
}
