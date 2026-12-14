import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/queries/category_movers_query.dart';
import 'package:analysis/queries/matched_day_insights_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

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

void _expense(
  LedgerState state,
  String categoryID,
  String amount,
  DateTime date,
) {
  state.addEntry(
    testEntry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse('-$amount'),
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

LedgerState _stateWithCategories() {
  final state = LedgerState();
  state.addAccount(
    testAccount(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  for (final id in _categoryIDs) {
    state.addCategory(testCategory(id: id, name: 'Category $id'));
  }
  return state;
}

LedgerState _threeMovers() {
  final state = _stateWithCategories();
  final observed = ['400.00', '260.00', '20.00'];
  for (var i = 0; i < _categoryIDs.length; i++) {
    for (final date in _baselineDates) {
      _expense(state, _categoryIDs[i], '30.00', date);
    }
    _expense(state, _categoryIDs[i], observed[i], DateTime.utc(2027, 5, 4));
  }
  return state;
}

void main() {
  test('returnsEveryQualifyingCategoryWhileInsightsKeepsTheCappedPrefix', () {
    final state = _threeMovers();

    final movers = evaluate(const CategoryMoversQuery(), state, today: _today);
    final insights = evaluate(
      const MatchedDayInsightsQuery(),
      state,
      today: _today,
    );

    final cap = InsightRules.defaults.maximumCategoryChanges;
    expect(movers.state, InsightState.available);
    expect(movers.changes.length, greaterThan(cap));
    expect(insights.changes, movers.changes.take(cap).toList());
    expect(
      movers.changes.map((change) => change.difference < Decimal.zero),
      contains(true),
    );
    expect(
      movers.changes.map((change) => change.difference < Decimal.zero),
      contains(false),
    );
  });

  test('anInjectedRulesInstanceDecidesWhichCategoriesQualify', () {
    final value = evaluate(
      const CategoryMoversQuery(),
      _threeMovers(),
      today: _today,
      rules: InsightRules(minimumExpenseCount: 6),
    );

    expect(value.state, InsightState.available);
    expect(value.changes, isEmpty);
  });

  test('aShortBaselineNeedsHistory', () {
    final state = _stateWithCategories();
    _expense(state, _categoryIDs.first, '50.00', DateTime.utc(2027, 5, 4));

    final value = evaluate(const CategoryMoversQuery(), state, today: _today);

    expect(value.state, InsightState.historyNeeded);
    expect(value.changes, isEmpty);
  });
}
