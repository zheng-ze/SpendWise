import 'package:domain/domain.dart';
import 'package:test/test.dart';

import '../support/builders.dart';

final _today = DateTime.utc(2026, 10, 3);
final _dbs = uuid(1);
final _card = uuid(2);
final _savings = uuid(3);
final _pocket = uuid(4);
final _archived = uuid(5);
const _lettered = 'abcdef00-0000-4000-8000-00000000000a';
const _oneDay = Duration(days: 1);

Decimal _d(String value) => Decimal.parse(value);

List<MoneySource> _sources() => [
  MoneySource.account(account(_dbs, type: AccountType.checking, name: 'dbs')),
  MoneySource.account(account(_card, type: AccountType.card, name: 'card')),
  MoneySource.account(
    account(_savings, subPocketIDs: {_pocket}, name: 'savings'),
  ),
  MoneySource.pocket(pocket(_pocket)),
  MoneySource.account(
    account(_archived, lifecycle: LifecycleState.archived, name: 'old'),
  ),
];

RecurringPlan _plan(
  int n, {
  required String amount,
  String? source,
  String? destination,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  required DateTime anchor,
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
    lastResolvedDate: cursor ?? anchor.subtract(_oneDay),
  );
}

Entry _booked(String amount, DateTime date, {String? source, String? id}) {
  return entry(
    id: id,
    amount: _d(amount),
    date: date,
    sourceID: source ?? _dbs,
  );
}

LedgerState _world({
  List<RecurringPlan> plans = const [],
  List<Entry> entries = const [],
  List<Entry> binned = const [],
  List<MoneySource>? sources,
}) {
  return LedgerState(
    moneySources: {for (final s in sources ?? _sources()) s.id: s},
    entries: {for (final e in entries) e.id: e},
    binnedEntries: {for (final e in binned) e.id: e},
    plans: {for (final p in plans) p.id: p},
  );
}

Entry _opening([String amount = '1000']) =>
    _booked(amount, DateTime.utc(2026, 9));

PlansCashFlow _flow(
  LedgerState ledger, {
  Set<String>? spendable,
  DateTime? today,
}) {
  return plansCashFlow(
    ledger: ledger,
    spendableAccountIDs: spendable ?? {_dbs},
    today: today ?? _today,
  );
}

Decimal _on(PlansCashFlow flow, DateTime date) =>
    flow.days.singleWhere((point) => point.date == date).balance;

DateTime _day(int offset) => _today.add(Duration(days: offset));

void main() {
  group('inputs', () {
    test('start balance counts booked entries only', () {
      final ledger = _world(
        entries: [
          _opening(),
          _booked('-100', _today),
          _booked('-50', _day(1)),
          _booked('500', DateTime.utc(2026, 9), source: _pocket),
        ],
        binned: [_booked('-999', DateTime.utc(2026, 9))],
      );

      final flow = _flow(ledger);

      expect(flow.days.first.balance, _d('900'));
      expect(flow.end.balance, _d('900'));
    });

    test('uppercase IDs normalize', () {
      final sources = [
        MoneySource.account(account(_lettered, type: AccountType.checking)),
      ];
      final ledger = _world(
        sources: sources,
        entries: [_booked('250', DateTime.utc(2026, 9), source: _lettered)],
      );

      final flow = _flow(ledger, spendable: {_lettered.toUpperCase()});

      expect(_lettered.toUpperCase(), isNot(_lettered));
      expect(flow.days.first.balance, _d('250'));
    });

    test('a local time today normalizes to its calendar day', () {
      final flow = _flow(_world(), today: DateTime(2026, 10, 3, 23, 30));

      expect(flow.days.first.date, _today);
      expect(flow.end.date, _day(30));
    });

    test('pocket, unknown, archived and card IDs are dropped', () {
      final ledger = _world(
        entries: [
          _opening(),
          _booked('200', DateTime.utc(2026, 9), source: _pocket),
          _booked('300', DateTime.utc(2026, 9), source: _archived),
          _booked('400', DateTime.utc(2026, 9), source: _card),
        ],
      );
      final ids = {_dbs, _pocket, _archived, _card, uuid(99)};

      final flow = _flow(ledger, spendable: ids);

      expect(flow.days.first.balance, _d('1000'));
    });

    test('an empty ledger gives 31 flat zero points', () {
      final flow = _flow(LedgerState());

      expect(flow.days, hasLength(31));
      expect(flow.days.every((point) => point.balance == Decimal.zero), isTrue);
      expect(flow.lowest, flow.days.first);
      expect(flow.end.date, _day(30));
    });
  });

  group('movements', () {
    test('income and expense on the set move the line', () {
      final ledger = _world(
        entries: [_opening()],
        plans: [
          _plan(1, amount: '-98', anchor: _day(7)),
          _plan(2, amount: '3200', anchor: _day(22)),
          _plan(3, amount: '-2', anchor: _day(7)),
        ],
      );

      final flow = _flow(ledger);

      expect(_on(flow, _day(6)), _d('1000'));
      expect(_on(flow, _day(7)), _d('900'));
      expect(_on(flow, _day(22)), _d('4100'));
      expect(flow.end.balance, _d('4100'));
    });

    test('a card-sourced plan does not move the line', () {
      final ledger = _world(
        entries: [_opening()],
        plans: [_plan(1, amount: '-19.98', source: _card, anchor: _day(5))],
      );

      expect(_flow(ledger).end.balance, _d('1000'));
    });

    for (final (label, source, destination, set, expected) in [
      ('out of the set', _dbs, _savings, {_dbs}, '-100'),
      ('into the set', _savings, _dbs, {_dbs}, '100'),
      ('within the set', _dbs, _savings, {_dbs, _savings}, '0'),
      ('a repayment to a card', _dbs, _card, {_dbs}, '-100'),
    ]) {
      test('a transfer $label moves the line by $expected', () {
        final plan = _plan(
          1,
          amount: '100',
          source: source,
          destination: destination,
          anchor: _day(3),
        );
        final ledger = _world(plans: [plan]);

        final flow = _flow(ledger, spendable: set);

        expect(flow.end.balance, _d(expected));
      });
    }

    test('a negative-amount transfer is projected as its swapped form', () {
      final ledger = _world(
        plans: [
          _plan(
            1,
            amount: '-100',
            source: _dbs,
            destination: _savings,
            anchor: _day(3),
          ),
        ],
      );

      final flow = _flow(ledger, spendable: {_savings});

      expect(flow.end.balance, _d('-100'));
    });
  });

  group('window and schedules', () {
    test('day 0 and day 30 are included, day 31 is excluded', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '-1', anchor: _day(0)),
          _plan(2, amount: '-10', anchor: _day(30)),
          _plan(3, amount: '-100', anchor: _day(31)),
        ],
      );

      final flow = _flow(ledger);

      expect(flow.days, hasLength(31));
      expect(flow.days.first.balance, _d('-1'));
      expect(flow.end.balance, _d('-11'));
    });

    for (final (label, frequency, anchor, charges) in [
      ('weekly', RecurrenceFrequency.weekly, DateTime.utc(2026, 10, 3), 5),
      ('biweekly', RecurrenceFrequency.biweekly, DateTime.utc(2026, 10, 3), 3),
      ('monthly', RecurrenceFrequency.monthly, DateTime.utc(2026, 9, 15), 1),
      (
        'quarterly',
        RecurrenceFrequency.quarterly,
        DateTime.utc(2026, 7, 20),
        1,
      ),
      ('yearly', RecurrenceFrequency.yearly, DateTime.utc(2025, 10, 15), 1),
    ]) {
      test('a $label plan projects $charges charges', () {
        final plan = _plan(
          1,
          amount: '-10',
          frequency: frequency,
          anchor: anchor,
        );
        final ledger = _world(plans: [plan]);

        expect(_flow(ledger).end.balance, _d('${-10 * charges}'));
      });
    }

    test('an end date inside the window stops the plan, inclusive', () {
      final ledger = _world(
        plans: [
          _plan(
            1,
            amount: '-10',
            frequency: RecurrenceFrequency.weekly,
            anchor: _day(0),
            endDate: _day(14),
          ),
        ],
      );

      expect(_flow(ledger).end.balance, _d('-30'));
    });
  });

  group('cursor and skips', () {
    test('a future cursor suppresses earlier dates', () {
      final ledger = _world(
        plans: [
          _plan(
            1,
            amount: '-10',
            frequency: RecurrenceFrequency.weekly,
            anchor: _day(0),
            cursor: _day(12),
          ),
        ],
      );

      expect(_flow(ledger).end.balance, _d('-30'));
    });

    test('a cursor long before today does not backfill', () {
      final anchor = DateTime.utc(2026, 8, 15);
      final ledger = _world(
        plans: [_plan(1, amount: '-10', anchor: anchor, cursor: anchor)],
      );

      final flow = _flow(ledger);

      expect(flow.end.balance, _d('-10'));
      expect(flow.days.first.balance, Decimal.zero);
    });

    test('an occurrence resolved today and a binned one are skipped', () {
      final resolvedID = OccurrenceID.make(uuid(101), _day(0));
      final binnedID = OccurrenceID.make(uuid(102), _day(5));
      final ledger = _world(
        entries: [_booked('-50', _today, id: resolvedID)],
        binned: [_booked('-70', _day(5), id: binnedID)],
        plans: [
          _plan(1, amount: '-50', anchor: _day(0)),
          _plan(2, amount: '-70', anchor: _day(5)),
        ],
      );

      final flow = _flow(ledger);

      expect(flow.days.first.balance, _d('-50'));
      expect(flow.end.balance, _d('-50'));
    });

    test('a blocked plan projects nothing', () {
      final ledger = _world(
        plans: [
          _plan(
            1,
            amount: '100',
            source: _dbs,
            destination: _archived,
            anchor: _day(3),
          ),
        ],
      );

      expect(_flow(ledger).end.balance, Decimal.zero);
    });
  });

  group('lowest', () {
    test('a mid-window low wins and ties pick the earliest day', () {
      final ledger = _world(
        entries: [_opening()],
        plans: [
          _plan(1, amount: '-100', anchor: _day(7)),
          _plan(2, amount: '100', anchor: _day(9)),
        ],
      );

      final flow = _flow(ledger);

      expect(flow.lowest, CashFlowPoint(date: _day(7), balance: _d('900')));
      expect(_on(flow, _day(8)), _d('900'));
    });

    test('flat balances give the first day', () {
      final flow = _flow(_world(entries: [_opening()]));

      expect(flow.lowest.date, _today);
    });
  });

  group('value types', () {
    test('equal flows are equal, differing ones are not', () {
      final ledger = _world(
        entries: [_opening()],
        plans: [_plan(1, amount: '-10', anchor: _day(2))],
      );

      final a = _flow(ledger);
      final b = _flow(ledger);
      final other = _flow(_world(entries: [_opening()]));
      final shorter = PlansCashFlow(
        days: a.days.take(2).toList(),
        end: a.end,
        lowest: a.lowest,
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(other));
      expect(a, isNot(shorter));
      expect(a, isNot('flow'));
      expect(a.days.first, isNot(a.days.last));
      expect(a.days.first, isNot(1));
    });

    test('days are unmodifiable and toString names the parts', () {
      final flow = _flow(_world());

      expect(() => flow.days.add(flow.end), throwsUnsupportedError);
      expect(flow.toString(), startsWith('PlansCashFlow(days: 31'));
      expect(flow.end.toString(), startsWith('CashFlowPoint(date: '));
      expect(flow.end.hashCode, flow.end.hashCode);
    });

    test('a local non-midnight date normalizes to its UTC day', () {
      final point = CashFlowPoint(
        date: DateTime(2026, 10, 3, 15, 30),
        balance: _d('1'),
      );

      expect(point.date, DateTime.utc(2026, 10, 3));
    });
  });
}
