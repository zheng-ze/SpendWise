import 'package:analysis/analysis_query.dart';
import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:analysis/queries/safe_to_spend_query.dart';
import 'package:analysis/queries/subscriptions_query.dart';
import 'package:analysis/queries/weeks_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

const _upperID = 'ABCDEF01-0000-4000-8000-00000000000A';
const _otherID = 'ABCDEF01-0000-4000-8000-00000000000B';

final _today = DateTime.utc(2027, 5, 15);
final _april = DateRange(DateTime.utc(2027, 4), DateTime.utc(2027, 5));

void main() {
  group('query equality', () {
    test('equal parameters are equal after normalization', () {
      final canonical = PeriodQuery(
        window: _april,
        sourceIDs: {_upperID.toLowerCase(), _otherID.toLowerCase()},
      );
      final raw = PeriodQuery(
        window: DateRange(DateTime.utc(2027, 4, 1, 13), DateTime.utc(2027, 5)),
        sourceIDs: {_otherID, _upperID, _upperID.toLowerCase()},
      );

      expect(raw, canonical);
      expect(raw.hashCode, canonical.hashCode);
    });

    test('a difference in any parameter makes queries unequal', () {
      final base = RegisterDaysQuery(
        window: _april,
        sourceIDs: const {_upperID},
      );

      expect(
        RegisterDaysQuery(window: _april, sourceIDs: const {_otherID}),
        isNot(base),
      );
      expect(RegisterDaysQuery(window: _april), isNot(base));
      expect(
        RegisterDaysQuery(
          window: _april,
          sourceIDs: const {_upperID},
          kind: EntryKind.expense,
        ),
        isNot(base),
      );
      expect(
        RegisterDaysQuery(
          window: DateRange(_april.start, _today),
          sourceIDs: const {_upperID},
        ),
        isNot(base),
      );
    });

    test('no scope and an empty scope are different queries', () {
      expect(
        PeriodQuery(window: _april),
        isNot(PeriodQuery(window: _april, sourceIDs: const {})),
      );
    });

    test('parameterless queries equal only their own type', () {
      expect(const SafeToSpendQuery(), const SafeToSpendQuery());
      expect(
        const SafeToSpendQuery().hashCode,
        const SafeToSpendQuery().hashCode,
      );
      expect(const SafeToSpendQuery(), isNot(const SubscriptionsQuery()));
    });

    test('different query types with the same parameters are unequal', () {
      expect(PeriodQuery(window: _april), isNot(WeeksQuery(window: _april)));
    });
  });

  group('query evaluation', () {
    test('a ledger-only query evaluates from a ledger view alone', () {
      final result = RegisterDaysQuery(window: _april).evaluate(LedgerState());

      expect(result, isEmpty);
    });

    test('a dated query takes today as a plain value', () {
      final result = RecentQuery().evaluate(LedgerState(), _today);

      expect(result, isEmpty);
    });

    test('an items query takes a ledger view, items, today and rules', () {
      final input = ItemsInput(
        ledger: LedgerState(),
        items: const [],
        today: _today,
        rules: InsightRules.defaults,
      );

      expect(PeriodQuery(window: _april).evaluate(input).window, _april);
    });
  });
}
