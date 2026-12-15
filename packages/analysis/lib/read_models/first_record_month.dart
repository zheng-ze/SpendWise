import 'package:domain/domain.dart';

DateTime? firstRecordMonth(LedgerView ledger) {
  DateTime? earliest;
  for (final entry in ledger.entries.values) {
    if (earliest == null || entry.date.isBefore(earliest)) {
      earliest = entry.date;
    }
  }
  if (earliest == null) return null;
  return startOfMonthUtc(earliest);
}
