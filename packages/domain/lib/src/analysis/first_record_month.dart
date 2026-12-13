import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/time/calendar_month.dart';

DateTime? firstRecordMonth(LedgerState ledger) {
  DateTime? earliest;
  for (final entry in ledger.entries.values) {
    if (earliest == null || entry.date.isBefore(earliest)) {
      earliest = entry.date;
    }
  }
  if (earliest == null) return null;
  return startOfMonthUtc(earliest);
}
