import 'package:analysis/queries/plans_cash_flow_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';
import 'support/x_deposit_state.dart';

void main() {
  test('valueEqualsDomainPlansCashFlowForTheSameLedger', () {
    final state = depositState();

    final result = evaluate(
      const PlansCashFlowQuery(),
      state,
      today: depositToday,
    );

    expect(result, plansCashFlow(ledger: state, today: depositToday));
  });

  test('aNewDepositChangesTheFirstDayBalance', () {
    final state = depositState();
    final before = evaluate(
      const PlansCashFlowQuery(),
      state,
      today: depositToday,
    );

    addDeposit(
      state,
      2,
      sourceID: testId(2),
      date: DateTime.utc(2027, 1, 1),
      amount: '25.00',
    );
    final after = evaluate(
      const PlansCashFlowQuery(),
      state,
      today: depositToday,
    );

    expect(
      after.days.first.balance - before.days.first.balance,
      Decimal.parse('25.00'),
    );
  });

  test('aNewTodayMovesTheFirstDay', () {
    final result = evaluate(
      const PlansCashFlowQuery(),
      depositState(),
      today: depositTomorrow,
    );

    expect(result.days.first.date, depositTomorrow);
  });
}
