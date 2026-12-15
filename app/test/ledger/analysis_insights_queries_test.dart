import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/queries/compared_with_usual_query.dart';
import 'package:analysis/queries/matched_day_insights_query.dart';
import 'package:analysis/queries/week_so_far_query.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:test_support/test_support.dart';

import 'analysis_test_support.dart';

final _seedToday = DateTime.utc(2026, 10, 3);

class _ThrowingRules extends InsightRules {
  bool throwing = false;

  int calls = 0;

  @override
  bool qualifies(
    Decimal observedTotal,
    Decimal baselineTotal,
    int baselineExpenseCount,
  ) {
    calls++;
    if (throwing) throw StateError('rules failed');
    return super.qualifies(observedTotal, baselineTotal, baselineExpenseCount);
  }
}

final _checkingID = testId(100);
final _foodID = testId(101);
final _queriesToday = DateTime.utc(2027, 5, 15);

int _entryCounter = 0;

void _expense(Ledger ledger, String amount, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse('-$amount'),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: _foodID,
      date: date,
    ),
  );
}

void _populateHistory(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  for (final date in [
    DateTime.utc(2027, 1, 2),
    DateTime.utc(2027, 2, 2),
    DateTime.utc(2027, 2, 3),
    DateTime.utc(2027, 3, 2),
    DateTime.utc(2027, 3, 3),
    DateTime.utc(2027, 4, 2),
    DateTime.utc(2027, 4, 20),
    DateTime.utc(2027, 4, 21),
    DateTime.utc(2027, 4, 27),
    DateTime.utc(2027, 5, 4),
    DateTime.utc(2027, 5, 5),
  ]) {
    _expense(ledger, '30.00', date);
  }
  _expense(ledger, '200.00', DateTime.utc(2027, 5, 11));
}

void main() {
  test('theSeedAtItsPinnedDayNeedsHistoryForBothReads', () async {
    final state = LedgerState();
    buildSeed(state, today: _seedToday);
    final ledger = Ledger(state: state);
    final cache = AnalysisCache(runner: (s) async => analysisItems(s));
    final queries = AnalysisQueries(
      ledger: ledger,
      cache: cache,
      today: _seedToday,
    );
    addTearDown(() async {
      queries.dispose();
      cache.dispose();
    });
    await pumpEventQueue();

    final categories = queries.read(const MatchedDayInsightsQuery());
    final week = queries.read(const WeekSoFarQuery());

    expect(categories.state, AnalysisQueryState.ready);
    expect(categories.value?.state, InsightState.historyNeeded);
    expect(week.state, AnalysisQueryState.ready);
    expect(week.value?.state, InsightState.historyNeeded);
    expect(week.value?.baselineWindows, [
      DateRange(DateTime.utc(2026, 9, 7), DateTime.utc(2026, 9, 13)),
      DateRange(DateTime.utc(2026, 9, 14), DateTime.utc(2026, 9, 20)),
      DateRange(DateTime.utc(2026, 9, 21), DateTime.utc(2026, 9, 27)),
    ]);
    expect(week.value?.baselineExpenseCount, 2);
    expect(week.value?.qualifies, isFalse);
  });

  test('sameKeyReadsReuseResultsAndIdentitiesStayIndependent', () async {
    final setup = setupAnalysis(today: _queriesToday);
    _populateHistory(setup.ledger);
    await settle(setup.runner, setup.ledger);

    final categories = setup.queries.read(const MatchedDayInsightsQuery());
    final week = setup.queries.read(const WeekSoFarQuery());

    expect(
      identical(
        setup.queries.read(const MatchedDayInsightsQuery()),
        categories,
      ),
      isTrue,
    );
    expect(identical(setup.queries.read(const WeekSoFarQuery()), week), isTrue);
  });

  test('aPendingRevisionKeepsPriorValuesUntilItemsCatchUp', () async {
    final setup = setupAnalysis(today: _queriesToday);
    _populateHistory(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final before = setup.queries.read(const WeekSoFarQuery()).value;

    _expense(setup.ledger, '10.00', DateTime.utc(2027, 5, 12));
    final pending = setup.queries.read(const WeekSoFarQuery());
    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, before);

    await settle(setup.runner, setup.ledger);
    final after = setup.queries.read(const WeekSoFarQuery());
    expect(after.state, AnalysisQueryState.ready);
    expect(after.value?.observedTotal, Decimal.parse('210'));
  });

  test('aFailingRuleFailsOnlyItsKeyAndRetryRecovers', () async {
    final rules = _ThrowingRules();
    final ledger = Ledger();
    final runner = ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final queries = AnalysisQueries(
      ledger: ledger,
      cache: cache,
      today: _queriesToday,
      rules: rules,
    );
    addTearDown(() async {
      queries.dispose();
      cache.dispose();
    });
    _populateHistory(ledger);
    await settle(runner, ledger);
    final success = queries.read(const MatchedDayInsightsQuery());
    expect(success.state, AnalysisQueryState.ready);

    rules.throwing = true;
    _expense(ledger, '1.00', DateTime.utc(2027, 5, 12));
    await settle(runner, ledger);
    final failed = queries.read(const MatchedDayInsightsQuery());
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, success.value);
    final callsAfterFailure = rules.calls;
    expect(
      queries.read(const MatchedDayInsightsQuery()).state,
      AnalysisQueryState.failed,
    );
    expect(rules.calls, callsAfterFailure);
    expect(
      queries
          .read(
            ComparedWithUsualQuery(
              month: _queriesToday,
              kind: CategoryKind.expense,
            ),
          )
          .state,
      AnalysisQueryState.ready,
    );

    rules.throwing = false;
    await queries.retry();
    final recovered = queries.read(const MatchedDayInsightsQuery());
    expect(recovered.state, AnalysisQueryState.ready);
    expect(
      queries.read(const WeekSoFarQuery()).state,
      AnalysisQueryState.ready,
    );
  });
}
