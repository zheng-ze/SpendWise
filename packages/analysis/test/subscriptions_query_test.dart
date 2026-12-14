import 'package:analysis/queries/subscriptions_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _may15 = DateTime.utc(2027, 5, 15);
final _anchor = DateTime.utc(2027, 1, 10);

RecurringPlan _subscription(int n, String amount) => RecurringPlan(
  template: EntryTemplate(
    amount: Decimal.parse(amount),
    name: 'plan $n',
    sourceID: testId(1),
  ),
  frequency: RecurrenceFrequency.monthly,
  anchor: _anchor,
  lastResolvedDate: _anchor,
);

LedgerState _state() {
  return LedgerState()
    ..addAccount(Account(id: testId(1), name: 'Cash', type: AccountType.cash))
    ..addPlan(_subscription(1, '-9.99'));
}

void main() {
  test('valueEqualsDomainSubscriptionsForTheSameLedger', () {
    final state = _state();

    final result = evaluate(const SubscriptionsQuery(), state, today: _may15);

    expect(result, subscriptions(ledger: state, today: _may15));
    expect(result.planCount, 1);
  });

  test('anAddedPlanRaisesThePlanCount', () {
    final state = _state()..addPlan(_subscription(2, '-5.00'));

    final result = evaluate(const SubscriptionsQuery(), state, today: _may15);

    expect(result.planCount, 2);
  });
}
