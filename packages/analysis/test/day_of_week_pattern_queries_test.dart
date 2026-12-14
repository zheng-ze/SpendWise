import 'package:analysis/queries/day_of_week_pattern_query.dart';
import 'package:analysis/summaries/day_of_week_pattern.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _today = DateTime.utc(2027, 5, 15);
final _nextDay = DateTime.utc(2027, 5, 16);
final _endMonth = DateTime.utc(2027, 5, 1);
final _futureMonth = DateTime.utc(2027, 9, 1);
final _checkingID = testId(100);
final _foodID = testId(102);

const int _monthsBeforeEnd = 11;

int _entryCounter = 0;

void _addExpense(LedgerState state, String amount, DateTime date) {
  state.addEntry(
    testEntry(
      id: testId(1000 + _entryCounter++),
      amount: Decimal.parse(amount),
      sourceID: _checkingID,
      categoryID: _foodID,
      date: date,
    ),
  );
}

LedgerState _populated() {
  final state = LedgerState();
  state.addAccount(
    testAccount(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(testCategory(id: _foodID, name: 'Food'));
  _addExpense(state, '-40.00', DateTime.utc(2027, 4, 9));
  _addExpense(state, '-25.00', DateTime.utc(2027, 5, 3));
  return state;
}

DateRange _twelveMonths(DateTime endMonth) {
  final anchor = monthWindow(endMonth).start;
  return DateRange(
    DateTime.utc(anchor.year, anchor.month - _monthsBeforeEnd),
    monthWindow(anchor).end,
  );
}

DayOfWeekPattern _expected(
  LedgerState state,
  DateTime endMonth,
  DateTime today,
) {
  return dayOfWeekPattern(
    items: Accounting.analysisItems(state),
    ledger: state,
    window: _twelveMonths(endMonth),
    today: today,
  );
}

void main() {
  test('twoDatesInTheSameMonthAreEqualQueries', () {
    final query = DayOfWeekPatternQuery(endMonth: _endMonth);

    expect(DayOfWeekPatternQuery(endMonth: DateTime.utc(2027, 5, 23)), query);
    expect(
      evaluate(query, _populated(), today: _today).window,
      _twelveMonths(_endMonth),
    );
  });

  test('theValueEqualsThePureCalculationOverTheTwelveMonthWindow', () {
    final state = _populated();

    final value = evaluate(
      DayOfWeekPatternQuery(endMonth: _endMonth),
      state,
      today: _today,
    );

    expect(value, _expected(state, _endMonth, _today));
    expect(value.highestWeekday, isNotNull);
  });

  test('aFutureEndpointIsAccepted', () {
    final state = _populated();

    final value = evaluate(
      DayOfWeekPatternQuery(endMonth: _futureMonth),
      state,
      today: _today,
    );

    expect(value.window.end, DateTime.utc(2027, 10, 1));
    expect(value, _expected(state, _futureMonth, _today));
  });

  test('aDayChangeReEvaluatesTheRead', () {
    final state = _populated();

    final after = evaluate(
      DayOfWeekPatternQuery(endMonth: _endMonth),
      state,
      today: _nextDay,
    );

    expect(after, _expected(state, _endMonth, _nextDay));
  });
}
