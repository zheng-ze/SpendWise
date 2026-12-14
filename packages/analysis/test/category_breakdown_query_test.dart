import 'package:analysis/breakdowns/category_breakdown.dart';
import 'package:analysis/breakdowns/scoped_trend.dart';
import 'package:analysis/queries/category_breakdown_query.dart';
import 'package:analysis/queries/month_spread_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/year_spread_query.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _flaggedID = '99999999-9999-9999-9999-999999999999';
const _mainID = '33333333-3333-3333-3333-333333333333';
const _childID = '44444444-4444-4444-4444-444444444444';
const _childlessID = '55555555-5555-5555-5555-555555555555';
const _payID = '66666666-6666-6666-6666-666666666666';
const _hiddenID = '77777777-7777-7777-7777-777777777777';
const _excludedParentID = '88888888-8888-8888-8888-888888888888';
const _excludedChildID = '99999999-9999-9999-9999-999999999992';
const _syntheticID = 'transfer-expense:savings';

const _mayExpenseTotal = '85.00';
const _mayIncomeTotal = '50.00';
const _juneExpenseTotal = '99.00';
const _year2026ExpenseTotal = '7.00';
const _year2027ExpenseTotal = '189.00';
const _futureDecemberTotal = '7.00';

final _may = DateTime.utc(2027, 5, 1);
final _june = DateTime.utc(2027, 6, 1);
final _mayWindow = DateRange(_may, _june);

LedgerState _populated() {
  final state = LedgerState()
    ..addAccount(testAccount(id: _checkingID, type: AccountType.checking))
    ..addAccount(testAccount(id: _savingsID, name: 'Savings'))
    ..addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
  final categories = [
    testCategory(id: _mainID, name: 'Main'),
    testCategory(id: _childID, name: 'Child', parentID: _mainID),
    testCategory(id: _childlessID, name: 'Childless'),
    testCategory(id: _payID, name: 'Pay', kind: CategoryKind.income),
    testCategory(id: _hiddenID, name: 'Hidden', includeInAnalysis: false),
    testCategory(
      id: _excludedParentID,
      name: 'Excluded parent',
      includeInAnalysis: false,
    ),
    testCategory(
      id: _excludedChildID,
      name: 'Excluded child',
      parentID: _excludedParentID,
    ),
  ];
  categories.forEach(state.addCategory);

  var count = 0;
  void entry(
    String amount,
    DateTime date, {
    String? categoryID,
    String? destinationID,
    bool includeInAnalysis = true,
  }) {
    count++;
    state.addEntry(
      testEntry(
        id: 'e0000000-0000-0000-0000-${count.toString().padLeft(12, '0')}',
        amount: Decimal.parse(amount),
        sourceID: _checkingID,
        destinationID: destinationID,
        categoryID: categoryID,
        date: date,
        includeInAnalysis: includeInAnalysis,
      ),
    );
  }

  entry('-10.00', DateTime.utc(2027, 5, 1), categoryID: _childID);
  entry('-20.00', DateTime.utc(2027, 5, 31), categoryID: _mainID);
  entry('-15.00', DateTime.utc(2027, 5, 12), categoryID: _childlessID);
  entry('50.00', DateTime.utc(2027, 5, 10), categoryID: _payID);
  entry(
    '-999.00',
    DateTime.utc(2027, 5, 5),
    categoryID: _childID,
    includeInAnalysis: false,
  );
  entry('-6.00', DateTime.utc(2027, 5, 6), categoryID: _hiddenID);
  entry('-8.00', DateTime.utc(2027, 5, 7), categoryID: _excludedChildID);
  entry('22.00', DateTime.utc(2027, 5, 8), destinationID: _savingsID);
  entry('40.00', DateTime.utc(2027, 5, 9), destinationID: _flaggedID);
  entry('-99.00', DateTime.utc(2027, 6, 1), categoryID: _childID);
  entry('-3.00', DateTime.utc(2026, 1, 1), categoryID: _childlessID);
  entry('-4.00', DateTime.utc(2026, 12, 31), categoryID: _childlessID);
  entry('-5.00', DateTime.utc(2027, 1, 1), categoryID: _childlessID);
  entry('-7.00', DateTime.utc(2028, 12, 15), categoryID: _childID);
  return state;
}

Decimal _rowsTotal(PeriodBreakdown breakdown) =>
    breakdown.rows.fold(Decimal.zero, (sum, row) => sum + row.amount);

PeriodBreakdown _breakdown(
  LedgerState state, {
  required DateTime period,
  AnalysisPeriodMode mode = AnalysisPeriodMode.month,
  CategoryKind kind = CategoryKind.expense,
  BreakdownLevel level = BreakdownLevel.categories,
}) {
  return evaluate(
    CategoryBreakdownQuery(
      period: period,
      mode: mode,
      kind: kind,
      level: level,
    ),
    state,
  );
}

DateRange _yearWindow(int year) =>
    DateRange(DateTime.utc(year, 1, 1), DateTime.utc(year + 1, 1, 1));

void main() {
  test('mayBreakdownMatchesPeriodAndMonthSlotAtBothLevels', () {
    final state = _populated();
    final period = evaluate(PeriodQuery(window: _mayWindow), state);
    expect(period.spent, Decimal.parse(_mayExpenseTotal));
    expect(period.income, Decimal.parse(_mayIncomeTotal));

    for (final kind in CategoryKind.values) {
      final spread = evaluate(
        MonthSpreadQuery(endMonth: _may, kind: kind),
        state,
      );
      final slot = spread.slots.singleWhere(
        (candidate) => candidate.month == _may,
      );
      final want = kind == CategoryKind.expense ? period.spent : period.income;
      expect(slot.total, want);
      for (final level in BreakdownLevel.values) {
        final breakdown = _breakdown(
          state,
          period: _may,
          kind: kind,
          level: level,
        );
        expect(breakdown.window, monthWindow(_may));
        expect(_rowsTotal(breakdown), want);
        expect(_rowsTotal(breakdown), slot.total);
      }
    }

    final expense = _breakdown(state, period: _may);
    expect(expense.total, Decimal.parse(_mayExpenseTotal));
    expect(expense.rows.map((row) => row.bucketID), [
      _syntheticID,
      _mainID,
      _childlessID,
    ]);
    expect(expense.rows.map((row) => row.amount), [
      Decimal.parse('40.00'),
      Decimal.parse('30.00'),
      Decimal.parse('15.00'),
    ]);
    expect(
      expense.rows.fold(Decimal.zero, (sum, row) => sum + row.sharePercent),
      Decimal.parse('100.0'),
    );

    final leaves = _breakdown(
      state,
      period: _may,
      level: BreakdownLevel.subcategories,
    );
    expect(leaves.total, Decimal.parse(_mayExpenseTotal));
    expect(leaves.rows.map((row) => (row.bucketID, row.isDirect, row.amount)), [
      (_syntheticID, false, Decimal.parse('40.00')),
      (_mainID, true, Decimal.parse('20.00')),
      (_childlessID, false, Decimal.parse('15.00')),
      (_childID, false, Decimal.parse('10.00')),
    ]);

    final income = _breakdown(
      state,
      period: _may,
      kind: CategoryKind.income,
      level: BreakdownLevel.subcategories,
    );
    expect(income.total, Decimal.parse(_mayIncomeTotal));
    expect(income.rows, [
      BreakdownRow(
        bucketID: _payID,
        mainBucketID: _payID,
        isDirect: false,
        amount: Decimal.parse(_mayIncomeTotal),
        sharePercent: Decimal.parse('100.0'),
      ),
    ]);
  });

  test('yearBreakdownCoversCalendarYearAndCountsFutureDecember', () {
    final state = _populated();
    final spread = evaluate(
      YearSpreadQuery(endYear: 2027, kind: CategoryKind.expense),
      state,
    );

    for (final year in [2026, 2027]) {
      final period = evaluate(PeriodQuery(window: _yearWindow(year)), state);
      final slot = spread.slots.singleWhere(
        (candidate) => candidate.year == year,
      );
      expect(slot.total, period.spent);
      for (final level in BreakdownLevel.values) {
        final breakdown = _breakdown(
          state,
          period: DateTime.utc(year, 6, 15),
          mode: AnalysisPeriodMode.year,
          level: level,
        );
        expect(breakdown.window, _yearWindow(year));
        expect(_rowsTotal(breakdown), period.spent);
        expect(_rowsTotal(breakdown), slot.total);
      }
    }
    expect(
      _breakdown(
        state,
        period: DateTime.utc(2026, 6, 15),
        mode: AnalysisPeriodMode.year,
      ).total,
      Decimal.parse(_year2026ExpenseTotal),
    );
    expect(
      _breakdown(
        state,
        period: DateTime.utc(2027, 6, 15),
        mode: AnalysisPeriodMode.year,
      ).total,
      Decimal.parse(_year2027ExpenseTotal),
    );

    final futureYear = _breakdown(
      state,
      period: DateTime.utc(2028, 7, 4),
      mode: AnalysisPeriodMode.year,
    );
    expect(futureYear.total, Decimal.parse(_futureDecemberTotal));
    expect(futureYear.window, _yearWindow(2028));
    expect(futureYear.rows.map((row) => row.bucketID), [_mainID]);

    expect(
      () => evaluate(
        YearSpreadQuery(endYear: 2028, kind: CategoryKind.expense),
        state,
      ),
      throwsArgumentError,
    );
  });

  test('periodInputsNormaliseToTheSameQuery', () {
    final state = _populated();
    CategoryBreakdownQuery month(DateTime period) => CategoryBreakdownQuery(
      period: period,
      mode: AnalysisPeriodMode.month,
      kind: CategoryKind.expense,
      level: BreakdownLevel.categories,
    );
    CategoryBreakdownQuery year(DateTime period) => CategoryBreakdownQuery(
      period: period,
      mode: AnalysisPeriodMode.year,
      kind: CategoryKind.expense,
      level: BreakdownLevel.categories,
    );

    expect(evaluate(month(_may), state).window, monthWindow(_may));
    expect(month(DateTime.utc(2027, 5, 20, 14, 45)), month(_may));
    expect(month(DateTime(2027, 5, 20, 14, 45)), month(_may));
    expect(
      year(DateTime(2027, 12, 31, 23, 59)),
      year(DateTime.utc(2027, 1, 1)),
    );
  });

  test('modeAloneSeparatesJanuaryReadsWithSharedWindowStart', () {
    final state = _populated();
    final january = DateTime.utc(2027, 1, 15);
    CategoryBreakdownQuery query(AnalysisPeriodMode mode) =>
        CategoryBreakdownQuery(
          period: january,
          mode: mode,
          kind: CategoryKind.expense,
          level: BreakdownLevel.categories,
        );

    final monthRead = evaluate(query(AnalysisPeriodMode.month), state);
    final yearRead = evaluate(query(AnalysisPeriodMode.year), state);

    expect(
      monthRead.window,
      DateRange(DateTime.utc(2027, 1, 1), DateTime.utc(2027, 2, 1)),
    );
    expect(
      yearRead.window,
      DateRange(DateTime.utc(2027, 1, 1), DateTime.utc(2028, 1, 1)),
    );
    expect(monthRead.window.start, yearRead.window.start);
    expect(monthRead.total, Decimal.parse('5.00'));
    expect(yearRead.total, Decimal.parse(_year2027ExpenseTotal));
    expect(
      query(AnalysisPeriodMode.month),
      isNot(query(AnalysisPeriodMode.year)),
    );
  });

  test('periodInputsUseNamedCalendarDayAcrossBoundaries', () {
    final state = _populated();
    PeriodBreakdown read(DateTime period, AnalysisPeriodMode mode) =>
        _breakdown(state, period: period, mode: mode);
    CategoryBreakdownQuery query(DateTime period, AnalysisPeriodMode mode) =>
        CategoryBreakdownQuery(
          period: period,
          mode: mode,
          kind: CategoryKind.expense,
          level: BreakdownLevel.categories,
        );

    final januaryWall = DateTime(2026, 1, 1, 0, 30);
    final decemberWall = DateTime(2025, 12, 31, 23, 30);
    const month = AnalysisPeriodMode.month;
    const year = AnalysisPeriodMode.year;

    final januaryMonth = read(januaryWall, month);
    expect(
      januaryMonth.window,
      DateRange(DateTime.utc(2026, 1, 1), DateTime.utc(2026, 2, 1)),
    );
    expect(januaryMonth.total, Decimal.parse('3.00'));
    expect(query(DateTime.utc(2026, 1, 15), month), query(januaryWall, month));

    final januaryYear = read(januaryWall, year);
    expect(
      januaryYear.window,
      DateRange(DateTime.utc(2026, 1, 1), DateTime.utc(2027, 1, 1)),
    );
    expect(januaryYear.total, Decimal.parse(_year2026ExpenseTotal));
    expect(query(DateTime.utc(2026, 6, 15), year), query(januaryWall, year));

    final decemberMonth = read(decemberWall, month);
    expect(
      decemberMonth.window,
      DateRange(DateTime.utc(2025, 12, 1), DateTime.utc(2026, 1, 1)),
    );
    expect(decemberMonth.total, Decimal.zero);
    expect(decemberMonth.rows, isEmpty);
    expect(
      query(DateTime.utc(2025, 12, 15), month),
      query(decemberWall, month),
    );

    final decemberYear = read(decemberWall, year);
    expect(
      decemberYear.window,
      DateRange(DateTime.utc(2025, 1, 1), DateTime.utc(2026, 1, 1)),
    );
    expect(decemberYear.total, Decimal.zero);
    expect(decemberYear.rows, isEmpty);
    expect(query(DateTime.utc(2025, 6, 15), year), query(decemberWall, year));
  });

  test('emptyLedgersGiveEmptyBreakdowns', () {
    final empty = LedgerState();
    for (final mode in AnalysisPeriodMode.values) {
      for (final level in BreakdownLevel.values) {
        for (final kind in CategoryKind.values) {
          final breakdown = _breakdown(
            empty,
            period: _may,
            mode: mode,
            kind: kind,
            level: level,
          );
          expect(breakdown.total, Decimal.zero);
          expect(breakdown.rows, isEmpty);
        }
      }
    }

    final expenseOnly = LedgerState()
      ..addAccount(testAccount(id: _checkingID, type: AccountType.checking))
      ..addCategory(testCategory(id: _mainID, name: 'Main'))
      ..addEntry(
        testEntry(
          id: 'f0000000-0000-0000-0000-000000000001',
          sourceID: _checkingID,
          categoryID: _mainID,
          date: _may,
        ),
      );
    for (final level in BreakdownLevel.values) {
      for (final mode in AnalysisPeriodMode.values) {
        final income = _breakdown(
          expenseOnly,
          period: _may,
          mode: mode,
          kind: CategoryKind.income,
          level: level,
        );
        expect(income.total, Decimal.zero);
        expect(income.rows, isEmpty);
      }
    }
  });

  test('gatingFixturesStayOutOfBreakdowns', () {
    final state = _populated();

    for (final level in BreakdownLevel.values) {
      final breakdown = _breakdown(state, period: _may, level: level);
      expect(breakdown.total, Decimal.parse(_mayExpenseTotal));
      final ids = breakdown.rows.map((row) => row.bucketID).toSet();
      expect(ids, isNot(contains(_hiddenID)));
      expect(ids, isNot(contains(_excludedParentID)));
      expect(ids, isNot(contains(_excludedChildID)));
    }
  });

  test('breakdownKeepsRowsDirectOnlyWhenTheMainHasSubcategories', () {
    const soloMainID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    const soloChildID = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
    final state = LedgerState()
      ..addAccount(testAccount(id: _checkingID, type: AccountType.checking))
      ..addCategory(testCategory(id: soloMainID, name: 'Solo'))
      ..addEntry(
        testEntry(
          id: 'b0000000-0000-0000-0000-000000000001',
          sourceID: _checkingID,
          categoryID: soloMainID,
          date: DateTime.utc(2027, 5, 5),
        ),
      );
    BreakdownRow single() => _breakdown(
      state,
      period: _may,
      level: BreakdownLevel.subcategories,
    ).rows.single;

    expect(single().isDirect, isFalse);

    state.addCategory(
      testCategory(id: soloChildID, name: 'Solo child', parentID: soloMainID),
    );

    expect(single().isDirect, isTrue);
    expect(
      _breakdown(
        state,
        period: _may,
        level: BreakdownLevel.subcategories,
      ).total,
      Decimal.parse('10.00'),
    );
  });

  test('editsMoveTheBreakdownTotal', () {
    final state = _populated();
    final settled = _breakdown(state, period: _may).total;
    expect(settled, Decimal.parse(_mayExpenseTotal));

    state.addEntry(
      testEntry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        sourceID: _checkingID,
        categoryID: _childID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );

    expect(_breakdown(state, period: _may).total, Decimal.parse('87.00'));
  });

  test('queryIdentitySeparatesByKindLevelModeAndPeriod', () {
    CategoryBreakdownQuery query({
      DateTime? period,
      AnalysisPeriodMode? mode,
      CategoryKind? kind,
      BreakdownLevel? level,
    }) => CategoryBreakdownQuery(
      period: period ?? _may,
      mode: mode ?? AnalysisPeriodMode.month,
      kind: kind ?? CategoryKind.expense,
      level: level ?? BreakdownLevel.categories,
    );

    final first = query();
    expect(query(), first);
    expect(query(kind: CategoryKind.income), isNot(first));
    expect(query(level: BreakdownLevel.subcategories), isNot(first));
    expect(query(mode: AnalysisPeriodMode.year), isNot(first));
    expect(query(period: _june), isNot(first));
  });

  test('spread queries compare by end period and kind', () {
    final may = MonthSpreadQuery(endMonth: _may, kind: CategoryKind.expense);
    expect(
      MonthSpreadQuery(
        endMonth: DateTime.utc(2027, 5, 20),
        kind: CategoryKind.expense,
      ),
      may,
    );
    expect(
      MonthSpreadQuery(endMonth: _may, kind: CategoryKind.income),
      isNot(may),
    );
    expect(
      MonthSpreadQuery(endMonth: _june, kind: CategoryKind.expense),
      isNot(may),
    );

    const year = YearSpreadQuery(endYear: 2027, kind: CategoryKind.expense);
    expect(
      const YearSpreadQuery(endYear: 2027, kind: CategoryKind.expense),
      year,
    );
    expect(
      const YearSpreadQuery(endYear: 2026, kind: CategoryKind.expense),
      isNot(year),
    );
    expect(
      const YearSpreadQuery(endYear: 2027, kind: CategoryKind.income),
      isNot(year),
    );
  });

  test('futurePeriodsAreReadyAndEmptyUnlessBooked', () {
    final state = _populated();

    final june = _breakdown(state, period: _june);
    expect(june.total, Decimal.parse(_juneExpenseTotal));
    expect(june.rows.map((row) => row.bucketID), [_mainID]);
    expect(
      () => evaluate(
        MonthSpreadQuery(endMonth: _june, kind: CategoryKind.expense),
        state,
      ),
      throwsArgumentError,
    );

    final july = _breakdown(
      state,
      period: DateTime.utc(2027, 7, 1),
      level: BreakdownLevel.subcategories,
    );
    expect(july.total, Decimal.zero);
    expect(july.rows, isEmpty);

    final farYear = _breakdown(
      state,
      period: DateTime.utc(2029, 3, 10),
      mode: AnalysisPeriodMode.year,
    );
    expect(farYear.total, Decimal.zero);
    expect(farYear.rows, isEmpty);
  });
}
