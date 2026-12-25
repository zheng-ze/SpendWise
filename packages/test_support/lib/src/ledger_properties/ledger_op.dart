const ledgerOpPickCount = 8;
const ledgerOpPickLimit = 100;

enum LedgerOpKind {
  addAccount,
  updateAccount,
  deleteAccount,
  restoreAccount,
  purgeAccount,
  addPocket,
  updatePocket,
  deletePocket,
  restorePocket,
  purgePocket,
  addCategory,
  updateCategory,
  deleteCategory,
  restoreCategory,
  purgeCategory,
  addEntry,
  updateEntry,
  setOpeningBalance,
  deleteEntry,
  archiveEntry,
  restoreEntry,
  purgeEntry,
  addPlan,
  updatePlan,
  deletePlan,
  resolvePlans,
  addBudget,
  updateBudgetLimit,
  deleteBudget,
  replaceContents,
  transaction,
}

class LedgerOp {
  const LedgerOp(this.kind, this.picks);

  final LedgerOpKind kind;

  final List<int> picks;

  @override
  String toString() => 'LedgerOp(LedgerOpKind.${kind.name}, $picks)';
}

class AbortedTransaction implements Exception {
  const AbortedTransaction();
}
