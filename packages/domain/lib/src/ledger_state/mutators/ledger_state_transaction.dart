part of '../ledger_state.dart';

extension LedgerStateTransaction on LedgerState {
  // MARK: - Transaction

  /// Runs the synchronous [body] and restores the contents from before it when it throws.
  T transaction<T>(T Function() body) {
    final backup = snapshot();
    try {
      final result = body();
      assert(result is! Future, 'transaction body must not be async');
      return result;
    } on Object {
      replaceContents(backup);
      rethrow;
    }
  }
}
