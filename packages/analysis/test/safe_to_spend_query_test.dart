import 'package:analysis/queries/safe_to_spend_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';
import 'support/x_deposit_state.dart';

void main() {
  test('valueEqualsDomainSafeToSpendForTheSameLedger', () {
    final state = depositState();

    final result = evaluate(
      const SafeToSpendQuery(),
      state,
      today: depositToday,
    );

    expect(result, safeToSpend(ledger: state, today: depositToday));
  });

  test('aNewDepositChangesTheSpendableBalance', () {
    final state = depositState();
    final before = evaluate(
      const SafeToSpendQuery(),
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
      const SafeToSpendQuery(),
      state,
      today: depositToday,
    );

    expect(
      after.spendableBalance - before.spendableBalance,
      Decimal.parse('25.00'),
    );
  });

  test('aNewTodayMovesTheWindowStart', () {
    final result = evaluate(
      const SafeToSpendQuery(),
      depositState(),
      today: depositTomorrow,
    );

    expect(result.window.start, depositTomorrow);
  });
}
