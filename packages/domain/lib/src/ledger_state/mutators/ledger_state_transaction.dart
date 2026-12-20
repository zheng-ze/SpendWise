part of '../ledger_state.dart';

extension LedgerStateTransaction on LedgerState {
  T transaction<T>(T Function() body) {
    final backup = snapshot();
    try {
      final result = body();
      if (result is Future) throw const AsyncTransactionBody();
      return result;
    } on Object {
      replaceContents(backup);
      rethrow;
    }
  }
}
