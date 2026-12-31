part of 'drift_ledger_store.dart';

final class PersistenceBarrierFailure implements Exception {
  const new(this.message, {this.cause, this.stackTrace});

  final String message;

  final Object? cause;

  final StackTrace? stackTrace;

  @override
  String toString() => 'PersistenceBarrierFailure: $message';
}

final class StoreDisposedFailure implements Exception {
  const new();

  @override
  String toString() => 'StoreDisposedFailure: the ledger store is disposed.';
}
