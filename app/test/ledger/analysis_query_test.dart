import 'package:analysis/queries/recent_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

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
