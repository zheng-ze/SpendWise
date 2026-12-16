import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/overview/overview_account_balances_mapping.dart';

const _savingsID = 'a0000000-0000-4000-8000-00000000000a';
const _checkingID = 'a0000000-0000-4000-8000-00000000000b';
const _cardID = 'a0000000-0000-4000-8000-00000000000c';
const _emergencyID = 'b0000000-0000-4000-8000-00000000000a';
const _holidayID = 'b0000000-0000-4000-8000-00000000000b';

Decimal _dec(String value) => Decimal.parse(value);

Entry _entry(String sourceID, String amount) => Entry(
  date: DateTime.utc(2026),
  amount: _dec(amount),
  name: 'e',
  sourceID: sourceID,
);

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
    _entry(_holidayID, '650'),
    _entry(_checkingID, '500'),
  ],
);

void main() {
  group('overviewAccountBalanceRows', () {
    test('a parent with pockets carries the counted-once breakdown', () {
      final rows = overviewAccountBalanceRows(_seedLike(), {_savingsID});

      final row = rows.single;
      expect(row.name, 'OCBC Savings');
      expect(row.total, '10,350.00');
      expect(
        row.breakdown,
        const OverviewBalanceBreakdown(
          note: 'Own balance and two pockets, counted once',
          lines: [
            OverviewBalanceLine(label: 'Own balance', amount: '1,700.00'),
            OverviewBalanceLine(label: 'Emergency Fund', amount: '8,000.00'),
            OverviewBalanceLine(label: 'Holiday', amount: '650.00'),
          ],
        ),
      );
    });

    test('one pocket is worded as a word', () {
      final rows = overviewAccountBalanceRows(
        _seedLike(holidayLifecycle: LifecycleState.archived),
        {_savingsID},
      );

      expect(
        rows.single.breakdown!.note,
        'Own balance and one pocket, counted once',
      );
    });

    test('ten or more pockets use digits', () {
      final ids = [
        for (var i = 0; i < 10; i++)
          'c0000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      ];
      final state = _ledger(
        accounts: [
          _account(
            _savingsID,
            'Big',
            AccountType.savings,
            pockets: ids.toSet(),
          ),
        ],
        pockets: [for (final id in ids) _pocket(id, 'P$id')],
      );

      final rows = overviewAccountBalanceRows(state, {_savingsID});

      expect(
        rows.single.breakdown!.note,
        'Own balance and 10 pockets, counted once',
      );
    });

    test('nine pockets are still a word', () {
      final ids = [
        for (var i = 0; i < 9; i++)
          'c0000000-0000-4000-8000-${i.toString().padLeft(12, '0')}',
      ];
      final state = _ledger(
        accounts: [
          _account(
            _savingsID,
            'Big',
            AccountType.savings,
            pockets: ids.toSet(),
          ),
        ],
        pockets: [for (final id in ids) _pocket(id, 'P$id')],
      );

      final rows = overviewAccountBalanceRows(state, {_savingsID});

      expect(
        rows.single.breakdown!.note,
        'Own balance and nine pockets, counted once',
      );
    });

    test('a parent without pockets has no breakdown', () {
      final rows = overviewAccountBalanceRows(_seedLike(), {_checkingID});

      expect(rows.single.total, '500.00');
      expect(rows.single.breakdown, isNull);
    });

    test('a chosen pocket gets its own row while its parent is chosen', () {
      final rows = overviewAccountBalanceRows(_seedLike(), {
        _emergencyID,
        _savingsID,
      });

      expect(rows.map((row) => row.id), [_savingsID, _emergencyID]);
      expect(rows.first.total, '10,350.00');
      expect(rows.last.name, 'OCBC Savings/Emergency Fund');
      expect(rows.last.total, '8,000.00');
      expect(rows.last.breakdown, isNull);
    });

    test('a chosen pocket shows without its parent chosen', () {
      final rows = overviewAccountBalanceRows(_seedLike(), {_holidayID});

      expect(rows.single.id, _holidayID);
      expect(rows.single.total, '650.00');
    });

    test('a binned account is dropped', () {
      final state = _seedLike(savingsLifecycle: LifecycleState.archived);

      expect(overviewAccountBalanceRows(state, {_savingsID}), isEmpty);
    });

    test('a pocket whose parent is binned is dropped', () {
      final state = _seedLike(savingsLifecycle: LifecycleState.archived);

      expect(overviewAccountBalanceRows(state, {_emergencyID}), isEmpty);
    });

    test('a binned pocket is dropped and absent from its parent breakdown', () {
      final state = _seedLike(holidayLifecycle: LifecycleState.archived);

      final rows = overviewAccountBalanceRows(state, {_savingsID, _holidayID});

      expect(rows.map((row) => row.id), [_savingsID]);
      expect(rows.single.total, '9,700.00');
      expect(rows.single.breakdown!.lines.map((line) => line.label), [
        'Own balance',
        'Emergency Fund',
      ]);
    });

    test('every chosen item binned leaves no rows', () {
      final state = _seedLike(
        savingsLifecycle: LifecycleState.archived,
        holidayLifecycle: LifecycleState.archived,
      );

      expect(
        overviewAccountBalanceRows(state, {_savingsID, _holidayID}),
        isEmpty,
      );
    });

    test('rows follow Money list order whatever the chosen set order', () {
      final state = _seedLike();

      final forward = overviewAccountBalanceRows(state, {
        _checkingID,
        _savingsID,
      });
      final backward = overviewAccountBalanceRows(state, {
        _savingsID,
        _checkingID,
      });

      expect(forward.map((row) => row.id), [_checkingID, _savingsID]);
      expect(backward, forward);
    });

    test('a card shows its signed negative total', () {
      final state = _ledger(
        accounts: [_account(_cardID, 'Amex', AccountType.card)],
        entries: [_entry(_cardID, '-1234')],
      );

      final rows = overviewAccountBalanceRows(state, {_cardID});

      expect(rows.single.total, '-1,234.00');
    });

    test('unknown IDs are ignored', () {
      final rows = overviewAccountBalanceRows(_seedLike(), {
        'd0000000-0000-4000-8000-000000000000',
      });

      expect(rows, isEmpty);
    });
  });

  group('overviewAccountChoices', () {
    test('lists accounts in Money order, each followed by its pockets', () {
      final choices = overviewAccountChoices(_seedLike());

      expect(choices, const [
        OverviewAccountChoice(
          id: _checkingID,
          name: 'DBS Checking',
          total: '500.00',
          isPocket: false,
        ),
        OverviewAccountChoice(
          id: _savingsID,
          name: 'OCBC Savings',
          total: '10,350.00',
          isPocket: false,
        ),
        OverviewAccountChoice(
          id: _emergencyID,
          name: 'Emergency Fund',
          total: '8,000.00',
          isPocket: true,
        ),
        OverviewAccountChoice(
          id: _holidayID,
          name: 'Holiday',
          total: '650.00',
          isPocket: true,
        ),
      ]);
    });

    test('lists Loan and Overdraft accounts after the other types', () {
      const loanID = 'a0000000-0000-4000-8000-00000000000d';
      const overdraftID = 'a0000000-0000-4000-8000-00000000000e';
      final state = _ledger(
        accounts: [
          _account(overdraftID, 'Overdraft', AccountType.overdraft),
          _account(loanID, 'Loan', AccountType.loan),
          _account(_checkingID, 'Checking', AccountType.checking),
        ],
      );

      final choices = overviewAccountChoices(state);

      expect(choices.map((c) => c.id), [_checkingID, loanID, overdraftID]);
    });

    test('omits a binned account, its pockets and a binned pocket', () {
      final binnedParent = overviewAccountChoices(
        _seedLike(savingsLifecycle: LifecycleState.archived),
      );
      final binnedPocket = overviewAccountChoices(
        _seedLike(holidayLifecycle: LifecycleState.archived),
      );

      expect(binnedParent.map((c) => c.id), [_checkingID]);
      expect(binnedPocket.map((c) => c.id), [
        _checkingID,
        _savingsID,
        _emergencyID,
      ]);
    });
  });

  group('toggledAccountChoice', () {
    test('adds an absent ID and removes a present one without mutating', () {
      final chosen = {_savingsID};

      final added = toggledAccountChoice(chosen, _checkingID);
      final removed = toggledAccountChoice(chosen, _savingsID);

      expect(added, {_savingsID, _checkingID});
      expect(removed, isEmpty);
      expect(chosen, {_savingsID});
    });
  });

  test('value equality holds for rows, lines and breakdowns', () {
    const line = OverviewBalanceLine(label: 'Own balance', amount: '1.00');
    const breakdown = OverviewBalanceBreakdown(note: 'n', lines: [line]);

    expect(
      const OverviewBalanceRow(
        id: 'x',
        name: 'n',
        total: '1.00',
        breakdown: breakdown,
      ),
      const OverviewBalanceRow(
        id: 'x',
        name: 'n',
        total: '1.00',
        breakdown: breakdown,
      ),
    );
    expect(
      const OverviewBalanceRow(id: 'x', name: 'n', total: '1.00').hashCode,
      const OverviewBalanceRow(id: 'x', name: 'n', total: '1.00').hashCode,
    );
  });
}
