import 'package:analysis/queries/fixed_vs_flexible_query.dart';
import 'package:analysis/summaries/fixed_vs_flexible.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _today = DateTime.utc(2027, 5, 15);
final _nextDay = DateTime.utc(2027, 5, 16);
final _endMonth = DateTime.utc(2027, 5, 1);
final _planAnchor = DateTime.utc(2027, 4, 16);
final _futureMonth = DateTime.utc(2027, 9, 1);
final _checkingID = testId(100);
final _foodID = testId(102);
final _planID = testId(103);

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

void _addMonthlyPlan(LedgerState state) {
  final template = EntryTemplate(
    amount: Decimal.parse('-20'),
    name: 'plan',
    categoryID: _foodID,
    sourceID: _checkingID,
    includeInAnalysis: true,
  );
  state.addPlan(
    RecurringPlan(
      id: _planID,
      template: template,
      frequency: RecurrenceFrequency.monthly,
      anchor: _planAnchor,
      lastResolvedDate: _planAnchor.subtract(const Duration(days: 1)),
    ),
  );
  state.resolvePlans(_nextDay);
}

LedgerState _populated() {
  final state = LedgerState();
  state.addAccount(
    testAccount(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(testCategory(id: _foodID, name: 'Food'));
  _addExpense(state, '-40.00', DateTime.utc(2027, 4, 9));
  _addExpense(state, '-25.00', DateTime.utc(2027, 5, 3));
  _addMonthlyPlan(state);
  return state;
}

FixedVsFlexible _expected(
  LedgerState state,
  DateTime endMonth,
  DateTime today,
) {
  return fixedVsFlexible(
    items: Accounting.analysisItems(state),
    state: state,
    endMonth: endMonth,
    today: today,
  );
}

void main() {
  test('twoDatesInTheSameMonthAreEqualQueries', () {
    final query = FixedVsFlexibleQuery(endMonth: _endMonth);

    expect(FixedVsFlexibleQuery(endMonth: DateTime.utc(2027, 5, 23)), query);
    expect(evaluate(query, _populated(), today: _today).endMonth, _endMonth);
  });

  test('aFutureEndpointIsAccepted', () {
    final state = _populated();

    final value = evaluate(
      FixedVsFlexibleQuery(endMonth: _futureMonth),
      state,
      today: _today,
    );

    expect(value.endMonth, _futureMonth);
    expect(value, _expected(state, _futureMonth, _today));
  });

  test('theValueEqualsThePureCalculationOnTheSameItemsAndState', () {
    final state = _populated();

    final value = evaluate(
      FixedVsFlexibleQuery(endMonth: _endMonth),
      state,
      today: _today,
    );

    expect(value, _expected(state, _endMonth, _today));
    expect(value.total, greaterThan(Decimal.zero));
    expect(value.plannedRecurring, greaterThan(Decimal.zero));
  });

  test('aDayChangeReEvaluatesTheRead', () {
    final state = _populated();
    final query = FixedVsFlexibleQuery(endMonth: _endMonth);

    final after = evaluate(query, state, today: _nextDay);

    expect(after, _expected(state, _endMonth, _nextDay));
  });
}
