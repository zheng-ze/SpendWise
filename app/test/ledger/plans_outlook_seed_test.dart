import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis/summaries/upcoming.dart';

final _today = DateTime.utc(2026, 10, 3);

Decimal _d(String value) => Decimal.parse(value);

String _idNamed(LedgerState state, String name) =>
    state.moneySources.values.firstWhere((s) => s.name == name).id;

LedgerState _seeded() {
  final state = LedgerState();
  buildSeed(state, today: _today);
  return state;
}

LedgerState _seededWithGym() {
  final state = _seeded();
  state.addPlan(
    RecurringPlan(
      template: EntryTemplate(
        amount: _d('-98.00'),
        name: 'Gym membership',
        sourceID: _idNamed(state, 'DBS Checking'),
      ),
      frequency: RecurrenceFrequency.monthly,
      anchor: DateTime.utc(2026, 11),
      lastResolvedDate: DateTime.utc(2026, 10, 31),
    ),
  );
  return state;
}

Decimal _balanceOn(PlansCashFlow flow, DateTime date) =>
    flow.days.singleWhere((point) => point.date == date).balance;

List<DateTime> _chargeDates(Subscriptions result) => [
  for (final charge in result.nextCharges) charge.date,
];

void main() {
  test('seededPlansCashFlowMatchesTheTicketFrame', () {
    final state = _seededWithGym();
    final spendable = {
      _idNamed(state, 'DBS Checking'),
      _idNamed(state, 'OCBC Savings'),
    };

    final flow = plansCashFlow(
      ledger: state,
      spendableAccountIDs: spendable,
      today: _today,
    );

    expect(flow.days.first.balance, _d('12569.00'));
    expect(_balanceOn(flow, DateTime.utc(2026, 10, 24)), _d('12569.00'));
    expect(_balanceOn(flow, DateTime.utc(2026, 10, 25)), _d('15769.00'));
    expect(_balanceOn(flow, DateTime.utc(2026, 10, 31)), _d('15769.00'));
    expect(_balanceOn(flow, DateTime.utc(2026, 11)), _d('15671.00'));
    expect(flow.end.date, DateTime.utc(2026, 11, 2));
    expect(flow.end.balance, _d('15671.00'));
    expect(flow.lowest.date, _today);
    expect(flow.lowest.balance, _d('12569.00'));
  });

  test('aCardSourcedSeedPlanDoesNotMoveTheLine', () {
    final state = _seededWithGym();
    final spendable = {
      _idNamed(state, 'DBS Checking'),
      _idNamed(state, 'OCBC Savings'),
    };

    final flow = plansCashFlow(
      ledger: state,
      spendableAccountIDs: spendable,
      today: _today,
    );

    expect(
      _balanceOn(flow, DateTime.utc(2026, 10, 20)),
      _balanceOn(flow, DateTime.utc(2026, 10, 19)),
    );
  });

  test('seededSubscriptionsMatchTheTicketFrame', () {
    final state = _seededWithGym();

    final result = subscriptions(ledger: state, today: _today);

    expect(
      [for (final plan in result.plans) plan.name],
      ['Netflix', 'Gym membership'],
    );
    expect(
      [for (final plan in result.plans) plan.monthlyAmount],
      [_d('19.98'), _d('98.00')],
    );
    expect(result.monthlyTotal, _d('117.98'));
    expect(result.planCount, 2);
    expect(
      [for (final charge in result.nextCharges) charge.name],
      ['Netflix', 'Gym membership'],
    );
    expect(_chargeDates(result), [
      DateTime.utc(2026, 10, 20),
      DateTime.utc(2026, 11),
    ]);
  });

  test('seededNextChargesAgreeWithComingUp', () {
    final state = _seeded();
    final window = DateRange(_today, DateTime.utc(2026, 11, 3));

    final result = subscriptions(ledger: state, today: _today);
    final upcoming = upcomingPlanOccurrences(
      ledger: state,
      today: _today,
      window: window,
    );
    final comingUpDates = {
      for (final occurrence in upcoming)
        if (occurrence.projected.entry.name == 'Netflix') occurrence.date,
    };
    final chargesInWindow = {
      for (final charge in result.nextCharges)
        if (window.contains(charge.date)) charge.date,
    };

    expect(_chargeDates(result), [
      DateTime.utc(2026, 10, 20),
      DateTime.utc(2026, 11, 20),
    ]);
    expect(comingUpDates, {DateTime.utc(2026, 10, 20)});
    expect(chargesInWindow, comingUpDates);
  });

  test('seededSafeToSpendMatchesTheTicketFrame', () {
    final state = _seeded();
    final spendable = {
      _idNamed(state, 'DBS Checking'),
      _idNamed(state, 'OCBC Savings'),
    };

    final result = safeToSpend(
      ledger: state,
      spendableAccountIDs: spendable,
      today: _today,
    );

    expect(result.spendableBalance, _d('12569.00'));
    expect(result.cardsOwed, _d('358.50'));
    expect(result.plannedOutflows, _d('19.98'));
    expect(result.amount, _d('12190.52'));
    expect(result.incomeAnchor, DateTime.utc(2026, 10, 25));
    expect(result.window, DateRange(_today, DateTime.utc(2026, 10, 25)));
  });

  test('seededIncomeAnchorAgreesWithComingUpAndTheCashFlowStep', () {
    final state = _seeded();
    final spendable = {
      _idNamed(state, 'DBS Checking'),
      _idNamed(state, 'OCBC Savings'),
    };
    final window = DateRange(_today, DateTime.utc(2026, 11, 3));

    final result = safeToSpend(
      ledger: state,
      spendableAccountIDs: spendable,
      today: _today,
    );
    final flow = plansCashFlow(
      ledger: state,
      spendableAccountIDs: spendable,
      today: _today,
    );
    final upcoming = upcomingPlanOccurrences(
      ledger: state,
      today: _today,
      window: window,
    );
    final salaryDates = {
      for (final occurrence in upcoming)
        if (occurrence.projected.entry.amount > Decimal.zero) occurrence.date,
    };
    final stepDay = flow.days
        .firstWhere((point) => point.balance == _d('15769.00'))
        .date;

    expect(salaryDates, {result.incomeAnchor});
    expect(stepDay, result.incomeAnchor);
  });
}
