import 'package:analysis/insights/insight_rules.dart';
import 'package:analysis/queries/matched_day_insights_query.dart';
import 'package:analysis/queries/week_so_far_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _checkingID = testId(100);
final _foodID = testId(101);
final _queriesToday = DateTime.utc(2027, 5, 15);

int _entryCounter = 0;

void _expense(LedgerState state, String amount, DateTime date) {
  state.addEntry(
    testEntry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse('-$amount'),
      sourceID: _checkingID,
      categoryID: _foodID,
      date: date,
    ),
  );
}

LedgerState _history() {
  final state = LedgerState();
  state.addAccount(
    testAccount(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(testCategory(id: _foodID, name: 'Food'));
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
    _expense(state, '30.00', date);
  }
  _expense(state, '200.00', DateTime.utc(2027, 5, 11));
  return state;
}

void main() {
  test('categoryAndWeekReadsAreAvailableOverEnoughHistory', () {
    final state = _history();

    final categories = evaluate(
      const MatchedDayInsightsQuery(),
      state,
      today: _queriesToday,
    );
    final week = evaluate(const WeekSoFarQuery(), state, today: _queriesToday);

    expect(categories.state, InsightState.available);
    expect(week.state, InsightState.available);
    expect(categories.changes.single.observedTotal, Decimal.parse('260'));
    expect(week.qualifies, isTrue);
  });

  test('aNewExpenseChangesTheWeekRead', () {
    final state = _history();
    final before = evaluate(
      const WeekSoFarQuery(),
      state,
      today: _queriesToday,
    );

    _expense(state, '10.00', DateTime.utc(2027, 5, 12));
    final after = evaluate(const WeekSoFarQuery(), state, today: _queriesToday);

    expect(after, isNot(before));
    expect(after.observedTotal, Decimal.parse('210'));
  });

  test('advancingTodayRecomputesAcrossDayMonthAndMondayBoundaries', () {
    final state = _history();
    final saturday = evaluate(
      const WeekSoFarQuery(),
      state,
      today: _queriesToday,
    );

    final sunday = evaluate(
      const WeekSoFarQuery(),
      state,
      today: DateTime.utc(2027, 5, 16),
    );
    expect(sunday.elapsedDayCount, 7);
    expect(sunday, isNot(saturday));

    final monday = evaluate(
      const WeekSoFarQuery(),
      state,
      today: DateTime.utc(2027, 5, 17),
    );
    expect(monday.weekStart, DateTime.utc(2027, 5, 17));

    final june = evaluate(
      const MatchedDayInsightsQuery(),
      state,
      today: DateTime.utc(2027, 6, 1),
    );
    expect(june.selectedMonth, DateTime.utc(2027, 6, 1));
    expect(june.elapsedDayCount, 1);
  });
}
