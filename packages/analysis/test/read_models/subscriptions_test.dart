import 'package:analysis/read_models/subscriptions.dart';
import 'package:analysis/read_models/subscriptions_computation.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'package:test_support/builders.dart';

final _today = DateTime.utc(2026, 10, 3);
final _dbs = uuid(1);
final _card = uuid(2);
final _archived = uuid(3);
const _lettered = 'abcdef00-0000-4000-8000-00000000000a';

Decimal _d(String value) => Decimal.parse(value);

DateTime _day(int offset) => addDays(_today, offset);

List<MoneySource> _sources() => [
  MoneySource.account(account(_dbs, type: AccountType.checking, name: 'dbs')),
  MoneySource.account(account(_card, type: AccountType.card, name: 'card')),
  MoneySource.account(
    account(_archived, lifecycle: LifecycleState.archived, name: 'old'),
  ),
];

RecurringPlan _plan(
  int n, {
  String amount = '-10',
  String? name,
  String? id,
  String? source,
  String? destination,
  RecurrenceFrequency frequency = RecurrenceFrequency.monthly,
  DateTime? anchor,
  DateTime? cursor,
  DateTime? endDate,
}) {
  final first = anchor ?? _day(5);
  return RecurringPlan(
    id: id ?? uuid(100 + n),
    template: EntryTemplate(
      amount: _d(amount),
      name: name ?? 'plan $n',
      sourceID: source ?? _dbs,
      destinationID: destination,
    ),
    frequency: frequency,
    anchor: first,
    endDate: endDate,
    lastResolvedDate: cursor ?? subtractDays(first, 1),
  );
}

LedgerState _world({
  List<RecurringPlan> plans = const [],
  List<Entry> entries = const [],
  List<Entry> binned = const [],
}) {
  return LedgerState(
    moneySources: {for (final s in _sources()) s.id: s},
    entries: {for (final e in entries) e.id: e},
    binnedEntries: {for (final e in binned) e.id: e},
    plans: {for (final p in plans) p.id: p},
  );
}

Subscriptions _subs(LedgerState ledger) {
  return subscriptions(ledger: ledger, today: _today);
}

Entry _minted(RecurringPlan plan, DateTime date) {
  return entry(
    id: OccurrenceID.make(plan.id, date),
    amount: plan.template.amount,
    date: date,
    sourceID: plan.template.sourceID,
  );
}

Decimal _monthlyOf(String amount, RecurrenceFrequency frequency) {
  final plan = _plan(1, amount: '-$amount', frequency: frequency);
  return _subs(_world(plans: [plan])).plans.single.monthlyAmount;
}

List<DateTime> _dates(Subscriptions result) => [
  for (final charge in result.nextCharges) charge.date,
];

List<String> _names(Subscriptions result) => [
  for (final plan in result.plans) plan.name,
];

void main() {
  group('monthly amount', () {
    for (final (amount, frequency, expected) in [
      ('0.06', RecurrenceFrequency.yearly, '0.01'),
      ('99.99', RecurrenceFrequency.yearly, '8.33'),
      ('9.99', RecurrenceFrequency.biweekly, '21.65'),
      ('10.00', RecurrenceFrequency.weekly, '43.33'),
      ('30.00', RecurrenceFrequency.quarterly, '10.00'),
      ('19.98', RecurrenceFrequency.monthly, '19.98'),
    ]) {
      test('${frequency.code} $amount is $expected a month', () {
        expect(_monthlyOf(amount, frequency), _d(expected));
      });
    }

    test('the total sums the rounded per-plan values', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '-0.06', frequency: RecurrenceFrequency.yearly),
          _plan(2, amount: '-9.99', frequency: RecurrenceFrequency.biweekly),
        ],
      );

      final result = _subs(ledger);

      expect(result.monthlyTotal, _d('21.66'));
      expect(result.planCount, 2);
    });

    test('plans keep the charge magnitude, frequency and name', () {
      final plan = _plan(
        1,
        amount: '-19.98',
        name: 'Netflix',
        id: _lettered.toUpperCase(),
      );

      final listed = _subs(_world(plans: [plan])).plans.single;

      expect(_lettered.toUpperCase(), isNot(_lettered));
      expect(listed.planID, _lettered);
      expect(listed.name, 'Netflix');
      expect(listed.frequency, RecurrenceFrequency.monthly);
      expect(listed.amount, _d('19.98'));
    });
  });

  group('listing', () {
    test('a ledger without plans is empty', () {
      final result = _subs(_world());

      expect(result.plans, isEmpty);
      expect(result.nextCharges, isEmpty);
      expect(result.monthlyTotal, Decimal.zero);
      expect(result.planCount, 0);
    });

    test('income and transfer plans are excluded', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '3200', name: 'salary'),
          _plan(2, amount: '-100', name: 'move', destination: _card),
          _plan(3, amount: '-5', name: 'coffee'),
        ],
      );

      expect(_names(_subs(ledger)), ['coffee']);
    });

    test('a zero amount plan is excluded', () {
      final ledger = _world(
        plans: [
          _plan(1, amount: '0', name: 'free'),
          _plan(2, name: 'paid'),
        ],
      );

      expect(_names(_subs(ledger)), ['paid']);
    });

    test('a card-sourced plan is included', () {
      final ledger = _world(
        plans: [_plan(1, amount: '-19.98', name: 'Netflix', source: _card)],
      );

      expect(_names(_subs(ledger)), ['Netflix']);
    });

    test('an ended plan is excluded', () {
      final ledger = _world(
        plans: [
          _plan(1, anchor: _day(-40), cursor: _day(-40), endDate: _day(-1)),
        ],
      );

      expect(_subs(ledger).plans, isEmpty);
    });

    test('a blocked plan is excluded', () {
      final ledger = _world(plans: [_plan(1, source: _archived)]);

      expect(_subs(ledger).plans, isEmpty);
    });

    test('plans are ordered by next charge, name and ID', () {
      final ledger = _world(
        plans: [
          _plan(1, name: 'late', anchor: _day(9)),
          _plan(2, name: 'beta', anchor: _day(4)),
          _plan(4, name: 'alpha', anchor: _day(4)),
          _plan(3, name: 'alpha', anchor: _day(4)),
        ],
      );

      final ids = [for (final plan in _subs(ledger).plans) plan.planID];

      expect(_names(_subs(ledger)), ['alpha', 'alpha', 'beta', 'late']);
      expect(ids.sublist(0, 2), [uuid(103), uuid(104)]);
    });
  });

  group('next charges', () {
    test('a future cursor pushes the next charge later', () {
      final plan = _plan(1, anchor: _day(0), cursor: _day(12));

      final result = _subs(_world(plans: [plan]));

      expect(_dates(result), [
        DateTime.utc(2026, 11, 3),
        DateTime.utc(2026, 12, 3),
      ]);
    });

    test('an occurrence resolved today pushes the next charge later', () {
      final plan = _plan(1, anchor: _day(0));
      final ledger = _world(plans: [plan], entries: [_minted(plan, _day(0))]);

      expect(_dates(_subs(ledger)), [
        DateTime.utc(2026, 11, 3),
        DateTime.utc(2026, 12, 3),
      ]);
    });

    test('a binned occurrence is skipped', () {
      final plan = _plan(1, anchor: _day(0));
      final ledger = _world(plans: [plan], binned: [_minted(plan, _day(0))]);

      expect(_dates(_subs(ledger)).first, DateTime.utc(2026, 11, 3));
    });

    test('a weekly plan supplies both charges with the actual amount', () {
      final plan = _plan(
        1,
        amount: '-10',
        frequency: RecurrenceFrequency.weekly,
        anchor: _day(2),
      );

      final charges = _subs(_world(plans: [plan])).nextCharges;

      expect(_dates(_subs(_world(plans: [plan]))), [_day(2), _day(9)]);
      expect(charges.map((charge) => charge.amount), [_d('10'), _d('10')]);
      expect(charges.first.planID, plan.id);
    });

    test('two plans merge by date and keep the two earliest', () {
      final ledger = _world(
        plans: [
          _plan(1, name: 'a', anchor: _day(6)),
          _plan(
            2,
            name: 'b',
            frequency: RecurrenceFrequency.weekly,
            anchor: _day(1),
          ),
        ],
      );

      final result = _subs(ledger);

      expect(_dates(result), [_day(1), _day(6)]);
      expect([for (final c in result.nextCharges) c.name], ['b', 'a']);
    });

    test('ties order by date, name and plan ID', () {
      final ledger = _world(
        plans: [
          _plan(2, name: 'same', anchor: _day(3)),
          _plan(1, name: 'same', anchor: _day(3)),
          _plan(3, name: 'abc', anchor: _day(3)),
        ],
      );

      final charges = _subs(ledger).nextCharges;

      expect(charges.map((charge) => charge.planID), [uuid(103), uuid(101)]);
    });

    test('fewer than two charges are reported as they are', () {
      final plan = _plan(1, anchor: _day(3), endDate: _day(10));

      final result = _subs(_world(plans: [plan]));

      expect(_dates(result), [_day(3)]);
    });
  });

  group('value types', () {
    test('equal results are equal, differing ones are not', () {
      final plan = _plan(1, anchor: _day(3));
      final a = _subs(_world(plans: [plan]));
      final b = _subs(_world(plans: [plan]));
      final other = _subs(_world(plans: [_plan(2, anchor: _day(3))]));
      final moreCharges = Subscriptions(
        plans: a.plans,
        monthlyTotal: a.monthlyTotal,
        nextCharges: a.nextCharges.take(1).toList(),
      );

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(other));
      expect(a, isNot(moreCharges));
      expect(a, isNot('subs'));
      expect(a.plans.single, isNot(other.plans.single));
      expect(a.plans.single, isNot(1));
      expect(a.nextCharges.first, isNot(other.nextCharges.first));
      expect(a.nextCharges.first, isNot(1));
    });

    test('lists are unmodifiable and toString names the parts', () {
      final result = _subs(_world(plans: [_plan(1)]));

      expect(result.plans.clear, throwsUnsupportedError);
      expect(result.nextCharges.clear, throwsUnsupportedError);
      expect(result.toString(), startsWith('Subscriptions(plans: 1'));
      expect(result.plans.single.toString(), startsWith('SubscriptionPlan('));
      expect(
        result.nextCharges.first.toString(),
        startsWith('UpcomingCharge('),
      );
      expect(result.plans.single.hashCode, result.plans.single.hashCode);
      expect(
        result.nextCharges.first.hashCode,
        result.nextCharges.first.hashCode,
      );
    });

    test('a local non-midnight charge date normalizes to its UTC day', () {
      final charge = UpcomingCharge(
        planID: uuid(1),
        name: 'n',
        amount: _d('1'),
        date: DateTime.utc(2026, 10, 3, 15, 30),
      );

      expect(charge.date, DateTime.utc(2026, 10, 3));
    });
  });
}
