import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';

final _today = DateTime.utc(2026, 10, 3);

Decimal _d(String value) => Decimal.parse(value);

String _idNamed(LedgerState state, String name) =>
    state.moneySources.values.firstWhere((s) => s.name == name).id;

LedgerState _seededWithGym() {
  final state = LedgerState();
  buildSeed(state, today: _today);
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
}
