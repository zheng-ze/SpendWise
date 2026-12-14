import 'package:analysis/budgets/budget_detail.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/budget_detail_query.dart';
import 'package:analysis/queries/budgets_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _today = DateTime.utc(2026, 10, 3);

Decimal dec(String value) => Decimal.parse(value);

LedgerState _state() {
  final state = LedgerState();
  state.addAccount(
    testAccount(id: testId(2), name: 'Checking', type: AccountType.checking),
  );
  state.addCategory(
    testCategory(
      id: testId(1),
      name: 'Dining',
      colorHex: '#FF9500',
      symbol: 'restaurant',
    ),
  );
  return state;
}

String _addDiningBudget(LedgerState state) {
  state.addBudget(testId(1), dec('350'));
  return state.budgets.values.single.id;
}

void main() {
  test('BudgetsQuery reads the category budget limit', () {
    final state = _state();
    _addDiningBudget(state);

    final overview = evaluate(
      BudgetsQuery(month: _today),
      state,
      today: _today,
    );

    expect(overview.categoryBudgets.single.limit, dec('350'));
  });

  test('equivalent month inputs are equal queries', () {
    expect(
      BudgetsQuery(month: DateTime.utc(2026, 10, 1)),
      BudgetsQuery(month: DateTime.utc(2026, 10, 28)),
    );
  });

  test('BudgetDetailQuery normalises the id and dates', () {
    final state = _state();
    final id = _addDiningBudget(state);
    final lower = BudgetDetailQuery(
      budgetID: id,
      displayedYear: DateTime.utc(2026, 3, 9),
      selectedMonth: DateTime.utc(2026, 10, 1),
    );
    final upper = BudgetDetailQuery(
      budgetID: id.toUpperCase(),
      displayedYear: DateTime.utc(2026),
      selectedMonth: DateTime.utc(2026, 10, 20),
    );

    expect(id, isNot(id.toUpperCase()));
    expect(lower, upper);
    expect(evaluate(lower, state, today: _today).slots.length, 12);
  });

  test('budget detail slots total the spend of their own month', () {
    final state = _state();
    final id = _addDiningBudget(state);
    state.addEntry(
      testEntry(
        amount: dec('-30'),
        name: 'Lunch',
        sourceID: testId(2),
        categoryID: testId(1),
        date: DateTime.utc(2026, 10, 2),
      ),
    );

    final result = evaluate(
      BudgetDetailQuery(
        budgetID: id,
        displayedYear: DateTime.utc(2026),
        selectedMonth: DateTime.utc(2026, 10),
      ),
      state,
      today: _today,
    );

    expect(result.slots[9].spend, dec('30'));
    expect(result.slots[9].recordCount, 1);
    expect(result.slots[8].spend, Decimal.zero);
    expect(result.slots[8].recordCount, 0);
  });

  test('a missing budget reads with no summary', () {
    final result = evaluate(
      BudgetDetailQuery(
        budgetID: testId(99),
        displayedYear: DateTime.utc(2026),
        selectedMonth: DateTime.utc(2026, 10),
      ),
      _state(),
      today: _today,
    );

    expect(result.summary, isNull);
    expect(result.slots, isEmpty);
  });

  test('a ledger change recomputes the overview', () {
    final state = _state();
    _addDiningBudget(state);
    final query = BudgetsQuery(month: _today);
    final before = evaluate(query, state, today: _today);

    state.addEntry(
      testEntry(
        amount: dec('-30'),
        name: 'Lunch',
        sourceID: testId(2),
        categoryID: testId(1),
        date: DateTime.utc(2026, 10, 2),
      ),
    );
    final after = evaluate(query, state, today: _today);

    expect(before.allSpending.spent, Decimal.zero);
    expect(after.allSpending.spent, dec('30'));
  });

  test('budget detail values compare their money and slot state', () {
    final month = YearMonth(2026, 10);
    final slot = BudgetMonthSlot(
      month: month,
      spend: dec('12'),
      recordCount: 1,
      completeness: PeriodCompleteness.complete,
    );
    final sameSlot = BudgetMonthSlot(
      month: month,
      spend: dec('12'),
      recordCount: 1,
      completeness: PeriodCompleteness.complete,
    );
    final summary = BudgetDetailSummary(
      categoryID: testId(1),
      spent: dec('12'),
      limit: dec('30'),
    );
    final detail = BudgetDetail(
      budgetID: testId(2),
      displayedYear: 2026,
      selectedMonth: month,
      summary: summary,
      slots: [slot],
    );
    final equalDetail = BudgetDetail(
      budgetID: testId(2),
      displayedYear: 2026,
      selectedMonth: month,
      summary: summary,
      slots: [sameSlot],
    );

    expect(slot, sameSlot);
    expect(slot.hashCode, sameSlot.hashCode);
    expect(summary.remaining, dec('18'));
    expect(detail, equalDetail);
    expect(detail.hashCode, equalDetail.hashCode);
    expect(detail.slots, hasLength(1));
  });
}
