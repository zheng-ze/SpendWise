class LedgerLocked implements Exception {
  const new();

  @override
  String toString() => 'The ledger is locked while an import is running.';
}
