import 'package:analysis/read_models/subscriptions_computation.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ui/common/pickers/recurrence_picker.dart';
import 'package:spendwise/ui/format/date_format.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/overview/overview_subscriptions_mapping.dart';

const _checkingID = 'a0000000-0000-4000-8000-00000000000b';
const _cardID = 'a0000000-0000-4000-8000-00000000000c';
const _planOneID = 'c0000000-0000-4000-8000-000000000001';
const _planTwoID = 'c0000000-0000-4000-8000-000000000002';
const _oneDay = Duration(days: 1);

final _today = DateTime.utc(2026, 10, 3);
final _firstCharge = DateTime.utc(2026, 10, 8);
final _secondCharge = DateTime.utc(2026, 10, 20);

RecurringPlan _plan(
  String id,
  String name,
  String amount,
  String sourceID,
  RecurrenceFrequency frequency,
  DateTime anchor,
) {
  return RecurringPlan(
    id: id,
    template: EntryTemplate(
      amount: Decimal.parse(amount),
      name: name,
      sourceID: sourceID,
    ),
    frequency: frequency,
    anchor: anchor,
    lastResolvedDate: anchor.subtract(_oneDay),
  );
}

LedgerView _ledger(List<RecurringPlan> plans) {
  return LedgerState(
    moneySources: {
      _checkingID: MoneySource.account(
        Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
      ),
      _cardID: MoneySource.account(
        Account(id: _cardID, name: 'Amex Card', type: AccountType.card),
      ),
    },
    plans: {for (final plan in plans) plan.id: plan},
  );
}

OverviewSubscriptions _map(LedgerView ledger) {
  final domain = subscriptions(ledger: ledger, today: _today);
  return overviewSubscriptions(domain, ledger);
}

OverviewSubscriptionsAvailable _available(LedgerView ledger) {
  return _map(ledger) as OverviewSubscriptionsAvailable;
}

LedgerView _twoPlanLedger() => _ledger([
  _plan(
    _planOneID,
    'Netflix',
    '-15.99',
    _cardID,
    RecurrenceFrequency.monthly,
    _firstCharge,
  ),
  _plan(
    _planTwoID,
    'Gym',
    '-40',
    _checkingID,
    RecurrenceFrequency.yearly,
    _secondCharge,
  ),
]);

void main() {
  group('overviewSubscriptions', () {
    test('maps a ledger without plans to the empty state', () {
      expect(_map(_ledger([])), const OverviewSubscriptionsEmpty());
    });

    test('formats the monthly total from the domain value', () {
      final ledger = _twoPlanLedger();
      final domain = subscriptions(ledger: ledger, today: _today);

      expect(_available(ledger).monthlyTotal, formatMoney(domain.monthlyTotal));
    });

    test('labels one plan in the singular', () {
      final ledger = _ledger([
        _plan(
          _planOneID,
          'Netflix',
          '-15.99',
          _cardID,
          RecurrenceFrequency.monthly,
          _firstCharge,
        ),
      ]);

      expect(_available(ledger).planCountLabel, '1 plan');
    });

    test('labels several plans in the plural', () {
      expect(_available(_twoPlanLedger()).planCountLabel, '2 plans');
    });

    test('builds one row per next charge in domain order', () {
      final ledger = _twoPlanLedger();
      final domain = subscriptions(ledger: ledger, today: _today);
      final rows = _available(ledger).rows;

      expect(rows, hasLength(domain.nextCharges.length));
      for (var i = 0; i < rows.length; i++) {
        final charge = domain.nextCharges[i];
        expect(rows[i].title, charge.name);
        expect(rows[i].day, '${charge.date.day}');
        expect(rows[i].month, formatMonthShort(charge.date));
      }
    });

    test('shows each charge as a negative expense amount', () {
      final ledger = _twoPlanLedger();
      final domain = subscriptions(ledger: ledger, today: _today);
      final rows = _available(ledger).rows;

      for (var i = 0; i < rows.length; i++) {
        expect(rows[i].amount, -domain.nextCharges[i].amount);
        expect(rows[i].amount! < Decimal.zero, isTrue);
        expect(rows[i].amountKind, AmountKind.expense);
      }
    });

    test('captions a row with the frequency and the account name', () {
      final rows = _available(_twoPlanLedger()).rows;

      expect(
        rows[0].caption,
        '${addFrequencyLabels[RecurrenceFrequency.monthly]} / Amex Card',
      );
      expect(
        rows[1].caption,
        '${addFrequencyLabels[RecurrenceFrequency.yearly]} / Checking',
      );
    });

    test('repeats a plan whose two next charges are both listed', () {
      final ledger = _ledger([
        _plan(
          _planOneID,
          'Netflix',
          '-15.99',
          _cardID,
          RecurrenceFrequency.weekly,
          _firstCharge,
        ),
      ]);
      final rows = _available(ledger).rows;

      expect(rows.map((row) => row.title), ['Netflix', 'Netflix']);
    });

    test('skips a charge whose plan is not in the ledger', () {
      final ledger = _twoPlanLedger();
      final domain = subscriptions(ledger: ledger, today: _today);

      final mapped = overviewSubscriptions(domain, _ledger([]));

      expect((mapped as OverviewSubscriptionsAvailable).rows, isEmpty);
    });
  });
}
