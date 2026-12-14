import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/insights/insight_rules.dart';
import 'package:spendwise/ledger/analysis/queries/category_movers_query.dart';
import 'package:spendwise/ledger/analysis/queries/matched_day_insights_query.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

final _today = DateTime.utc(2027, 5, 15);
final _checkingID = testId(100);
final _categoryIDs = [testId(101), testId(102), testId(103)];

final _baselineDates = [
  DateTime.utc(2027, 2, 2),
  DateTime.utc(2027, 2, 3),
  DateTime.utc(2027, 3, 2),
  DateTime.utc(2027, 3, 3),
  DateTime.utc(2027, 4, 2),
];

int _entryCounter = 0;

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

void _expense(Ledger ledger, String categoryID, String amount, DateTime date) {
  ledger.commands.addEntry(
    Entry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse('-$amount'),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

void _addCategories(Ledger ledger) {
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  for (final id in _categoryIDs) {
    ledger.commands.addCategory(
      TransactionCategory(
        id: id,
        name: 'Category $id',
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
  }
}

void _addBaseline(Ledger ledger, String categoryID) {
  for (final date in _baselineDates) {
    _expense(ledger, categoryID, '30.00', date);
  }
}

void _populateThreeMovers(Ledger ledger) {
  _addCategories(ledger);
  final observed = ['400.00', '260.00', '20.00'];
  for (var i = 0; i < _categoryIDs.length; i++) {
    _addBaseline(ledger, _categoryIDs[i]);
    _expense(ledger, _categoryIDs[i], observed[i], DateTime.utc(2027, 5, 4));
  }
}

({Ledger ledger, ManualRunner runner, AnalysisQueries queries}) _setup({
  InsightRules? rules,
}) {
  final ledger = Ledger();
  final runner = ManualRunner();
  final cache = AnalysisCache(runner: runner.call);
  final queries = AnalysisQueries(
    ledger: ledger,
    cache: cache,
    today: _today,
    rules: rules,
  );
  addTearDown(() async {
    queries.dispose();
    cache.dispose();
  });
  return (ledger: ledger, runner: runner, queries: queries);
}

void main() {
  test(
    'returnsEveryQualifyingCategoryWhileInsightsKeepsTheCappedPrefix',
    () async {
      final setup = _setup();
      _populateThreeMovers(setup.ledger);
      await settle(setup.runner, setup.ledger);

      final movers = setup.queries.read(const CategoryMoversQuery()).value;
      final insights = setup.queries
          .read(const MatchedDayInsightsQuery())
          .value;

      final cap = InsightRules.defaults.maximumCategoryChanges;
      expect(movers?.state, InsightState.available);
      expect(movers?.changes.length, greaterThan(cap));
      expect(insights?.changes, movers?.changes.take(cap).toList());
      expect(
        movers?.changes.map((change) => change.difference < Decimal.zero),
        contains(true),
      );
      expect(
        movers?.changes.map((change) => change.difference < Decimal.zero),
        contains(false),
      );
    },
  );

  test('aPendingRevisionHasNoValueUntilItemsCatchUp', () async {
    final setup = _setup();
    _populateThreeMovers(setup.ledger);

    final pending = setup.queries.read(const CategoryMoversQuery());
    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, isNull);

    await settle(setup.runner, setup.ledger);
    final settled = setup.queries.read(const CategoryMoversQuery());
    expect(settled.state, AnalysisQueryState.ready);
    expect(settled.value, isNotNull);
  });

  test('aPendingRevisionKeepsThePriorValue', () async {
    final setup = _setup();
    _populateThreeMovers(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final before = setup.queries.read(const CategoryMoversQuery()).value;

    _expense(
      setup.ledger,
      _categoryIDs.first,
      '1.00',
      DateTime.utc(2027, 5, 5),
    );
    final pending = setup.queries.read(const CategoryMoversQuery());

    expect(pending.state, AnalysisQueryState.loading);
    expect(pending.value, before);
  });

  test('sameKeyReadsReuseTheMemoisedResult', () async {
    final setup = _setup();
    _populateThreeMovers(setup.ledger);
    await settle(setup.runner, setup.ledger);

    final first = setup.queries.read(const CategoryMoversQuery());

    expect(
      identical(setup.queries.read(const CategoryMoversQuery()), first),
      isTrue,
    );
  });

  test('aFailingRuleFailsOnlyItsKeyAndRetryRecovers', () async {
    final rules = _ThrowingRules();
    final setup = _setup(rules: rules);
    _populateThreeMovers(setup.ledger);
    await settle(setup.runner, setup.ledger);
    final success = setup.queries.read(const CategoryMoversQuery());
    expect(success.state, AnalysisQueryState.ready);

    rules.throwing = true;
    _expense(
      setup.ledger,
      _categoryIDs.first,
      '1.00',
      DateTime.utc(2027, 5, 5),
    );
    await settle(setup.runner, setup.ledger);
    final failed = setup.queries.read(const CategoryMoversQuery());
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, success.value);
    final callsAfterFailure = rules.calls;
    expect(
      setup.queries.read(const CategoryMoversQuery()).state,
      AnalysisQueryState.failed,
    );
    expect(rules.calls, callsAfterFailure);

    rules.throwing = false;
    await setup.queries.retry();
    expect(
      setup.queries.read(const CategoryMoversQuery()).state,
      AnalysisQueryState.ready,
    );
  });

  test('anInjectedRulesInstanceDecidesWhichCategoriesQualify', () async {
    final strict = _setup(rules: InsightRules(minimumExpenseCount: 6));
    _populateThreeMovers(strict.ledger);
    await settle(strict.runner, strict.ledger);

    final value = strict.queries.read(const CategoryMoversQuery()).value;

    expect(value?.state, InsightState.available);
    expect(value?.changes, isEmpty);
  });

  test('aShortBaselineNeedsHistory', () async {
    final setup = _setup();
    _addCategories(setup.ledger);
    _expense(
      setup.ledger,
      _categoryIDs.first,
      '50.00',
      DateTime.utc(2027, 5, 4),
    );
    await settle(setup.runner, setup.ledger);

    final value = setup.queries.read(const CategoryMoversQuery()).value;

    expect(value?.state, InsightState.historyNeeded);
    expect(value?.changes, isEmpty);
  });
}
