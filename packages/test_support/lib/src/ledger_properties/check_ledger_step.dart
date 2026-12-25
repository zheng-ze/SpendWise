import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/src/ledger_properties/apply_ledger_op.dart';
import 'package:test_support/src/ledger_properties/ledger_op.dart';

enum LedgerOutcome { changed, noChange, rejected }

typedef ReplayedChanges = List<LedgerChange> Function(List<LedgerChange>);

List<Object> ledgerRows(LedgerView ledger, {Object? plans}) => [
  Map.of(ledger.moneySources),
  Map.of(ledger.entries),
  Map.of(ledger.binnedEntries),
  Map.of(ledger.categories),
  plans ?? Map.of(ledger.plans),
  Map.of(ledger.budgets),
];

LedgerOutcome checkLedgerStep(
  LedgerState ledger,
  LedgerOp op, {
  ReplayedChanges? replayed,
}) {
  final before = ledger.snapshot();
  final rowsBefore = ledgerRows(before);
  List<LedgerChange> changes;
  try {
    changes = applyLedgerOp(ledger, op);
  } on LedgerError {
    expect(ledgerRows(ledger), rowsBefore, reason: 'rejected $op');
    return LedgerOutcome.rejected;
  } on AbortedTransaction {
    expect(ledgerRows(ledger), rowsBefore, reason: 'aborted $op');
    return LedgerOutcome.rejected;
  }

  expect(ledgerRows(before), rowsBefore, reason: 'snapshot changed by $op');
  final copy = before.snapshot()..apply(replayed?.call(changes) ?? changes);
  expect(ledgerRows(copy), ledgerRows(ledger), reason: 'replay of $op');
  final held = _heldTotal(ledger);
  _expectBalancesMatchEntries(ledger, held, op);
  if (changes.every((change) => _onlyMovesMoney(change, before))) {
    expect(held, _heldTotal(before), reason: 'transfer $op');
  }
  return changes.isEmpty ? LedgerOutcome.noChange : LedgerOutcome.changed;
}

bool _onlyMovesMoney(LedgerChange change, LedgerView before) {
  if (change is! UpsertEntry) return false;

  final entry = change.entry;
  final previous = before.entries[entry.id];
  return entry.isTransfer &&
      entry.lifecycle.isActive &&
      entry.systemKind == null &&
      (previous == null || previous.isTransfer);
}

Decimal _heldTotal(LedgerView ledger) {
  final sourceIDs = ledger.moneySources.keys.toSet();
  final entries = ledger.entries.values.toList();
  return sourceIDs.fold(
    Decimal.zero,
    (sum, id) =>
        sum +
        Accounting.balance(of: id, entries: entries, sourceIDs: sourceIDs),
  );
}

void _expectBalancesMatchEntries(LedgerView ledger, Decimal held, LedgerOp op) {
  final external = ledger.entries.values
      .where((entry) => !entry.isTransfer)
      .fold(Decimal.zero, (sum, entry) => sum + entry.amount);
  expect(held, external, reason: 'balances after $op');
}
