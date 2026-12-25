import 'package:domain/domain.dart';
import 'package:test_support/src/ledger_properties/ledger_op.dart';
import 'package:test_support/src/ledger_properties/ledger_picks.dart';
import 'package:test_support/src/ledger_properties/ledger_rows.dart';

List<LedgerChange> applyLedgerOp(LedgerState ledger, LedgerOp op) {
  final picks = LedgerPicks(op.picks);
  String account() => picks.existingId(ledger.accountIds);
  String pocket() => picks.existingId(ledger.pocketIds);
  String category() => picks.existingId(ledger.categories.keys);
  String live() => picks.existingId(ledger.entries.keys);
  String binned() => picks.existingId(ledger.binnedEntries.keys);
  String plan() => picks.existingId(ledger.plans.keys);
  String budget() => picks.existingId(ledger.budgets.keys);
  return switch (op.kind) {
    LedgerOpKind.addAccount => ledger.addAccount(
      pickedAccount(picks, picks.poolId(accountIdBase)),
    ),
    LedgerOpKind.updateAccount => ledger.updateAccount(
      pickedAccount(picks, account()),
    ),
    LedgerOpKind.deleteAccount => ledger.deleteAccount(account()),
    LedgerOpKind.restoreAccount => ledger.restoreAccount(account()),
    LedgerOpKind.purgeAccount => ledger.purgeAccount(account()),
    LedgerOpKind.addPocket => ledger.addPocket(
      pickedPocket(picks, picks.poolId(pocketIdBase)),
      account(),
    ),
    LedgerOpKind.updatePocket => ledger.updatePocket(
      pickedPocket(picks, pocket()),
    ),
    LedgerOpKind.deletePocket => ledger.deletePocket(pocket()),
    LedgerOpKind.restorePocket => ledger.restorePocket(pocket()),
    LedgerOpKind.purgePocket => ledger.purgePocket(pocket()),
    LedgerOpKind.addCategory => ledger.addCategory(
      pickedCategory(picks, picks.poolId(categoryIdBase), ledger),
    ),
    LedgerOpKind.updateCategory => ledger.updateCategory(
      pickedCategory(picks, category(), ledger),
    ),
    LedgerOpKind.deleteCategory => ledger.deleteCategory(category()),
    LedgerOpKind.restoreCategory => ledger.restoreCategory(category()),
    LedgerOpKind.purgeCategory => ledger.purgeCategory(category()),
    LedgerOpKind.addEntry => ledger.addEntry(
      pickedEntry(picks, picks.poolId(entryIdBase), ledger),
    ),
    LedgerOpKind.updateEntry => _updateEntry(ledger, picks),
    LedgerOpKind.setOpeningBalance => ledger.setOpeningBalance(
      picks.amount(),
      picks.existingId(ledger.moneySources.keys),
      date: picks.date(),
    ),
    LedgerOpKind.deleteEntry => ledger.deleteEntry(
      picks.chance(50) ? live() : binned(),
    ),
    LedgerOpKind.archiveEntry => ledger.archiveEntry(live()),
    LedgerOpKind.restoreEntry => ledger.restoreEntry(binned()),
    LedgerOpKind.purgeEntry => ledger.purgeEntry(binned()),
    LedgerOpKind.addPlan => ledger.addPlan(
      pickedPlan(picks, picks.poolId(planIdBase), ledger),
    ),
    LedgerOpKind.updatePlan => ledger.updatePlan(
      pickedPlan(picks, plan(), ledger),
    ),
    LedgerOpKind.deletePlan => ledger.deletePlan(plan()),
    LedgerOpKind.resolvePlans => ledger.resolvePlans(picks.date()).changes,
    LedgerOpKind.addBudget => ledger.addBudget(
      picks.optionalId(ledger.categories.keys),
      picks.amount().abs(),
    ),
    LedgerOpKind.updateBudgetLimit => ledger.updateBudgetLimit(
      budget(),
      picks.amount().abs(),
    ),
    LedgerOpKind.deleteBudget => ledger.deleteBudget(budget()),
    LedgerOpKind.replaceContents => _replaceContents(ledger, picks),
    LedgerOpKind.transaction => _transaction(ledger, picks),
  };
}

List<LedgerChange> _updateEntry(LedgerState ledger, LedgerPicks picks) {
  final id = picks.existingId(ledger.entries.keys);
  final previous = ledger.entries[id];
  final keepsSystemKind = picks.chance(80);
  final next = pickedEntry(
    picks,
    id,
    ledger,
    systemKind: keepsSystemKind ? previous?.systemKind : null,
  );
  return ledger.updateEntry(next);
}

const List<LedgerOpKind> _nestableKinds = [
  LedgerOpKind.addEntry,
  LedgerOpKind.addAccount,
  LedgerOpKind.deleteAccount,
  LedgerOpKind.purgeAccount,
  LedgerOpKind.deleteCategory,
  LedgerOpKind.purgeCategory,
  LedgerOpKind.deleteEntry,
  LedgerOpKind.addBudget,
];

LedgerOp _nestedOp(LedgerPicks picks) => LedgerOp(picks.of(_nestableKinds), [
  for (var i = 0; i < ledgerOpPickCount; i++) picks.number(ledgerOpPickLimit),
]);

void applyIfAccepted(LedgerState ledger, LedgerOp op) {
  try {
    applyLedgerOp(ledger, op);
  } on LedgerError {
    return;
  } on AbortedTransaction {
    return;
  }
}

List<LedgerChange> _replaceContents(LedgerState ledger, LedgerPicks picks) {
  final replacement = ledger.snapshot();
  applyIfAccepted(replacement, _nestedOp(picks));
  return ledger.replaceContents(replacement);
}

List<LedgerChange> _transaction(LedgerState ledger, LedgerPicks picks) {
  final aborts = picks.chance(40);
  final ops = [_nestedOp(picks), _nestedOp(picks)];
  return ledger.transaction(() {
    final changes = [for (final op in ops) ...applyLedgerOp(ledger, op)];
    if (aborts) throw const AbortedTransaction();
    return changes;
  });
}
