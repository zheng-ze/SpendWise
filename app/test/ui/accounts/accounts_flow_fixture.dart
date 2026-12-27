import 'package:domain/domain.dart';
import 'package:spendwise/ledger/ledger.dart';

final checking = Account(
  id: 'a0000000-0000-0000-0000-000000000001',
  name: 'Main Checking',
  type: AccountType.checking,
  subPocketIDs: const {'a0000000-0000-0000-0000-000000000003'},
);

final card = Account(
  id: 'a0000000-0000-0000-0000-000000000002',
  name: 'Travel Card',
  type: AccountType.card,
);

final rentPocket = SubPocket(
  id: 'a0000000-0000-0000-0000-000000000003',
  name: 'Rent',
);

Ledger buildAccountsLedger() => Ledger(
  state: LedgerState(
    moneySources: {
      checking.id: MoneySource.account(checking),
      card.id: MoneySource.account(card),
      rentPocket.id: MoneySource.pocket(rentPocket),
    },
  ),
);
