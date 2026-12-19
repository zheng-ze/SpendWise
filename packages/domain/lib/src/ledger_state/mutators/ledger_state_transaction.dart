part of '../ledger_state.dart';

extension LedgerStateTransaction on LedgerState {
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
