import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _checking = '00000000-0000-4000-8000-0000000000a1';
const _savings = '00000000-0000-4000-8000-0000000000a2';
const _card = '00000000-0000-4000-8000-0000000000a3';
const _pocket = '00000000-0000-4000-8000-0000000000a4';
const _archived = '00000000-0000-4000-8000-0000000000a5';
const _unknown = '00000000-0000-4000-8000-0000000000a6';

Account _account(
  String id, {
  AccountType type = AccountType.checking,
  LifecycleState lifecycle = LifecycleState.active,
}) {
  return Account(id: id, name: 'account', type: type, lifecycle: lifecycle);
}

LedgerState _ledger() {
  final sources = [
    MoneySource.account(_account(_checking)),
    MoneySource.account(_account(_savings, type: AccountType.savings)),
    MoneySource.account(_account(_card, type: AccountType.card)),
    MoneySource.account(
      _account(_archived, lifecycle: LifecycleState.archived),
    ),
    MoneySource.pocket(
      SubPocket(
        id: _pocket,
        name: 'pocket',
        incomingTransfersAsExpenses: false,
        lifecycle: LifecycleState.active,
      ),
    ),
  ];
  return LedgerState(
    moneySources: {for (final source in sources) source.id: source},
  );
}

void main() {
  test('keeps active non-card accounts', () {
    final spendable = spendableAccountIDsIn(_ledger(), {_checking, _savings});

    expect(spendable, {_checking, _savings});
  });

  test('normalizes an uppercase candidate to its lowercase account ID', () {
    final spendable = spendableAccountIDsIn(_ledger(), {
      _checking.toUpperCase(),
    });

    expect(spendable, {_checking});
  });

  test('drops a card account', () {
    final spendable = spendableAccountIDsIn(_ledger(), {_card});

    expect(spendable, isEmpty);
  });

  test('drops a pocket', () {
    final spendable = spendableAccountIDsIn(_ledger(), {_pocket});

    expect(spendable, isEmpty);
  });

  test('drops an unknown ID', () {
    final spendable = spendableAccountIDsIn(_ledger(), {_unknown});

    expect(spendable, isEmpty);
  });

  test('drops an inactive account', () {
    final spendable = spendableAccountIDsIn(_ledger(), {_archived});

    expect(spendable, isEmpty);
  });
}
