import 'package:analysis/analysis_failure.dart';
import 'package:analysis/entry_record.dart';
import 'package:analysis/scope.dart';
import 'package:domain/domain.dart';

const int defaultRecentLimit = 4;

List<EntryRecord> recentEntries({
  required LedgerView ledger,
  required DateTime today,
  int limit = defaultRecentLimit,
  Set<String>? sourceIDs,
}) {
  if (limit < 0) {
    throw InvalidAnalysisInput(limit, 'limit', 'Limit is negative.');
  }
  if (limit == 0) return const [];
  final horizon = addDays(startOfDayUtc(today), 1);
  final scope = normalizedScope(sourceIDs);
  final candidates =
      [
        for (final entry in ledger.entries.values)
          if (entry.lifecycle.isActive &&
              inScope(entry, scope) &&
              entry.date.isBefore(horizon))
            entry,
      ]..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        return b.id.compareTo(a.id);
      });
  return List.unmodifiable([
    for (final entry in candidates.take(limit)) entryRecord(ledger, entry),
  ]);
}
