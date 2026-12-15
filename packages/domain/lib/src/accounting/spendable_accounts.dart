import 'package:domain/src/ledger_state/ledger_state.dart';

Set<String> spendableAccountIDs(LedgerView ledger) {
  return {
    for (final source in ledger.moneySources.values)
      if (source.asAccount case final account?)
        if (account.lifecycle.isActive && account.type.countsAsSpendable)
          account.id,
  };
}
