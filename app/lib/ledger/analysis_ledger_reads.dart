import 'package:domain/domain.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/insights/completeness.dart';
import 'package:spendwise/ledger/analysis_queries_base.dart';

// MARK: - Register

mixin AnalysisLedgerReads on AnalysisQueriesBase {
  // MARK: - Search

  // MARK: - Calendar

  // MARK: - Statements

  AnalysisQueryResult<DateTime?> readFirstRecordMonth() {
    const identity = 'first-record-month';
    return readLedgerOnly<DateTime?>(
      identity,
      '$identity|${ledger.revision}',
      () => firstRecordMonth(ledger.state),
    );
  }

  // MARK: - Completeness

  AnalysisQueryResult<PeriodCompletenessResult> readMonthCompleteness({
    required DateTime month,
  }) {
    final window = monthWindow(month);
    final identity = 'month-completeness|${window.start.toIso8601String()}';
    return readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => completeness(window),
    );
  }

  AnalysisQueryResult<PeriodCompletenessResult> readWeekCompleteness({
    required DateTime containingDay,
  }) {
    final window = weekWindow(containingDay);
    final identity = 'week-completeness|${window.start.toIso8601String()}';
    return readLedgerOnly<PeriodCompletenessResult>(
      identity,
      '$identity|${today.toIso8601String()}|${ledger.revision}',
      () => completeness(window),
    );
  }
}
