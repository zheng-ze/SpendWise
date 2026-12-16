import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/overview/overview_savings_pocket_mapping.dart';

const _savingsID = 'a0000000-0000-4000-8000-00000000000a';
const _checkingID = 'a0000000-0000-4000-8000-00000000000b';
const _walletID = 'a0000000-0000-4000-8000-00000000000c';
const _emergencyID = 'b0000000-0000-4000-8000-00000000000a';
const _holidayID = 'b0000000-0000-4000-8000-00000000000b';
const _checkingHolidayID = 'b0000000-0000-4000-8000-00000000000c';

Account _account(
  String id,
  String name,
  AccountType type, {
  Set<String> pockets = const {},
  LifecycleState lifecycle = LifecycleState.active,
}) => Account(
  id: id,
  name: name,
  type: type,
  subPocketIDs: pockets,
  lifecycle: lifecycle,
);

SubPocket _pocket(
  String id,
  String name, {
  LifecycleState lifecycle = LifecycleState.active,
}) => SubPocket(id: id, name: name, lifecycle: lifecycle);

LedgerView _ledger({
  required List<Account> accounts,
  List<SubPocket> pockets = const [],
  List<Entry> entries = const [],
}) => LedgerState(
  moneySources: {
    for (final account in accounts) account.id: MoneySource.account(account),
    for (final pocket in pockets) pocket.id: MoneySource.pocket(pocket),
  },
  entries: {for (final entry in entries) entry.id: entry},
);

Entry _entry(String sourceID, String amount) => Entry(
  date: DateTime.utc(2026),
  amount: Decimal.parse(amount),
  name: 'e',
  sourceID: sourceID,
);

LedgerView _seedLike({
  LifecycleState savingsLifecycle = LifecycleState.active,
  LifecycleState holidayLifecycle = LifecycleState.active,
}) => _ledger(
  accounts: [
    _account(
      _savingsID,
      'OCBC Savings',
      AccountType.savings,
      pockets: {_emergencyID, _holidayID},
      lifecycle: savingsLifecycle,
    ),
    _account(_checkingID, 'DBS Checking', AccountType.checking),
  ],
  pockets: [
    _pocket(_emergencyID, 'Emergency Fund'),
    _pocket(_holidayID, 'Holiday', lifecycle: holidayLifecycle),
  ],
  entries: [
    _entry(_savingsID, '1700'),
    _entry(_emergencyID, '8000'),
    _entry(_holidayID, '650.5'),
  ],
);

void main() {
  group('overviewSavingsPocket', () {
    test('a chosen active pocket gives its plain name and own balance', () {
      final pocket = overviewSavingsPocket(_seedLike(), _holidayID);

      expect(pocket?.name, 'Holiday');
      expect(pocket?.balance, '650.50');
    });

    test('a chosen pocket with no entries has a zero balance', () {
      final state = _ledger(
        accounts: [
          _account(
            _savingsID,
            'OCBC Savings',
            AccountType.savings,
            pockets: {_holidayID},
          ),
        ],
        pockets: [_pocket(_holidayID, 'Holiday')],
      );

      expect(overviewSavingsPocket(state, _holidayID)?.balance, '0.00');
    });

    test('a null ID gives null', () {
      expect(overviewSavingsPocket(_seedLike(), null), isNull);
    });

    test('an unknown ID gives null', () {
      const unknownID = 'b0000000-0000-4000-8000-0000000000ff';

      expect(overviewSavingsPocket(_seedLike(), unknownID), isNull);
    });

    test('an account ID gives null', () {
      expect(overviewSavingsPocket(_seedLike(), _savingsID), isNull);
    });

    test('a binned pocket gives null', () {
      final state = _seedLike(holidayLifecycle: LifecycleState.archived);

      expect(overviewSavingsPocket(state, _holidayID), isNull);
    });

    test('a pocket whose parent is binned gives null', () {
      final state = _seedLike(savingsLifecycle: LifecycleState.archived);

      expect(overviewSavingsPocket(state, _holidayID), isNull);
    });
  });

  group('overviewPocketGroups', () {
    LedgerView sameNamedPockets() => _ledger(
      accounts: [
        _account(
          _savingsID,
          'OCBC Savings',
          AccountType.savings,
          pockets: {_holidayID},
        ),
        _account(
          _checkingID,
          'DBS Checking',
          AccountType.checking,
          pockets: {_checkingHolidayID},
        ),
      ],
      pockets: [
        _pocket(_holidayID, 'Holiday'),
        _pocket(_checkingHolidayID, 'Holiday'),
      ],
    );

    test('groups follow Money list order with pockets sorted by name', () {
      final groups = overviewPocketGroups(_seedLike());

      expect(groups, [
        const OverviewPocketGroup(
          accountID: _savingsID,
          accountName: 'OCBC Savings',
          pockets: [
            OverviewPocketChoice(id: _emergencyID, name: 'Emergency Fund'),
            OverviewPocketChoice(id: _holidayID, name: 'Holiday'),
          ],
        ),
      ]);
    });

    test('groups follow account type order, not name order, with sorted '
        'pockets', () {
      const alphaSavingsID = 'a0000000-0000-4000-8000-0000000000ac';
      const zetaCheckingID = 'a0000000-0000-4000-8000-0000000000bd';
      const zuluID = 'b0000000-0000-4000-8000-0000000000ca';
      const alphaID = 'b0000000-0000-4000-8000-0000000000db';
      const mikeID = 'b0000000-0000-4000-8000-0000000000ec';
      const yankeeID = 'b0000000-0000-4000-8000-0000000000fd';
      const bravoID = 'b0000000-0000-4000-8000-0000000000ae';
      final state = _ledger(
        accounts: [
          _account(
            alphaSavingsID,
            'Alpha Savings',
            AccountType.savings,
            pockets: {zuluID, alphaID, mikeID},
          ),
          _account(
            zetaCheckingID,
            'Zeta Checking',
            AccountType.checking,
            pockets: {yankeeID, bravoID},
          ),
        ],
        pockets: [
          _pocket(zuluID, 'Zulu'),
          _pocket(alphaID, 'Alpha'),
          _pocket(mikeID, 'Mike'),
          _pocket(yankeeID, 'Yankee'),
          _pocket(bravoID, 'Bravo'),
        ],
      );

      final groups = overviewPocketGroups(state);

      expect(groups.map((group) => group.accountName), [
        'Zeta Checking',
        'Alpha Savings',
      ]);
      expect(groups[0].pockets.map((pocket) => pocket.name), [
        'Bravo',
        'Yankee',
      ]);
      expect(groups[1].pockets.map((pocket) => pocket.name), [
        'Alpha',
        'Mike',
        'Zulu',
      ]);
    });

    test('an account without active pockets is omitted', () {
      final groups = overviewPocketGroups(_seedLike());

      expect(
        groups.map((group) => group.accountID),
        isNot(contains(_checkingID)),
      );
    });

    test('a binned pocket is omitted', () {
      final state = _seedLike(holidayLifecycle: LifecycleState.archived);

      final pockets = overviewPocketGroups(state).single.pockets;

      expect(pockets.map((pocket) => pocket.id), [_emergencyID]);
    });

    test('the pockets of a binned account are omitted', () {
      final state = _seedLike(savingsLifecycle: LifecycleState.archived);

      expect(overviewPocketGroups(state), isEmpty);
    });

    test('same-named pockets land in separate groups under their parent', () {
      final groups = overviewPocketGroups(sameNamedPockets());

      expect(groups.map((group) => group.accountName).toSet(), {
        'OCBC Savings',
        'DBS Checking',
      });
      expect(
        groups.expand((group) => group.pockets).map((pocket) => pocket.name),
        ['Holiday', 'Holiday'],
      );
    });

    test('no active pocket gives an empty list', () {
      final state = _ledger(
        accounts: [_account(_walletID, 'Wallet', AccountType.cash)],
      );

      expect(overviewPocketGroups(state), isEmpty);
    });
  });
}
