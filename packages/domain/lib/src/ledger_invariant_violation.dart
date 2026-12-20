final class LedgerInvariantViolation implements Exception {
  const LedgerInvariantViolation(this.clause, this.detail);

  final int clause;

  final String detail;

  String get message => 'Ledger invariant $clause violated: $detail';

  @override
  String toString() => message;
}
