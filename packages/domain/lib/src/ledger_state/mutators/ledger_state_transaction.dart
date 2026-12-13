part of '../ledger_state.dart';

extension LedgerStateTransaction on LedgerState {
  // MARK: - Transaction

  /// Runs [body] and restores the contents from before it when it throws.
  T transaction<T>(T Function() body) {
    final backup = snapshot();
    try {
      return body();
    } on Object {
      replaceContents(backup);
      rethrow;
    }
  }
}
