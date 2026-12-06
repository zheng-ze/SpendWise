import 'package:domain/domain.dart';
import 'package:flutter/foundation.dart';
import 'package:spendwise/ledger/analysis/entry_record.dart';
import 'package:spendwise/ledger/analysis/scope.dart';

// MARK: - Constants

const int _biggestEntryCount = 3;

// MARK: - Result

@immutable
class BiggestEntry {
  const BiggestEntry({required this.record, required this.amount});

  final EntryRecord record;

  final Decimal amount;

  @override
  bool operator ==(Object other) {
    return other is BiggestEntry &&
        other.record == record &&
        other.amount == amount;
  }

  @override
  int get hashCode => Object.hash(record, amount);
}

// MARK: - Query

List<BiggestEntry> biggestEntries({
  required LedgerState ledger,
  required DateRange window,
}) {
  final effectiveWindow = normalizedWindow(window);
  final sourceIDs = ledger.moneySources.keys.toSet();
  final candidates = <_Candidate>[];
  for (final entry in ledger.entries.values) {
    if (!effectiveWindow.contains(entry.date)) continue;
    final amount = _expenseAmount(entry, sourceIDs, ledger);
    if (amount <= Decimal.zero) continue;
    candidates.add(_Candidate(entry, amount));
  }
  candidates.sort(_largestFirst);
  return List.unmodifiable([
    for (final candidate in candidates.take(_biggestEntryCount))
      BiggestEntry(
        record: entryRecord(ledger, candidate.entry),
        amount: candidate.amount,
      ),
  ]);
}

// MARK: - Helpers

class _Candidate {
  const _Candidate(this.entry, this.amount);

  final Entry entry;

  final Decimal amount;
}

Decimal _expenseAmount(Entry entry, Set<String> sourceIDs, LedgerState ledger) {
  var total = Decimal.zero;
  for (final item in Accounting.classify(entry, sourceIDs, ledger)) {
    if (item.kind == CategoryKind.expense) total += item.amount;
  }
  return total;
}

int _largestFirst(_Candidate a, _Candidate b) {
  final byAmount = b.amount.compareTo(a.amount);
  if (byAmount != 0) return byAmount;
  final byDate = b.entry.date.compareTo(a.entry.date);
  if (byDate != 0) return byDate;
  return b.entry.id.compareTo(a.entry.id);
}
