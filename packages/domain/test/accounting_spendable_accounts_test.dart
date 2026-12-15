import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _accountID = '00000000-0000-4000-8000-0000000000a1';
const _pocketID = '00000000-0000-4000-8000-0000000000a4';
const _spendableTypes = {
  AccountType.cash,
  AccountType.checking,
  AccountType.savings,
  AccountType.prepaid,
};

MoneySource _account(
  String id,
  AccountType type, {
  LifecycleState lifecycle = LifecycleState.active,
}) {
  return MoneySource.account(
    Account(id: id, name: 'account', type: type, lifecycle: lifecycle),
  );
}

LedgerState _ledger(List<MoneySource> sources) {
  return LedgerState(
    moneySources: {for (final source in sources) source.id: source},
  );
}

void main() {
  for (final type in AccountType.values) {
    final counts = _spendableTypes.contains(type);
    test('a ${type.name} account ${counts ? 'is' : 'is not'} spendable', () {
      final ledger = _ledger([_account(_accountID, type)]);

      expect(spendableAccountIDs(ledger), counts ? {_accountID} : isEmpty);
    });
  }

  test('an archived checking account is excluded', () {
    final ledger = _ledger([
      _account(
        _accountID,
        AccountType.checking,
        lifecycle: LifecycleState.archived,
      ),
    ]);

    expect(spendableAccountIDs(ledger), isEmpty);
  });

  test('a pocket is excluded', () {
    final pocket = MoneySource.pocket(
      SubPocket(
        id: _pocketID,
        name: 'pocket',
        incomingTransfersAsExpenses: false,
        lifecycle: LifecycleState.active,
      ),
    );

    expect(spendableAccountIDs(_ledger([pocket])), isEmpty);
  });

  test('an empty ledger has no spendable accounts', () {
    expect(spendableAccountIDs(LedgerState()), isEmpty);
  });
}
