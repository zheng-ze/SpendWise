import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/queries/period_query.dart';
import 'package:spendwise/ledger/analysis/queries/recent_query.dart';
import 'package:spendwise/ledger/analysis/queries/register_days_query.dart';
import 'package:spendwise/ledger/analysis/queries/weeks_query.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import '../support/ledger_fixtures.dart';

const _upperID = 'ABCDEF01-0000-4000-8000-00000000000A';
const _otherID = 'ABCDEF01-0000-4000-8000-00000000000B';

final _today = DateTime.utc(2027, 5, 15);
final _april = DateRange(DateTime.utc(2027, 4), DateTime.utc(2027, 5));

AnalysisQueries _queries() {
  final cache = AnalysisCache(runner: syncComputeRunner);
  final queries = AnalysisQueries(
    ledger: Ledger(),
    cache: cache,
    today: _today,
  );
  addTearDown(() {
    queries.dispose();
    cache.dispose();
  });
  return queries;
}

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
      final base = RegisterDaysQuery(window: _april, sourceIDs: {_upperID});

      expect(
        RegisterDaysQuery(window: _april, sourceIDs: {_otherID}),
        isNot(base),
      );
      expect(RegisterDaysQuery(window: _april), isNot(base));
      expect(
        RegisterDaysQuery(
          window: _april,
          sourceIDs: {_upperID},
          kind: EntryKind.expense,
        ),
        isNot(base),
      );
      expect(
        RegisterDaysQuery(
          window: DateRange(_april.start, _today),
          sourceIDs: {_upperID},
        ),
        isNot(base),
      );
    });

    test('no scope and an empty scope are different queries', () {
      expect(
        PeriodQuery(window: _april),
        isNot(PeriodQuery(window: _april, sourceIDs: {})),
      );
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

  group('read', () {
    test('equal queries share one result at a revision', () {
      final queries = _queries();

      final first = queries.read(RecentQuery(limit: 2));

      expect(queries.read(RecentQuery(limit: 2)), same(first));
      expect(queries.read(RecentQuery(limit: 3)), isNot(same(first)));
    });

    test('a ledger revision change invalidates the result', () {
      final ledger = Ledger();
      final cache = AnalysisCache(runner: syncComputeRunner);
      final queries = AnalysisQueries(
        ledger: ledger,
        cache: cache,
        today: _today,
      );
      addTearDown(() {
        queries.dispose();
        cache.dispose();
      });
      final before = queries.read(RegisterDaysQuery(window: _april));

      ledger.commands.addAccount(testAccount());

      final after = queries.read(RegisterDaysQuery(window: _april));
      expect(after, isNot(same(before)));
      expect(after.sourceRevision, ledger.revision);
    });

    test('a day change invalidates only reads that depend on today', () {
      final queries = _queries();
      final dated = queries.read(RecentQuery());
      final ledgerOnly = queries.read(RegisterDaysQuery(window: _april));

      queries.setToday(_today.add(const Duration(days: 1)));

      expect(queries.read(RecentQuery()), isNot(same(dated)));
      expect(queries.read(RegisterDaysQuery(window: _april)), same(ledgerOnly));
    });
  });
}
