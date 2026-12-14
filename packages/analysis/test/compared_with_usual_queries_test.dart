import 'package:analysis/breakdowns/compared_with_usual.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/compared_with_usual_query.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:decimal/decimal.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/evaluate.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';

final _today = DateTime.utc(2027, 5, 15);
final _may = DateTime.utc(2027, 5, 1);
final _firstRecord = DateTime.utc(2027, 1, 1);

LedgerState _accounts() {
  final state = LedgerState();
  state.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  for (final category in [
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
    TransactionCategory(
      id: _payID,
      name: 'Pay',
      kind: CategoryKind.income,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  ]) {
    state.addCategory(category);
  }
  return state;
}

int _entryCounter = 0;

void _entry(
  LedgerState state,
  String amount,
  DateTime date,
  String categoryID,
) {
  _entryCounter++;
  final suffix = _entryCounter.toString().padLeft(12, '0');
  state.addEntry(
    Entry(
      id: 'e0000000-0000-0000-0000-$suffix',
      amount: Decimal.parse(amount),
      name: 'entry',
      sourceID: _checkingID,
      categoryID: categoryID,
      date: date,
    ),
  );
}

LedgerState _populateStandard() {
  final state = _accounts();
  _entry(state, '-1.00', DateTime.utc(2027, 1, 5), _foodID);
  _entry(state, '-1000.00', DateTime.utc(2027, 1, 31), _foodID);
  _entry(state, '-10.00', DateTime.utc(2027, 2, 5), _foodID);
  _entry(state, '-100.00', DateTime.utc(2027, 2, 20), _foodID);
  _entry(state, '-20.00', DateTime.utc(2027, 3, 5), _foodID);
  _entry(state, '-200.00', DateTime.utc(2027, 3, 20), _foodID);
  _entry(state, '-30.00', DateTime.utc(2027, 4, 5), _foodID);
  _entry(state, '-300.00', DateTime.utc(2027, 4, 20), _foodID);
  _entry(state, '-7.00', _may.add(const Duration(days: 2)), _foodID);
  _entry(state, '50.00', _may.add(const Duration(days: 3)), _payID);
  _entry(state, '-70.00', _may.add(const Duration(days: 19)), _foodID);
  return state;
}

LedgerState _populateSparse() {
  final state = _accounts();
  _entry(state, '-5.00', DateTime.utc(2027, 1, 10), _foodID);
  _entry(state, '-7.00', _may.add(const Duration(days: 2)), _foodID);
  _entry(state, '-70.00', _may.add(const Duration(days: 19)), _foodID);
  return state;
}

LedgerState _populateLateStart() {
  final state = _accounts();
  _entry(state, '-4.00', DateTime.utc(2027, 3, 2), _foodID);
  _entry(state, '-30.00', DateTime.utc(2027, 4, 5), _foodID);
  _entry(state, '-7.00', _may.add(const Duration(days: 2)), _foodID);
  return state;
}

ComparedWithUsual _usual(
  LedgerState state,
  DateTime month,
  CategoryKind kind, {
  DateTime? today,
}) {
  final query = ComparedWithUsualQuery(month: month, kind: kind);
  return evaluate(query, state, today: today ?? _today);
}

void main() {
  setUp(() => _entryCounter = 0);

  test('currentMonthComparesEntriesUpToTodayAgainstThreePrefixes', () {
    final state = _populateStandard();
    final usual = _usual(state, _may, CategoryKind.expense);

    expect(usual.selectedMonth, _may);
    expect(usual.kind, CategoryKind.expense);
    expect(usual.firstRecordMonth, _firstRecord);
    expect(usual.observedWindow, DateRange(_may, DateTime.utc(2027, 5, 16)));
    expect(usual.elapsedDayCount, 15);
    expect(usual.observedTotal, Decimal.parse('7.00'));
    expect(usual.state, ComparedWithUsualState.available);
    expect(usual.baselineWindows, [
      DateRange(DateTime.utc(2027, 2, 1), DateTime.utc(2027, 2, 16)),
      DateRange(DateTime.utc(2027, 3, 1), DateTime.utc(2027, 3, 16)),
      DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 4, 16)),
    ]);
    expect(usual.baselineTotal, Decimal.parse('60.00'));
    expect(usual.usualMean, Decimal.parse('20.00'));

    final period = evaluate(
      PeriodQuery(window: DateRange(_may, DateTime.utc(2027, 6, 1))),
      state,
      today: _today,
    );
    expect(period.spent, Decimal.parse('77.00'));

    final income = _usual(state, _may, CategoryKind.income);
    expect(income.observedTotal, Decimal.parse('50.00'));
    expect(income.state, ComparedWithUsualState.available);
    expect(income.baselineTotal, Decimal.zero);
    expect(income.usualMean, Decimal.zero);
  });

  test('pastMonthComparesWholeMonthWithClippedPrefixes', () {
    final usual = _usual(
      _populateStandard(),
      DateTime.utc(2027, 4, 1),
      CategoryKind.expense,
    );

    expect(
      usual.observedWindow,
      DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1)),
    );
    expect(usual.elapsedDayCount, 30);
    expect(usual.observedTotal, Decimal.parse('330.00'));
    expect(usual.state, ComparedWithUsualState.available);
    expect(usual.baselineWindows, [
      DateRange(DateTime.utc(2027, 1, 1), DateTime.utc(2027, 1, 31)),
      DateRange(DateTime.utc(2027, 2, 1), DateTime.utc(2027, 3, 1)),
      DateRange(DateTime.utc(2027, 3, 1), DateTime.utc(2027, 3, 31)),
    ]);
    expect(usual.baselineTotal, Decimal.parse('331.00'));
    expect(usual.usualMean, Decimal.parse('110.333333333333'));
  });

  test('shortMonthsClipPrefixesWithoutSpill', () {
    final leap = previousCompleteMonthWindows(
      selectedMonth: DateTime.utc(2028, 5, 1),
      elapsedDayCount: 31,
      firstRecordMonth: DateTime.utc(2028, 1, 1),
      today: DateTime.utc(2028, 6, 1),
    );
    expect(leap, [
      DateRange(DateTime.utc(2028, 2, 1), DateTime.utc(2028, 3, 1)),
      DateRange(DateTime.utc(2028, 3, 1), DateTime.utc(2028, 4, 1)),
      DateRange(DateTime.utc(2028, 4, 1), DateTime.utc(2028, 5, 1)),
    ]);

    final rollover = previousCompleteMonthWindows(
      selectedMonth: DateTime.utc(2028, 2, 1),
      elapsedDayCount: 29,
      firstRecordMonth: DateTime.utc(2027, 1, 1),
      today: DateTime.utc(2028, 3, 1),
    );
    expect(rollover, [
      DateRange(DateTime.utc(2027, 11, 1), DateTime.utc(2027, 11, 30)),
      DateRange(DateTime.utc(2027, 12, 1), DateTime.utc(2027, 12, 30)),
      DateRange(DateTime.utc(2028, 1, 1), DateTime.utc(2028, 1, 30)),
    ]);

    expect(
      () => previousCompleteMonthWindows(
        selectedMonth: _may,
        elapsedDayCount: 0,
        firstRecordMonth: _firstRecord,
        today: _today,
      ),
      throwsArgumentError,
    );
    expect(
      () => previousCompleteMonthWindows(
        selectedMonth: _may,
        elapsedDayCount: 32,
        firstRecordMonth: _firstRecord,
        today: _today,
      ),
      throwsArgumentError,
    );
  });

  test('incompleteBaselineReturnsNullWithoutFutureRejection', () {
    final windows = previousCompleteMonthWindows(
      selectedMonth: _may,
      elapsedDayCount: 15,
      firstRecordMonth: _firstRecord,
      today: DateTime.utc(2027, 4, 15),
    );
    expect(windows, isNull);
  });

  test('futureSelectionReturnsReadyWithoutComparison', () {
    final state = _populateStandard();
    _entry(state, '-25.00', DateTime.utc(2027, 5, 5), _foodID);

    final usual = _usual(
      state,
      _may,
      CategoryKind.expense,
      today: DateTime.utc(2027, 4, 15),
    );

    expect(usual.state, ComparedWithUsualState.notEnoughData);
    expect(usual.observedTotal, Decimal.parse('102.00'));
    expect(usual.baselineWindows, isEmpty);
    expect(usual.baselineTotal, isNull);
    expect(usual.usualMean, isNull);
  });

  test('januaryUsesPreviousYearBaselineAtRuntimeYearEndpoint', () {
    final today = DateTime.utc(-271820, 1, 15);
    final october = DateTime.utc(-271821, 10, 1);
    final november = DateTime.utc(-271821, 11, 1);
    final december = DateTime.utc(-271821, 12, 1);
    final january = DateTime.utc(-271820, 1, 1);
    final expectedWindows = [
      DateRange(october, DateTime.utc(-271821, 10, 16)),
      DateRange(november, DateTime.utc(-271821, 11, 16)),
      DateRange(december, DateTime.utc(-271821, 12, 16)),
    ];
    final state = _accounts();
    _entry(state, '-10.00', DateTime.utc(-271821, 10, 5), _foodID);
    _entry(state, '-20.00', DateTime.utc(-271821, 11, 5), _foodID);
    _entry(state, '-30.00', DateTime.utc(-271821, 12, 5), _foodID);

    final usual = _usual(state, january, CategoryKind.expense, today: today);

    expect(usual.firstRecordMonth, october);
    expect(usual.state, ComparedWithUsualState.available);
    expect(usual.baselineWindows, expectedWindows);
    expect(usual.baselineTotal, Decimal.parse('60.00'));
  });

  test('januaryBaselineStartsInPreviousYear', () {
    final expectedWindows = [
      DateRange(DateTime.utc(2027, 10, 1), DateTime.utc(2027, 10, 16)),
      DateRange(DateTime.utc(2027, 11, 1), DateTime.utc(2027, 11, 16)),
      DateRange(DateTime.utc(2027, 12, 1), DateTime.utc(2027, 12, 16)),
    ];
    final windows = previousCompleteMonthWindows(
      selectedMonth: DateTime.utc(2028, 1, 1),
      elapsedDayCount: 15,
      firstRecordMonth: DateTime.utc(2027, 1, 1),
      today: DateTime.utc(2028, 1, 15),
    );

    expect(windows, expectedWindows);
  });

  test('preRecordBaselineIsUnavailableThroughQueryAndHelper', () {
    expect(
      previousCompleteMonthWindows(
        selectedMonth: _may,
        elapsedDayCount: 15,
        firstRecordMonth: DateTime.utc(2027, 3, 1),
        today: _today,
      ),
      isNull,
    );

    final usual = _usual(_populateLateStart(), _may, CategoryKind.expense);
    expect(usual.state, ComparedWithUsualState.notEnoughData);
    expect(usual.baselineWindows, isEmpty);
    expect(usual.baselineTotal, isNull);
    expect(usual.usualMean, isNull);
    expect(usual.observedTotal, Decimal.parse('7.00'));
    expect(usual.firstRecordMonth, DateTime.utc(2027, 3, 1));
  });

  test('emptyBaselinesStayAvailableWithZeroMean', () {
    final usual = _usual(_populateSparse(), _may, CategoryKind.expense);
    expect(usual.state, ComparedWithUsualState.available);
    expect(usual.baselineWindows, hasLength(3));
    expect(usual.baselineTotal, Decimal.zero);
    expect(usual.usualMean, Decimal.zero);
    expect(usual.observedTotal, Decimal.parse('7.00'));
  });

  test('repeatingMeanUsesScaleTwelve', () {
    final usual = comparedWithUsual(
      items: [
        AnalysisItem(
          bucketID: null,
          amount: Decimal.parse('10.00'),
          date: DateTime.utc(2027, 2, 2),
          kind: CategoryKind.expense,
        ),
      ],
      selectedMonth: _may,
      kind: CategoryKind.expense,
      firstRecordMonth: _firstRecord,
      today: _today,
    );
    expect(usual.state, ComparedWithUsualState.available);
    expect(usual.observedTotal, Decimal.zero);
    expect(usual.baselineTotal, Decimal.parse('10.00'));
    expect(usual.usualMean, Decimal.parse('3.333333333333'));
    expect(
      usual.usualMean,
      (Decimal.parse('10.00') / Decimal.fromInt(3)).toDecimal(
        scaleOnInfinitePrecision: 12,
      ),
    );
  });

  test('usualEqualityIsListAwareAndWindowsAreImmutable', () {
    ComparedWithUsual build() => comparedWithUsual(
      items: Accounting.analysisItems(_populateStandard()),
      selectedMonth: _may,
      kind: CategoryKind.expense,
      firstRecordMonth: _firstRecord,
      today: _today,
    );
    final first = build();
    final second = build();
    expect(identical(first.baselineWindows, second.baselineWindows), isFalse);
    expect(second, first);
    expect(second.hashCode, first.hashCode);

    final reordered = ComparedWithUsual(
      selectedMonth: first.selectedMonth,
      kind: first.kind,
      firstRecordMonth: first.firstRecordMonth,
      observedWindow: first.observedWindow,
      elapsedDayCount: first.elapsedDayCount,
      observedTotal: first.observedTotal,
      state: first.state,
      baselineWindows: first.baselineWindows.reversed.toList(),
      baselineTotal: first.baselineTotal,
      usualMean: first.usualMean,
    );
    expect(reordered == first, isFalse);

    ComparedWithUsual unavailable() => comparedWithUsual(
      items: const [],
      selectedMonth: _may,
      kind: CategoryKind.expense,
      firstRecordMonth: DateTime.utc(2027, 3, 1),
      today: _today,
    );
    expect(unavailable(), unavailable());
    expect(unavailable().hashCode, unavailable().hashCode);
    expect(unavailable() == first, isFalse);

    expect(
      () => first.baselineWindows.add(first.baselineWindows.first),
      throwsUnsupportedError,
    );
  });

  test('timeOfDayInTheMonthDoesNotChangeTheResult', () {
    final state = _populateStandard();
    final exact = _usual(state, _may, CategoryKind.expense);

    final usual = _usual(
      state,
      DateTime(2027, 5, 20, 14, 45),
      CategoryKind.expense,
    );

    expect(usual, exact);
  });

  test('newEntryRaisesTheObservedTotalAndTheDayExtendsTheWindow', () {
    final state = _populateStandard();
    state.addEntry(
      Entry(
        id: 'f0000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('-2.00'),
        name: 'entry',
        sourceID: _checkingID,
        categoryID: _foodID,
        date: DateTime.utc(2027, 5, 12),
      ),
    );

    final updated = _usual(state, _may, CategoryKind.expense);
    expect(updated.observedTotal, Decimal.parse('9.00'));

    final rolled = _usual(
      state,
      _may,
      CategoryKind.expense,
      today: DateTime.utc(2027, 5, 16),
    );
    expect(rolled.elapsedDayCount, 16);
    expect(rolled.observedWindow, DateRange(_may, DateTime.utc(2027, 5, 17)));
  });

  test('deletingEarlyEntriesMovesTheFirstRecordAndLosesTheBaseline', () {
    final state = _populateStandard();
    final early = [
      for (final entry in state.entries.values)
        if (entry.date.isBefore(DateTime.utc(2027, 3, 1))) entry.id,
    ];
    early.forEach(state.deleteEntry);

    final usual = _usual(state, _may, CategoryKind.expense);
    final month = evaluate(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
      state,
      today: _today,
    );

    expect(usual.firstRecordMonth, DateTime.utc(2027, 3, 1));
    expect(usual.state, ComparedWithUsualState.notEnoughData);
    expect(month.state, PeriodCompleteness.preRecord);
  });

  test('futureUsualIsUnavailable', () {
    final state = _populateStandard();

    final future = _usual(
      state,
      DateTime.utc(2027, 6, 1),
      CategoryKind.expense,
    );

    expect(future.state, ComparedWithUsualState.notEnoughData);
  });

  test('queriesCompareByNormalizedMonthAndKind', () {
    final first = ComparedWithUsualQuery(
      month: DateTime(2027, 5, 20, 14, 45),
      kind: CategoryKind.expense,
    );
    final same = ComparedWithUsualQuery(
      month: _may,
      kind: CategoryKind.expense,
    );
    final other = ComparedWithUsualQuery(
      month: _may,
      kind: CategoryKind.income,
    );

    expect(first, same);
    expect(first.hashCode, same.hashCode);
    expect(first, isNot(other));
  });
}
