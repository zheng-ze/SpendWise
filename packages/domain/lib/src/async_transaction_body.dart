final class AsyncTransactionBody implements Exception {
  const AsyncTransactionBody();

  @override
  String toString() => 'A transaction body must not be async.';
}
