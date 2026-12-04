import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting.dart';
import 'package:domain/src/accounts/account_type.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/occurrence_id.dart';

typedef ProjectedOccurrence = ({DateTime date, Entry entry});

const Duration _oneDay = Duration(days: 1);

Set<String> spendableAccountIDsIn(LedgerState ledger, Set<String> candidates) {
  final spendable = <String>{};
  for (final candidate in candidates) {
    final id = normalizedID(candidate);
    final account = ledger.moneySources[id]?.asAccount;
    if (account == null) continue;
    if (!account.lifecycle.isActive || account.type == AccountType.card) {
      continue;
    }
    spendable.add(id);
  }
  return spendable;
}

Decimal bookedSpendableBalance(
  LedgerState ledger,
  Set<String> spendable,
  DateTime today,
) {
  // Entries dated after today are scheduled, not booked.
  final cutoff = today.add(_oneDay);
  final booked = [
    for (final entry in ledger.entries.values)
      if (entry.date.isBefore(cutoff)) entry,
  ];
  final sourceIDs = ledger.moneySources.keys.toSet();
  var total = Decimal.zero;
  for (final id in spendable) {
    total += Accounting.balance(of: id, entries: booked, sourceIDs: sourceIDs);
  }
  return total;
}

List<ProjectedOccurrence> projectedOccurrences(
  LedgerState ledger, {
  required DateTime today,
  required DateTime upTo,
}) {
  final floor = today.subtract(_oneDay);
  final projected = <ProjectedOccurrence>[];
  for (final plan in ledger.plans.values) {
    final after = plan.lastResolvedDate.isAfter(floor)
        ? plan.lastResolvedDate
        : floor;
    for (final date in plan.occurrences(after: after, upTo: upTo)) {
      final id = OccurrenceID.make(plan.id, date);
      if (ledger.entries.containsKey(id) ||
          ledger.binnedEntries.containsKey(id)) {
        continue;
      }
      final resolved = ledger.resolvedEntryOrNull(
        plan.template.makeEntry(plan.id, date),
      );
      if (resolved == null) continue;
      projected.add((date: date, entry: resolved));
    }
  }
  return projected;
}

Decimal spendableEffect(Entry entry, Set<String> spendable) {
  final sourceIn = spendable.contains(entry.sourceID);
  if (!entry.isTransfer) return sourceIn ? entry.amount : Decimal.zero;

  final destinationIn = spendable.contains(entry.destinationID);
  final inflow = destinationIn ? entry.amount : Decimal.zero;
  final outflow = sourceIn ? entry.amount : Decimal.zero;
  return inflow - outflow;
}
