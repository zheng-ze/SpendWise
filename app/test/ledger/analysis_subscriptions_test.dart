import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/queries/subscriptions_query.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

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

({AnalysisQueries queries, Ledger ledger}) _setup() {
  final setup = setupAnalysis(today: _may15);
  setup.ledger.commands.addAccount(
    Account(id: testId(1), name: 'Cash', type: AccountType.cash),
  );
  setup.ledger.commands.addPlan(_subscription(1, '-9.99'));
  return (queries: setup.queries, ledger: setup.ledger);
}

void main() {
  test('valueEqualsDomainSubscriptionsForTheSameLedger', () {
    final setup = _setup();

    final result = setup.queries.read(const SubscriptionsQuery());

    final expected = subscriptions(ledger: setup.ledger.state, today: _may15);
    expect(result.value, expected);
    expect(result.value!.planCount, 1);
  });

  test('sameRevisionReturnsTheMemoizedValue', () {
    final setup = _setup();
    final first = setup.queries.read(const SubscriptionsQuery());

    final second = setup.queries.read(const SubscriptionsQuery());

    expect(identical(second, first), isTrue);
  });

  test('newLedgerRevisionRecomputes', () {
    final setup = _setup();
    final before = setup.queries.read(const SubscriptionsQuery());

    setup.ledger.commands.addPlan(_subscription(2, '-5.00'));
    final after = setup.queries.read(const SubscriptionsQuery());

    expect(identical(after, before), isFalse);
    expect(after.value!.planCount, 2);
  });
}
