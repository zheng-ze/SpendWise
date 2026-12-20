final class LedgerNotReady implements Exception {
  const LedgerNotReady(this.message);

  final String message;

  @override
  String toString() => message;
}
