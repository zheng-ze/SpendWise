import 'package:analysis/read_models/plans_cash_flow_computation.dart';
import 'package:analysis/read_models/safe_to_spend.dart';
import 'package:analysis/read_models/safe_to_spend_computation.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

final _today = DateTime.utc(2026, 10, 3);
final String _dbs = uuid(1);
final String _card = uuid(2);
final String _savings = uuid(3);
final String _pocket = uuid(4);
final String _binnedCard = uuid(5);
final String _cardPocket = uuid(6);
final String _other = uuid(7);
final String _secondCard = uuid(8);

Decimal _d(String value) => Decimal.parse(value);

List<MoneySource> _sources() => [
  MoneySource.account(account(_dbs, type: AccountType.checking, name: 'dbs')),
  MoneySource.account(
    account(
      _card,
      type: AccountType.card,
      name: 'card',
      subPocketIDs: {_cardPocket},
    ),
  ),
  MoneySource.account(account(_secondCard, type: AccountType.card)),
  MoneySource.account(
    account(_savings, subPocketIDs: {_pocket}, name: 'savings'),
  ),
  MoneySource.pocket(pocket(_pocket)),
  MoneySource.pocket(pocket(_cardPocket)),
  MoneySource.account(account(_other, type: AccountType.other)),
  MoneySource.account(
    account(
      _binnedCard,
      type: AccountType.card,
      lifecycle: LifecycleState.archived,
    ),
  ),
];

RecurringPlan _plan(
  int n, {
  required String amount,
  required DateTime anchor,
  String? source,
  String? destination,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  DateTime? cursor,
  DateTime? endDate,
}) {
  return RecurringPlan(
    id: uuid(100 + n),
    template: EntryTemplate(
      amount: _d(amount),
      name: 'plan $n',
      sourceID: source ?? _dbs,
      destinationID: destination,
    ),
    frequency: frequency,
    anchor: anchor,
    endDate: endDate,
    lastResolvedDate: cursor ?? subtractDays(anchor, 1),
  );
}

Entry _booked(String amount, DateTime date, {required String source}) {
  return entry(amount: _d(amount), date: date, sourceID: source);
}

LedgerState _world({
  List<RecurringPlan> plans = const [],
  List<Entry> entries = const [],
  List<MoneySource>? sources,
}) {
  return LedgerState(
    moneySources: {for (final s in sources ?? _sources()) s.id: s},
    entries: {for (final e in entries) e.id: e},
    plans: {for (final p in plans) p.id: p},
  );
}

Entry _opening([String amount = '1000']) =>
    _booked(amount, DateTime.utc(2026, 9), source: _dbs);

RecurringPlan _salary({int n = 1, DateTime? anchor, DateTime? cursor}) {
  return _plan(
    n,
    amount: '3000',
    anchor: anchor ?? DateTime.utc(2026, 10, 25),
    cursor: cursor,
  );
}

SafeToSpend _safe(LedgerState ledger, {DateTime? today}) {
  return safeToSpend(ledger: ledger, today: today ?? _today);
}

const _typeAmounts = [
  '1',
  '2',
  '4',
  '8',
  '16',
  '32',
  '64',
  '128',
  '256',
  '512',
];

LedgerState _allTypesLedger() {
  final sources = <MoneySource>[];
  final entries = <Entry>[];
  for (final type in AccountType.values) {
    final id = uuid(20 + type.code);
    sources.add(MoneySource.account(account(id, type: type)));
    final amount = _typeAmounts[type.code];
    entries.add(_booked(amount, DateTime.utc(2026, 9), source: id));
  }
  return _world(sources: sources, entries: entries);
}

Decimal _outflows(List<RecurringPlan> plans) {
  final ledger = _world(entries: [_opening()], plans: [_salary(), ...plans]);
  return _safe(ledger).plannedOutflows;
}

DateTime _oct(int day) => DateTime.utc(2026, 10, day);

void main() {
  group('spendable balance', () {
    test('counts own booked balance with pockets present', () {
      final ledger = _world(
        entries: [
          _opening(),
          _booked('-100', _today, source: _dbs),
          _booked('-50', _oct(4), source: _dbs),
          _booked('500', DateTime.utc(2026, 9), source: _savings),
          _booked('8000', DateTime.utc(2026, 9), source: _pocket),
        ],
      );

      final result = _safe(ledger);

      expect(result.spendableBalance, _d('1400'));
    });

    test('only cash, checking, savings and prepaid accounts count', () {
      final result = _safe(_allTypesLedger());

      expect(result.spendableBalance, _d('23'));
    });

    test('matches the first day of the plans cash flow', () {
      final ledger = _allTypesLedger();

      final flow = plansCashFlow(ledger: ledger, today: _today);

      expect(_safe(ledger).spendableBalance, flow.days.first.balance);
    });

    test('a local time today normalizes to its calendar day', () {
      final result = _safe(_world(), today: DateTime.utc(2026, 10, 3, 23, 30));

      expect(result.window.start, _today);
      expect(result.window.end, DateTime.utc(2026, 11, 3));
    });
  });

  group('cards owed', () {
    test('a dated-ahead charge counts', () {
      final ledger = _world(
        entries: [
          _booked('-10', _today, source: _card),
          _booked('-40', DateTime.utc(2026, 11, 8), source: _card),
        ],
      );

      expect(_safe(ledger).cardsOwed, _d('50'));
    });

    test('a card in credit gives 0 and does not offset another card', () {
      final ledger = _world(
        entries: [
          _booked('30', _today, source: _card),
          _booked('-20', _today, source: _secondCard),
        ],
      );

      expect(_safe(ledger).cardsOwed, _d('20'));
    });

    test('a binned card is ignored', () {
      final ledger = _world(
        entries: [_booked('-70', _today, source: _binnedCard)],
      );

      expect(_safe(ledger).cardsOwed, Decimal.zero);
    });

    test('card pockets count', () {
      final ledger = _world(
        entries: [
          _booked('-10', _today, source: _card),
          _booked('-25', _today, source: _cardPocket),
        ],
      );

      expect(_safe(ledger).cardsOwed, _d('35'));
    });
  });

  group('anchor and window', () {
    test('the earliest income plan wins', () {
      final ledger = _world(
        plans: [
          _salary(anchor: _oct(25)),
          _salary(n: 2, anchor: _oct(12)),
          _salary(n: 3, anchor: _oct(30)),
        ],
      );

      final result = _safe(ledger);

      expect(result.incomeAnchor, _oct(12));
      expect(result.window, DateRange(_today, _oct(12)));
    });

    test('an income plan into a non-spendable account is ignored', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '500', source: _other, anchor: _oct(10)),
          _salary(n: 2),
        ],
      );

      expect(_safe(ledger).incomeAnchor, _oct(25));
    });

    test('a zero amount plan is not income', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '0', anchor: _oct(10)),
          _salary(n: 2),
        ],
      );

      expect(_safe(ledger).incomeAnchor, _oct(25));
    });

    test('an income transfer is ignored', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '500', destination: _other, anchor: _oct(10)),
          _salary(n: 2),
        ],
      );

      expect(_safe(ledger).incomeAnchor, _oct(25));
    });

    test('an ended income plan gives no anchor', () {
      final ledger = _world(
        plans: [_plan(1, amount: '500', anchor: _oct(1), endDate: _oct(2))],
      );

      expect(_safe(ledger).incomeAnchor, isNull);
    });

    test('an anchor on today gives an empty window with no outflows', () {
      final ledger = _world(
        plans: [
          _salary(anchor: _today),
          _plan(2, amount: '-20', source: _card, anchor: _today),
        ],
      );

      final result = _safe(ledger);

      expect(result.incomeAnchor, _today);
      expect(result.window, DateRange(_today, _today));
      expect(result.plannedOutflows, Decimal.zero);
    });

    test('the anchor respects the resolve cursor', () {
      final ledger = _world(
        plans: [
          _salary(anchor: _oct(25), cursor: _oct(25)),
          _salary(n: 2, anchor: DateTime.utc(2026, 11, 10)),
        ],
      );

      expect(_safe(ledger).incomeAnchor, DateTime.utc(2026, 11, 10));
    });

    test('no income plan gives the 31-day window', () {
      final ledger = _world(
        plans: [
          _plan(
            1,
            amount: '-20',
            source: _card,
            anchor: DateTime.utc(2026, 11, 2),
          ),
          _plan(
            2,
            amount: '-30',
            source: _card,
            anchor: DateTime.utc(2026, 11, 3),
          ),
        ],
      );

      final result = _safe(ledger);

      expect(result.incomeAnchor, isNull);
      expect(result.window, DateRange(_today, DateTime.utc(2026, 11, 3)));
      expect(result.plannedOutflows, _d('20'));
    });
  });

  group('planned outflows', () {
    test('a card-sourced expense counts', () {
      final outflows = _outflows([
        _plan(2, amount: '-20', source: _card, anchor: _oct(10)),
      ]);

      expect(outflows, _d('20'));
    });

    test('an expense on a spendable account counts', () {
      final outflows = _outflows([_plan(2, amount: '-15', anchor: _oct(10))]);

      expect(outflows, _d('15'));
    });

    test('an expense on a non-spendable account counts 0', () {
      final outflows = _outflows([
        _plan(2, amount: '-15', source: _other, anchor: _oct(10)),
      ]);

      expect(outflows, Decimal.zero);
    });

    test('an inflow adds nothing', () {
      final outflows = _outflows([
        _plan(2, amount: '40', source: _card, anchor: _oct(10)),
      ]);

      expect(outflows, Decimal.zero);
    });

    test('transfers between a spendable account and a card count 0', () {
      final outflows = _outflows([
        _plan(2, amount: '100', destination: _card, anchor: _oct(10)),
        _plan(
          3,
          amount: '100',
          source: _card,
          destination: _dbs,
          anchor: _oct(11),
        ),
      ]);

      expect(outflows, Decimal.zero);
    });

    test('a transfer to a pocket or non-spendable account is an outflow', () {
      final outflows = _outflows([
        _plan(2, amount: '70', destination: _pocket, anchor: _oct(10)),
        _plan(3, amount: '40', destination: _other, anchor: _oct(11)),
      ]);

      expect(outflows, _d('110'));
    });

    test('an incoming transfer adds nothing', () {
      final outflows = _outflows([
        _plan(
          2,
          amount: '90',
          source: _other,
          destination: _dbs,
          anchor: _oct(10),
        ),
      ]);

      expect(outflows, Decimal.zero);
    });

    test('a transfer within the set counts 0', () {
      final ledger = _world(
        plans: [
          _salary(),
          _plan(2, amount: '60', destination: _savings, anchor: _oct(10)),
        ],
      );

      final result = _safe(ledger);

      expect(result.plannedOutflows, Decimal.zero);
    });

    test('occurrences on or after the anchor are not counted', () {
      final outflows = _outflows([
        _plan(2, amount: '-20', source: _card, anchor: _oct(25)),
      ]);

      expect(outflows, Decimal.zero);
    });
  });

  group('amount', () {
    test('subtracts cards owed and outflows from the balance', () {
      final ledger = _world(
        entries: [
          _opening(),
          _booked('-60', _today, source: _card),
        ],
        plans: [
          _salary(),
          _plan(2, amount: '-15.50', source: _card, anchor: _oct(10)),
        ],
      );

      final result = _safe(ledger);

      expect(result.spendableBalance, _d('1000'));
      expect(result.cardsOwed, _d('60'));
      expect(result.plannedOutflows, _d('15.50'));
      expect(result.amount, _d('924.50'));
    });

    test('a negative result is not clamped', () {
      final ledger = _world(
        entries: [_opening('100')],
        plans: [
          _salary(),
          _plan(2, amount: '-300', anchor: _oct(10)),
        ],
      );

      expect(_safe(ledger).amount, _d('-200'));
    });
  });

  group('value semantics', () {
    test('equal values share equality, hash and text', () {
      SafeToSpend build() => SafeToSpend(
        spendableBalance: _d('1'),
        cardsOwed: _d('2'),
        plannedOutflows: _d('3'),
        window: DateRange(_today, _oct(10)),
        incomeAnchor: _oct(10),
        amount: _d('-4'),
      );

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build().toString(), contains('amount: -4'));
      expect(build(), isNot(_safe(_world())));
    });

    test('local non-midnight dates normalize to their UTC days', () {
      final safe = SafeToSpend(
        spendableBalance: _d('1'),
        cardsOwed: _d('2'),
        plannedOutflows: _d('3'),
        window: DateRange(
          DateTime.utc(2026, 10, 3, 9),
          DateTime.utc(2026, 10, 10, 18),
        ),
        incomeAnchor: DateTime.utc(2026, 10, 10, 18),
        amount: _d('-4'),
      );

      expect(safe.window, DateRange(_today, _oct(10)));
      expect(safe.incomeAnchor, _oct(10));
    });

    test('a null income anchor stays null', () {
      final safe = SafeToSpend(
        spendableBalance: _d('1'),
        cardsOwed: _d('2'),
        plannedOutflows: _d('3'),
        window: DateRange(_today, _oct(10)),
        incomeAnchor: null,
        amount: _d('-4'),
      );

      expect(safe.incomeAnchor, isNull);
    });
  });
}
