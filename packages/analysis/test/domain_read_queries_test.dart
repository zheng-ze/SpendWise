import 'package:analysis/queries/net_worth_series_query.dart';
import 'package:analysis/queries/plans_cash_flow_query.dart';
import 'package:analysis/queries/safe_to_spend_query.dart';
import 'package:analysis/queries/subscriptions_query.dart';
import 'package:analysis/read_models/net_worth_series_computation.dart';
import 'package:analysis/read_models/plans_cash_flow_computation.dart';
import 'package:analysis/read_models/safe_to_spend_computation.dart';
import 'package:analysis/read_models/subscriptions_computation.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _today = DateTime.utc(2027, 5, 15);
final _anchor = DateTime.utc(2027, 1, 10);

LedgerState _state() {
  return LedgerState()
    ..addAccount(Account(id: testId(1), name: 'Cash', type: AccountType.cash))
    ..addEntry(testEntry(id: testId(2), sourceID: testId(1), date: _anchor))
    ..addPlan(
      RecurringPlan(
        template: EntryTemplate(
          amount: Decimal.parse('-9.99'),
          name: 'plan',
          sourceID: testId(1),
        ),
        frequency: RecurrenceFrequency.monthly,
        anchor: _anchor,
        lastResolvedDate: _anchor,
      ),
    );
}

void main() {
  group('queries over the domain reads', () {
    test('net worth series equals the domain series', () {
      final state = _state();

      final result = evaluate(
        const NetWorthSeriesQuery(),
        state,
        today: _today,
      );

      expect(result, netWorthSeries(ledger: state, today: _today));
    });

    test('safe to spend equals the domain calculation', () {
      final state = _state();

      final result = evaluate(const SafeToSpendQuery(), state, today: _today);

      expect(result, safeToSpend(ledger: state, today: _today));
    });

    test('plans cash flow equals the domain projection', () {
      final state = _state();

      final result = evaluate(const PlansCashFlowQuery(), state, today: _today);

      expect(result, plansCashFlow(ledger: state, today: _today));
    });

    test('subscriptions equal the domain summary', () {
      final state = _state();

      final result = evaluate(const SubscriptionsQuery(), state, today: _today);

      expect(result, subscriptions(ledger: state, today: _today));
    });
  });
}
