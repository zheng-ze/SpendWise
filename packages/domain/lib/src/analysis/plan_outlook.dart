import 'package:decimal/decimal.dart';
import 'package:domain/src/accounting.dart';
import 'package:domain/src/accounts/account_type.dart';
import 'package:domain/src/entries/entry.dart';
import 'package:domain/src/ids.dart';
import 'package:domain/src/ledger_state/ledger_state.dart';
import 'package:domain/src/plans/occurrence_id.dart';
import 'package:domain/src/plans/recurring_plan.dart';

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
      if (_isMinted(ledger, plan, date)) continue;
      final resolved = _resolvedOn(ledger, plan, date);
      if (resolved == null) continue;
      projected.add(resolved);
    }
  }
  return projected;
}

List<ProjectedOccurrence> nextProjectedOccurrences(
  LedgerState ledger,
  RecurringPlan plan, {
  required DateTime today,
  required int count,
}) {
  final dayAfterResolved = plan.lastResolvedDate.add(_oneDay);
  var from = dayAfterResolved.isAfter(today) ? dayAfterResolved : today;
  final found = <ProjectedOccurrence>[];
  while (found.length < count) {
    final date = plan.nextOccurrence(onOrAfter: from);
    if (date == null) break;
    from = date.add(_oneDay);
    if (_isMinted(ledger, plan, date)) continue;
    final resolved = _resolvedOn(ledger, plan, date);
    // Validity does not depend on the date, so a rejected candidate means no later one passes.
    if (resolved == null) break;
    found.add(resolved);
  }
  return found;
}

bool _isMinted(LedgerState ledger, RecurringPlan plan, DateTime date) {
  final id = OccurrenceID.make(plan.id, date);
  return ledger.entries.containsKey(id) || ledger.binnedEntries.containsKey(id);
}

ProjectedOccurrence? _resolvedOn(
  LedgerState ledger,
  RecurringPlan plan,
  DateTime date,
) {
  final resolved = ledger.resolvedEntryOrNull(
    plan.template.makeEntry(plan.id, date),
  );
  if (resolved == null) return null;
  return (date: date, entry: resolved);
}

Decimal spendableEffect(Entry entry, Set<String> spendable) {
  final sourceIn = spendable.contains(entry.sourceID);
  if (!entry.isTransfer) return sourceIn ? entry.amount : Decimal.zero;

  final destinationIn = spendable.contains(entry.destinationID);
  final inflow = destinationIn ? entry.amount : Decimal.zero;
  final outflow = sourceIn ? entry.amount : Decimal.zero;
  return inflow - outflow;
}

Decimal plannedOutflow(
  Entry entry,
  Set<String> spendable,
  Set<String> cardIDs,
) {
  if (!entry.isTransfer) return _expenseOutflow(entry, spendable, cardIDs);
  if (_linksSpendableAndCard(entry, spendable, cardIDs)) return Decimal.zero;

  final effect = spendableEffect(entry, spendable);
  return effect < Decimal.zero ? -effect : Decimal.zero;
}

Decimal _expenseOutflow(
  Entry entry,
  Set<String> spendable,
  Set<String> cardIDs,
) {
  final covered =
      spendable.contains(entry.sourceID) || cardIDs.contains(entry.sourceID);
  if (!covered || entry.amount >= Decimal.zero) return Decimal.zero;
  return -entry.amount;
}

bool _linksSpendableAndCard(
  Entry entry,
  Set<String> spendable,
  Set<String> cardIDs,
) {
  final sourceID = entry.sourceID;
  final destinationID = entry.destinationID;
  final toCard =
      spendable.contains(sourceID) && cardIDs.contains(destinationID);
  final fromCard =
      cardIDs.contains(sourceID) && spendable.contains(destinationID);
  return toCard || fromCard;
}
