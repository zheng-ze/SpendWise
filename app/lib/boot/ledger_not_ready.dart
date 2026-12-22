final class LedgerNotReady implements Exception {
  const new(this.message);

  final String message;

  @override
  String toString() => message;
}
