import 'package:analysis/queries/net_worth_series_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';
import 'support/x_deposit_state.dart';

void main() {
  test('valueEqualsDomainNetWorthSeriesForTheSameLedger', () {
    final state = depositState();

    final result = evaluate(
      const NetWorthSeriesQuery(),
      state,
      today: depositToday,
    );

    expect(result, netWorthSeries(ledger: state, today: depositToday));
  });

  test('aNewDepositRaisesTheLatestPoint', () {
    final state = depositState();
    final before = evaluate(
      const NetWorthSeriesQuery(),
      state,
      today: depositToday,
    );

    addDeposit(
      state,
      2,
      sourceID: testId(1),
      date: DateTime.utc(2027, 5, 1),
      amount: '25.00',
    );
    final after = evaluate(
      const NetWorthSeriesQuery(),
      state,
      today: depositToday,
    );

    final lastBefore = before.points.last.value;
    final lastAfter = after.points.last.value;
    expect(lastAfter - lastBefore, Decimal.parse('25.00'));
  });

  test('aNewTodayEvaluatesTheSeriesAtThatDay', () {
    final state = depositState();

    final result = evaluate(
      const NetWorthSeriesQuery(),
      state,
      today: depositTomorrow,
    );

    expect(result, netWorthSeries(ledger: state, today: depositTomorrow));
  });
}
