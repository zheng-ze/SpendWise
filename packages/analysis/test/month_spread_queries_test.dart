import 'package:analysis/analysis_failure.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/month_spread_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/month_spread.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _flaggedID = '99999999-9999-9999-9999-999999999999';

final _today = DateTime.utc(2027, 5, 15);
final _endMonth = DateTime.utc(2027, 5, 1);

LedgerState _populate() {
  final state = standardBook()
    ..addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
  void entry(
    String id,
    String amount,
    DateTime date, {
    String? categoryID,
    String sourceID = checkingID,
    String? destinationID,
    bool includeInAnalysis = true,
  }) {
    state.addEntry(
      Entry(
        id: id,
        amount: Decimal.parse(amount),
        name: 'entry',
        sourceID: sourceID,
        destinationID: destinationID,
        categoryID: categoryID,
        date: date,
        includeInAnalysis: includeInAnalysis,
      ),
    );
  }

  entry(
    entryIDFor(1),
    '-4.00',
    DateTime.utc(2026, 12, 15),
    categoryID: foodID,
    includeInAnalysis: false,
  );
  entry(entryIDFor(2), '-10.00', DateTime.utc(2027, 1, 5), categoryID: foodID);
  entry(entryIDFor(3), '40.00', DateTime.utc(2027, 1, 31), categoryID: payID);
  entry(entryIDFor(4), '-5.00', DateTime.utc(2027, 2, 1), categoryID: foodID);
  entry(entryIDFor(5), '-7.00', DateTime.utc(2027, 4, 1), categoryID: foodID);
  entry(
    entryIDFor(6),
    '-999.00',
    DateTime.utc(2027, 4, 3),
    categoryID: foodID,
    includeInAnalysis: false,
  );
  entry(entryIDFor(7), '-6.00', DateTime.utc(2027, 4, 5), categoryID: hiddenID);
  entry(
    entryIDFor(8),
    '22.00',
    DateTime.utc(2027, 4, 7),
    destinationID: savingsID,
  );
  entry(
    entryIDFor(9),
    '40.00',
    DateTime.utc(2027, 4, 8),
    destinationID: _flaggedID,
  );
  entry(
    entryIDFor(10),
    '15.00',
    DateTime.utc(2027, 4, 9),
    sourceID: _flaggedID,
    destinationID: checkingID,
  );
  entry(entryIDFor(11), '-3.00', DateTime.utc(2027, 5, 2), categoryID: foodID);
  entry(entryIDFor(12), '-9.00', DateTime.utc(2027, 5, 20), categoryID: foodID);
  entry(entryIDFor(13), '50.00', DateTime.utc(2027, 5, 10), categoryID: payID);
  state.setOpeningBalance(
    Decimal.parse('100'),
    checkingID,
    date: DateTime.utc(2027, 3, 1),
  );
  return state;
}

MonthSpread _spread(
  LedgerState state,
  CategoryKind kind, {
  DateTime? endMonth,
  DateTime? today,
}) {
  final query = MonthSpreadQuery(endMonth: endMonth ?? _endMonth, kind: kind);
  return evaluate(query, state, today: today ?? _today);
}

MonthSlot _slot(MonthSpread spread, int year, int month) {
  return spread.slots.singleWhere(
    (slot) => slot.month == DateTime.utc(year, month, 1),
  );
}

void main() {
  test('spreadsCoverTwelveMonthsWithCommittedTotals', () {
    final state = _populate();
    final expense = _spread(state, CategoryKind.expense);
    final income = _spread(state, CategoryKind.income);

    for (final spread in [expense, income]) {
      expect(spread.currentMonth, _endMonth);
      expect(spread.earliestSpreadEndMonth, _endMonth);
      expect(spread.slots, hasLength(12));
      for (var i = 0; i < 12; i++) {
        final want = DateTime.utc(2026, 6 + i, 1);
        expect(spread.slots[i].month, want);
        expect(spread.slots[i].window, monthWindow(want));
      }
    }
    expect(expense.endMonth, _endMonth);
    expect(expense.kind, CategoryKind.expense);
    expect(income.kind, CategoryKind.income);
    final table = <List<Object>>[
      [2026, 6, '0', 0, '0', 0],
      [2026, 7, '0', 0, '0', 0],
      [2026, 8, '0', 0, '0', 0],
      [2026, 9, '0', 0, '0', 0],
      [2026, 10, '0', 0, '0', 0],
      [2026, 11, '0', 0, '0', 0],
      [2026, 12, '0', 0, '0', 0],
      [2027, 1, '10.00', 1, '40.00', 1],
      [2027, 2, '5.00', 1, '0', 0],
      [2027, 3, '0', 0, '0', 0],
      [2027, 4, '47.00', 2, '15.00', 1],
      [2027, 5, '12.00', 2, '50.00', 1],
    ];
    for (final row in table) {
      final expenseSlot = _slot(expense, row[0] as int, row[1] as int);
      expect(expenseSlot.total, Decimal.parse(row[2] as String));
      expect(expenseSlot.itemCount, row[3]);
      final incomeSlot = _slot(income, row[0] as int, row[1] as int);
      expect(incomeSlot.total, Decimal.parse(row[4] as String));
      expect(incomeSlot.itemCount, row[5]);
    }
  });

  test('emptyMonthsAreZeroForBothKinds', () {
    final june = DateTime.utc(2027, 6, 1);
    final spread = _spread(
      LedgerState(),
      CategoryKind.expense,
      endMonth: june,
      today: DateTime.utc(2027, 6, 15),
    );

    final current = spread.slots.last;
    expect(current.month, june);
    expect(current.total, Decimal.zero);
    expect(current.itemCount, 0);
  });

  test('currentSlotMatchesPeriodQueryForBothKinds', () {
    final state = _populate();
    final may = DateRange(_endMonth, DateTime.utc(2027, 6, 1));

    final period = evaluate(PeriodQuery(window: may), state, today: _today);
    final expense = _spread(state, CategoryKind.expense);
    final income = _spread(state, CategoryKind.income);

    expect(_slot(expense, 2027, 5).total, Decimal.parse('12.00'));
    expect(_slot(expense, 2027, 5).total, period.spent);
    expect(_slot(income, 2027, 5).total, period.income);
  });

  test('outOfRecordEndsStayEmptyAndFutureEndsFail', () {
    final state = _populate();

    final historical = _spread(
      state,
      CategoryKind.expense,
      endMonth: DateTime.utc(2026, 6, 1),
    );
    for (final slot in historical.slots) {
      expect(slot.total, Decimal.zero);
      expect(slot.itemCount, 0);
    }
    expect(historical.earliestSpreadEndMonth, _endMonth);

    final futureOnly = monthSpread(
      items: const [],
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2027, 7, 1),
      today: _today,
    );
    for (final slot in futureOnly.slots) {
      expect(slot.total, Decimal.zero);
      expect(slot.itemCount, 0);
    }
    expect(futureOnly.earliestSpreadEndMonth, _endMonth);

    expect(
      () => _spread(
        state,
        CategoryKind.expense,
        endMonth: DateTime.utc(2027, 6, 1),
      ),
      throwsA(isA<InvalidAnalysisInput>()),
    );
  });

  test('navigationAnchorsPagesAtTheCurrentMonth', () {
    final older = monthSpread(
      items: const [],
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2025, 6, 1),
      today: _today,
    );
    expect(older.earliestSpreadEndMonth, DateTime.utc(2026, 5, 1));
    expect(
      monthSpread(
        items: const [],
        endMonth: _endMonth,
        kind: CategoryKind.expense,
        firstRecordMonth: null,
        today: _today,
      ).earliestSpreadEndMonth,
      _endMonth,
    );
  });

  test('spreadEqualityIsListAwareAndSlotsAreImmutable', () {
    MonthSpread build() => monthSpread(
      items: analysisItems(_populate()),
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2026, 12, 1),
      today: _today,
    );
    final first = build();
    final second = build();
    expect(identical(first.slots, second.slots), isFalse);
    expect(second, first);
    expect(second.hashCode, first.hashCode);

    final changed = monthSpread(
      items: analysisItems(
        _populate(),
      ).where((item) => item.date != DateTime.utc(2027, 2, 1)),
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2026, 12, 1),
      today: _today,
    );
    expect(changed == first, isFalse);
    expect(() => first.slots.add(first.slots.first), throwsUnsupportedError);
  });

  test('newEntryRaisesTheCurrentSlot', () {
    final state = _populate();
    state.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: checkingID,
        categoryID: foodID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );

    final updated = _spread(state, CategoryKind.expense);

    expect(_slot(updated, 2027, 5).total, Decimal.parse('14.00'));
  });

  test('spreadIgnoresTimeOfDayInEndMonth', () {
    final state = _populate();
    final exact = _spread(state, CategoryKind.expense);

    final spread = _spread(
      state,
      CategoryKind.expense,
      endMonth: DateTime.utc(2027, 5, 20, 14, 45),
    );

    expect(spread, exact);
  });

  test(
    'deletingTheEarliestEntryKeepsTheSpreadAnchoredAndTheMonthPreRecord',
    () {
      final state = _populate();
      state.deleteEntry(entryIDFor(1));

      final accepted = _spread(state, CategoryKind.expense);
      final month = evaluate(
        MonthCompletenessQuery(month: DateTime.utc(2026, 12, 15)),
        state,
        today: _today,
      );

      expect(accepted.earliestSpreadEndMonth, _endMonth);
      expect(_slot(accepted, 2026, 12).total, Decimal.zero);
      expect(_slot(accepted, 2026, 12).itemCount, 0);
      expect(month.state, PeriodCompleteness.preRecord);
    },
  );

  test('dayChangeMovesTheCurrentMonth', () {
    final state = _populate();

    final spread = _spread(
      state,
      CategoryKind.expense,
      today: DateTime.utc(2027, 6, 1),
    );
    expect(spread.currentMonth, DateTime.utc(2027, 6, 1));
    expect(_slot(spread, 2027, 5).total, Decimal.parse('12.00'));
    expect(_slot(spread, 2027, 5).itemCount, 2);

    final june = _spread(
      state,
      CategoryKind.income,
      endMonth: DateTime.utc(2027, 6, 1),
      today: DateTime.utc(2027, 6, 1),
    );
    expect(_slot(june, 2027, 6).total, Decimal.zero);
    expect(_slot(june, 2027, 6).itemCount, 0);
  });

  test('queriesCompareByNormalizedMonthAndKind', () {
    final first = MonthSpreadQuery(
      endMonth: DateTime.utc(2027, 5, 20, 14, 45),
      kind: CategoryKind.expense,
    );
    final same = MonthSpreadQuery(
      endMonth: _endMonth,
      kind: CategoryKind.expense,
    );
    final other = MonthSpreadQuery(
      endMonth: _endMonth,
      kind: CategoryKind.income,
    );

    expect(first, same);
    expect(first.hashCode, same.hashCode);
    expect(first, isNot(other));
  });

  test('the whole window runs from the first slot to the last', () {
    final first = DateRange(DateTime.utc(2026, 6, 1), DateTime.utc(2026, 7, 1));
    final last = DateRange(DateTime.utc(2027, 5, 1), DateTime.utc(2027, 6, 1));
    MonthSlot slot(DateRange window) => MonthSlot(
      month: window.start,
      window: window,
      total: Decimal.zero,
      itemCount: 0,
    );
    final spread = MonthSpread(
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      currentMonth: _endMonth,
      earliestSpreadEndMonth: _endMonth,
      slots: [slot(first), slot(last)],
    );

    expect(spread.wholeWindow, DateRange(first.start, last.end));
  });

  test('a spread without slots has an empty whole window', () {
    final spread = MonthSpread(
      endMonth: _endMonth,
      kind: CategoryKind.expense,
      currentMonth: _endMonth,
      earliestSpreadEndMonth: _endMonth,
      slots: const [],
    );

    expect(spread.wholeWindow, DateRange(_endMonth, _endMonth));
  });
}
