import 'package:analysis/analysis_failure.dart';
import 'package:analysis/queries/first_record_month_query.dart';
import 'package:analysis/queries/year_spread_query.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/year_spread.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

const _flaggedID = '99999999-9999-9999-9999-999999999999';

const _earliestID = 'd0000000-0000-0000-0000-000000000001';

final _today = DateTime.utc(2027, 5, 15);
const _endYear = 2027;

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

  const p = 'd0000000-0000-0000-0000-';
  entry(
    '${p}000000000001',
    '-4.00',
    DateTime.utc(2024, 12, 15),
    categoryID: foodID,
    includeInAnalysis: false,
  );
  entry(
    '${p}000000000002',
    '-10.00',
    DateTime.utc(2025, 1, 10),
    categoryID: foodID,
  );
  entry(
    '${p}000000000003',
    '100.00',
    DateTime.utc(2025, 6, 1),
    categoryID: payID,
  );
  entry(
    '${p}000000000004',
    '-20.00',
    DateTime.utc(2025, 12, 31),
    categoryID: foodID,
  );
  entry(
    '${p}000000000005',
    '7.00',
    DateTime.utc(2026, 1, 1),
    categoryID: payID,
  );
  entry(
    '${p}000000000006',
    '200.00',
    DateTime.utc(2026, 3, 10),
    categoryID: payID,
  );
  entry(
    '${p}000000000007',
    '-3.00',
    DateTime.utc(2027, 1, 5),
    categoryID: foodID,
  );
  entry(
    '${p}000000000008',
    '50.00',
    DateTime.utc(2027, 5, 10),
    categoryID: payID,
  );
  entry(
    '${p}000000000009',
    '-9.00',
    DateTime.utc(2027, 5, 20),
    categoryID: foodID,
  );
  entry(
    '${p}000000000010',
    '-999.00',
    DateTime.utc(2027, 4, 3),
    categoryID: foodID,
    includeInAnalysis: false,
  );
  entry(
    '${p}000000000011',
    '-6.00',
    DateTime.utc(2027, 4, 5),
    categoryID: hiddenID,
  );
  entry(
    '${p}000000000012',
    '22.00',
    DateTime.utc(2027, 4, 7),
    destinationID: savingsID,
  );
  entry(
    '${p}000000000013',
    '40.00',
    DateTime.utc(2027, 4, 8),
    destinationID: _flaggedID,
  );
  entry(
    '${p}000000000014',
    '15.00',
    DateTime.utc(2027, 4, 9),
    sourceID: _flaggedID,
    destinationID: checkingID,
  );
  return state;
}

YearSpread _spread(
  LedgerState state,
  CategoryKind kind, {
  int endYear = _endYear,
  DateTime? today,
}) {
  final query = YearSpreadQuery(endYear: endYear, kind: kind);
  return evaluate(query, state, today: today ?? _today);
}

YearSlot _slot(YearSpread spread, int year) {
  return spread.slots.singleWhere((slot) => slot.year == year);
}

void main() {
  test('fullYearSumsIncludeJanuaryLateYearAndAfterTodayEntries', () {
    final state = _populate();
    final expense = _spread(state, CategoryKind.expense);
    final income = _spread(state, CategoryKind.income);

    for (final spread in [expense, income]) {
      expect(spread.endYear, _endYear);
      expect(spread.currentYear, 2027);
      expect(spread.earliestSpreadEndYear, 2024);
      expect(spread.slots, hasLength(3));
      for (var i = 0; i < 3; i++) {
        final year = 2025 + i;
        expect(spread.slots[i].year, year);
        expect(
          spread.slots[i].window,
          DateRange(DateTime.utc(year, 1, 1), DateTime.utc(year + 1, 1, 1)),
        );
      }
    }
    expect(expense.kind, CategoryKind.expense);
    expect(income.kind, CategoryKind.income);
    final table = <List<Object>>[
      [2025, '30.00', 2, '100.00', 1],
      [2026, '0', 0, '207.00', 2],
      [2027, '52.00', 3, '65.00', 2],
    ];
    for (final row in table) {
      final expenseSlot = _slot(expense, row[0] as int);
      expect(expenseSlot.total, Decimal.parse(row[1] as String));
      expect(expenseSlot.itemCount, row[2]);
      final incomeSlot = _slot(income, row[0] as int);
      expect(incomeSlot.total, Decimal.parse(row[3] as String));
      expect(incomeSlot.itemCount, row[4]);
    }
  });

  test('emptyAndOutOfRecordYearsStayZeroAndFutureEndsFail', () {
    final emptySpread = _spread(LedgerState(), CategoryKind.expense);
    expect(emptySpread.earliestSpreadEndYear, 2027);
    final emptyCurrent = emptySpread.slots.last;
    expect(emptyCurrent.year, _endYear);
    expect(emptyCurrent.total, Decimal.zero);
    expect(emptyCurrent.itemCount, 0);

    final state = _populate();
    final historical = _spread(state, CategoryKind.expense, endYear: 2023);
    expect(historical.currentYear, 2027);
    expect(historical.earliestSpreadEndYear, 2024);
    for (final slot in historical.slots) {
      expect(slot.total, Decimal.zero);
      expect(slot.itemCount, 0);
    }

    expect(
      () => _spread(state, CategoryKind.expense, endYear: 2028),
      throwsA(isA<InvalidAnalysisInput>()),
    );
  });

  test('navigationAnchorsPagesAtTheCurrentYear', () {
    YearSpread spread(DateTime? first) => yearSpread(
      items: const [],
      endYear: _endYear,
      kind: CategoryKind.expense,
      firstRecordMonth: first,
      today: _today,
    );
    final table = <List<Object?>>[
      [DateTime.utc(2024, 12, 1), 2024],
      [DateTime.utc(2022, 6, 1), 2024],
      [DateTime.utc(2021, 1, 1), 2021],
      [null, 2027],
      [DateTime.utc(2028, 1, 1), 2027],
    ];
    for (final row in table) {
      expect(spread(row[0] as DateTime?).earliestSpreadEndYear, row[1]);
    }
  });

  test('spreadEqualityIsListAwareAndSlotsAreImmutable', () {
    YearSpread build() => yearSpread(
      items: analysisItems(_populate()),
      endYear: _endYear,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2024, 12, 1),
      today: _today,
    );
    final first = build();
    final second = build();
    expect(identical(first.slots, second.slots), isFalse);
    expect(second, first);
    expect(second.hashCode, first.hashCode);

    final changed = yearSpread(
      items: analysisItems(
        _populate(),
      ).where((item) => item.date != DateTime.utc(2025, 12, 31)),
      endYear: _endYear,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2024, 12, 1),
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

    expect(_slot(updated, 2027).total, Decimal.parse('54.00'));
  });

  test('deletingTheEarliestEntryMovesTheAnchorToTheCurrentYear', () {
    final state = _populate();
    state.deleteEntry(_earliestID);

    final accepted = _spread(state, CategoryKind.expense);
    final first = evaluate(const FirstRecordMonthQuery(), state, today: _today);

    expect(first, DateTime.utc(2025, 1, 1));
    expect(accepted.earliestSpreadEndYear, 2027);
    expect(_slot(accepted, 2025).total, Decimal.parse('30.00'));
  });

  test('dayChangeMovesTheCurrentYear', () {
    final state = _populate();
    final newYear = DateTime.utc(2028, 1, 10);

    final spread = _spread(state, CategoryKind.expense, today: newYear);
    expect(spread.currentYear, 2028);
    expect(spread.earliestSpreadEndYear, 2025);
    expect(_slot(spread, 2027).total, Decimal.parse('52.00'));

    final current = _spread(
      state,
      CategoryKind.expense,
      endYear: 2028,
      today: newYear,
    );
    expect(_slot(current, 2028).total, Decimal.zero);
    expect(_slot(current, 2028).itemCount, 0);
  });

  test('queriesCompareByYearAndKind', () {
    final first = YearSpreadQuery(endYear: 2027, kind: CategoryKind.expense);
    final same = YearSpreadQuery(endYear: 2027, kind: CategoryKind.expense);
    final otherKind = YearSpreadQuery(endYear: 2027, kind: CategoryKind.income);
    final otherYear = YearSpreadQuery(
      endYear: 2026,
      kind: CategoryKind.expense,
    );

    expect(first, same);
    expect(first.hashCode, same.hashCode);
    expect(first, isNot(otherKind));
    expect(first, isNot(otherYear));
  });

  test('the whole window runs from the first slot to the last', () {
    final first = DateRange(DateTime.utc(2025), DateTime.utc(2026));
    final last = DateRange(DateTime.utc(2027), DateTime.utc(2028));
    YearSlot slot(DateRange window) => YearSlot(
      year: window.start.year,
      window: window,
      total: Decimal.zero,
      itemCount: 0,
    );
    final spread = YearSpread(
      endYear: _endYear,
      kind: CategoryKind.expense,
      currentYear: _endYear,
      earliestSpreadEndYear: _endYear,
      slots: [slot(first), slot(last)],
    );

    expect(spread.wholeWindow, DateRange(first.start, last.end));
  });

  test('a spread without slots has an empty whole window', () {
    final spread = YearSpread(
      endYear: _endYear,
      kind: CategoryKind.expense,
      currentYear: _endYear,
      earliestSpreadEndYear: _endYear,
      slots: const [],
    );

    expect(
      spread.wholeWindow,
      DateRange(DateTime.utc(_endYear), DateTime.utc(_endYear)),
    );
  });
}
