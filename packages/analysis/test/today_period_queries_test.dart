import 'package:analysis/analysis_failure.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/today_query.dart';
import 'package:analysis/read_models/analysis_item.dart';
import 'package:analysis/summaries/period_summary.dart';
import 'package:analysis/summaries/today_summary.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

import 'support/evaluate.dart';

final _today = DateTime.utc(2027, 4, 7);

DateRange _april() => DateRange(DateTime.utc(2027, 4), DateTime.utc(2027, 5));

LedgerState _state() {
  final state = LedgerState()
    ..addAccount(
      Account(id: checkingID, name: 'Checking', type: AccountType.checking),
    )
    ..addAccount(
      Account(id: savingsID, name: 'Savings', type: AccountType.savings),
    )
    ..addCategory(
      TransactionCategory(
        id: foodID,
        name: 'Food',
        kind: CategoryKind.expense,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    )
    ..addCategory(
      TransactionCategory(
        id: payID,
        name: 'Pay',
        kind: CategoryKind.income,
        colorHex: '#000000',
        includeInAnalysis: true,
        parentID: null,
        symbol: 'tag',
      ),
    );
  return state;
}

void _expense(
  LedgerState state,
  String id,
  String amount,
  DateTime date, {
  String? categoryID,
  bool includeInAnalysis = true,
}) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'expense',
      sourceID: checkingID,
      categoryID: categoryID ?? foodID,
      date: date,
      includeInAnalysis: includeInAnalysis,
    ),
  );
}

PeriodSummary _period(
  LedgerState state,
  DateRange window, {
  Set<String>? sourceIDs,
}) {
  return evaluate(
    PeriodQuery(window: window, sourceIDs: sourceIDs),
    state,
    today: _today,
  );
}

TodaySummary _todayRead(LedgerState state) {
  return evaluate(const TodayQuery(), state, today: _today);
}

void main() {
  test('summary value equality preserves calculated money fields', () {
    final state = _state()..addBudget(null, Decimal.parse('300'));
    final items = [
      AnalysisItem(
        bucketID: foodID,
        amount: Decimal.parse('12.50'),
        date: _today,
        kind: CategoryKind.expense,
      ),
    ];
    final firstToday = todaySummary(ledger: state, items: items, today: _today);
    final secondToday = todaySummary(
      ledger: state,
      items: items,
      today: _today,
    );
    final firstPeriod = periodSummary(
      ledger: state,
      items: items,
      window: _april(),
    );
    final secondPeriod = periodSummary(
      ledger: state,
      items: items,
      window: _april(),
    );

    expect(firstToday, secondToday);
    expect(firstToday.hashCode, secondToday.hashCode);
    expect(firstPeriod, secondPeriod);
    expect(firstPeriod.hashCode, secondPeriod.hashCode);
    expect(firstToday.spent, Decimal.parse('12.50'));
    expect(firstPeriod.spent, Decimal.parse('12.50'));
  });

  test('today cap is the one limit in every month', () {
    final budget = Budget(categoryID: null, limit: Decimal.parse('300'));
    final ledger = LedgerState(budgets: {budget.id: budget});
    final days = [
      DateTime.utc(2020, 1, 15),
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2031, 9, 30),
    ];

    final caps = [
      for (final day in days)
        todaySummary(ledger: ledger, items: const [], today: day).monthlyCap,
    ];

    expect(caps, List.filled(3, Decimal.parse('300')));
  });

  test('today summary rejects malformed duplicate applicable caps', () {
    Budget cap(String id) =>
        Budget(id: id, categoryID: null, limit: Decimal.parse('300'));
    final ledger = LedgerState(
      budgets: {
        'a0000000-0000-0000-0000-000000000001': cap(
          'a0000000-0000-0000-0000-000000000001',
        ),
        'a0000000-0000-0000-0000-000000000002': cap(
          'a0000000-0000-0000-0000-000000000002',
        ),
      },
    );

    expect(
      () => todaySummary(ledger: ledger, items: const [], today: _today),
      throwsA(isA<InconsistentLedger>()),
    );
  });

  test('periodTotalsExcludeTransfersAndReportThemAsMoved', () {
    final state = _state();
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000002',
      '-9.75',
      DateTime.utc(2027, 4, 4),
    );
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000003',
      '-7.00',
      DateTime.utc(2027, 4, 5),
    );
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000004',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );
    state
      ..addEntry(
        Entry(
          id: 'a0000000-0000-0000-0000-000000000005',
          amount: Decimal.parse('70.00'),
          name: 'pay',
          sourceID: checkingID,
          categoryID: payID,
          date: DateTime.utc(2027, 4, 7),
        ),
      )
      ..addEntry(
        Entry(
          id: 'a0000000-0000-0000-0000-000000000006',
          amount: Decimal.parse('22.00'),
          name: 'save',
          sourceID: checkingID,
          destinationID: savingsID,
          date: DateTime.utc(2027, 4, 7),
        ),
      );

    final result = _period(state, _april());

    expect(result.spent, Decimal.parse('55.50'));
    expect(result.income, Decimal.parse('70.00'));
    expect(result.net, Decimal.parse('14.50'));
    expect(result.moved, Decimal.parse('22.00'));
  });

  test('todayReportsOnlyTodaysSpending', () {
    final state = _state();
    _expense(
      state,
      'b0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    _expense(
      state,
      'b0000000-0000-0000-0000-000000000002',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );
    state.addEntry(
      Entry(
        id: 'b0000000-0000-0000-0000-000000000003',
        amount: Decimal.parse('70.00'),
        name: 'pay',
        sourceID: checkingID,
        categoryID: payID,
        date: DateTime.utc(2027, 4, 7),
      ),
    );

    final result = _todayRead(state);

    expect(result.day, _today);
    expect(result.spent, Decimal.parse('13.50'));
  });

  test('windowBoundariesAreHalfOpenAndCountTheWholeWindow', () {
    final state = _state();
    _expense(
      state,
      'c0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    _expense(
      state,
      'c0000000-0000-0000-0000-000000000002',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );
    _expense(
      state,
      'c0000000-0000-0000-0000-000000000003',
      '-3.00',
      DateTime.utc(2027, 4, 8),
    );
    _expense(
      state,
      'c0000000-0000-0000-0000-000000000004',
      '-5.00',
      DateTime.utc(2027, 5),
    );

    final result = _period(state, _april());

    expect(result.spent, Decimal.parse('41.75'));
    expect(
      result.effectiveWindow,
      DateRange(DateTime.utc(2027, 4), DateTime.utc(2027, 5)),
    );
  });

  test('entriesAfterTodayCountTowardIncomeNetAndMoved', () {
    final state = _state();
    _expense(
      state,
      '10000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    state
      ..addEntry(
        Entry(
          id: '10000000-0000-0000-0000-000000000002',
          amount: Decimal.parse('70.00'),
          name: 'pay',
          sourceID: checkingID,
          categoryID: payID,
          date: DateTime.utc(2027, 4, 8),
        ),
      )
      ..addEntry(
        Entry(
          id: '10000000-0000-0000-0000-000000000003',
          amount: Decimal.parse('22.00'),
          name: 'save',
          sourceID: checkingID,
          destinationID: savingsID,
          date: DateTime.utc(2027, 4, 8),
        ),
      );

    final result = _period(state, _april());
    expect(result.spent, Decimal.parse('25.25'));
    expect(result.income, Decimal.parse('70.00'));
    expect(result.net, Decimal.parse('44.75'));
    expect(result.moved, Decimal.parse('22.00'));

    final scoped = _period(state, _april(), sourceIDs: {checkingID});
    expect(scoped.income, Decimal.parse('70.00'));
    expect(scoped.net, Decimal.parse('44.75'));
    expect(scoped.moved, Decimal.parse('22.00'));

    final destinationOnly = _period(state, _april(), sourceIDs: {savingsID});
    expect(destinationOnly.income, Decimal.zero);
    expect(destinationOnly.moved, Decimal.parse('22.00'));
  });

  test('whollyFutureWindowCountsCommittedEntries', () {
    final state = _state();
    _expense(
      state,
      '20000000-0000-0000-0000-000000000001',
      '-12.00',
      DateTime.utc(2027, 6, 5),
    );

    final window = DateRange(DateTime.utc(2027, 6), DateTime.utc(2027, 7));
    final result = _period(state, window);
    expect(result.window, window);
    expect(result.effectiveWindow, window);
    expect(result.spent, Decimal.parse('12.00'));
  });

  test('emptyWindowTotalsZeroAndReversedWindowThrows', () {
    final state = _state();
    _expense(
      state,
      'd0000000-0000-0000-0000-000000000001',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );

    final empty = _period(
      state,
      DateRange(DateTime.utc(2027, 4, 7), DateTime.utc(2027, 4, 7)),
    );

    expect(empty.spent, Decimal.zero);
    expect(empty.income, Decimal.zero);
    expect(empty.net, Decimal.zero);
    expect(empty.moved, Decimal.zero);

    final reversed = DateRange(DateTime.utc(2027, 5), DateTime.utc(2027, 4));
    expect(
      () => periodSummary(ledger: state, items: const [], window: reversed),
      throwsA(isA<InvalidAnalysisInput>()),
    );
    expect(
      () => _period(state, reversed),
      throwsA(isA<InvalidAnalysisInput>()),
    );
  });

  test('sourceScopeIntersectsAndEmptyScopeMeansNone', () {
    final state = _state();
    _expense(
      state,
      'e0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    _expense(
      state,
      'e0000000-0000-0000-0000-000000000002',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );
    state.addEntry(
      Entry(
        id: 'e0000000-0000-0000-0000-000000000003',
        amount: Decimal.parse('22.00'),
        name: 'save',
        sourceID: checkingID,
        destinationID: savingsID,
        date: DateTime.utc(2027, 4, 7),
      ),
    );

    final checkingOnly = _period(state, _april(), sourceIDs: {checkingID});
    expect(checkingOnly.spent, Decimal.parse('38.75'));
    expect(checkingOnly.moved, Decimal.parse('22.00'));

    final destinationOnly = _period(state, _april(), sourceIDs: {savingsID});
    expect(destinationOnly.spent, Decimal.zero);
    expect(destinationOnly.moved, Decimal.parse('22.00'));

    final both = _period(state, _april(), sourceIDs: {checkingID, savingsID});
    expect(both.spent, Decimal.parse('38.75'));
    expect(both.moved, Decimal.parse('22.00'));

    final none = _period(state, _april(), sourceIDs: {});
    expect(none.spent, Decimal.zero);
    expect(none.income, Decimal.zero);
    expect(none.moved, Decimal.zero);
  });

  test('excludedEntriesAndCategoriesLeaveTotals', () {
    final state = _state();
    _expense(
      state,
      'f0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    _expense(
      state,
      'f0000000-0000-0000-0000-000000000002',
      '-10.00',
      DateTime.utc(2027, 4, 2),
      includeInAnalysis: false,
    );
    state
      ..addCategory(
        TransactionCategory(
          id: 'f0000000-0000-0000-0000-000000000010',
          name: 'Hidden',
          kind: CategoryKind.expense,
          colorHex: '#000000',
          includeInAnalysis: false,
          parentID: null,
          symbol: 'tag',
        ),
      )
      ..addEntry(
        Entry(
          id: 'f0000000-0000-0000-0000-000000000003',
          amount: Decimal.parse('-6.00'),
          name: 'hidden',
          sourceID: checkingID,
          categoryID: 'f0000000-0000-0000-0000-000000000010',
          date: DateTime.utc(2027, 4, 3),
        ),
      );

    final unscoped = _period(state, _april());
    expect(unscoped.spent, Decimal.parse('25.25'));

    final scoped = _period(state, _april(), sourceIDs: {checkingID, savingsID});
    expect(scoped.spent, Decimal.parse('25.25'));

    final today = _todayRead(state);
    expect(today.spent, Decimal.zero);
  });

  test('treatAsExpenseTransfersCountAsSpendingAndStillMove', () {
    final state = _state()
      ..addAccount(
        Account(
          id: '77777777-7777-7777-7777-777777777777',
          name: 'Flagged',
          type: AccountType.savings,
          incomingTransfersAsExpenses: true,
        ),
      );
    _expense(
      state,
      'g0000000-0000-0000-0000-000000000001',
      '-25.25',
      DateTime.utc(2027, 4),
    );
    state
      ..addEntry(
        Entry(
          id: 'g0000000-0000-0000-0000-000000000002',
          amount: Decimal.parse('40.00'),
          name: 'set aside',
          sourceID: checkingID,
          destinationID: '77777777-7777-7777-7777-777777777777',
          date: DateTime.utc(2027, 4, 2),
        ),
      )
      ..addEntry(
        Entry(
          id: 'g0000000-0000-0000-0000-000000000003',
          amount: Decimal.parse('22.00'),
          name: 'plain',
          sourceID: checkingID,
          destinationID: savingsID,
          date: DateTime.utc(2027, 4, 3),
        ),
      );

    final result = _period(state, _april());
    expect(result.spent, Decimal.parse('65.25'));
    expect(result.income, Decimal.zero);
    expect(result.moved, Decimal.parse('62.00'));

    final fromSourceScope = _period(state, _april(), sourceIDs: {checkingID});
    expect(fromSourceScope.spent, Decimal.parse('65.25'));
    expect(fromSourceScope.moved, Decimal.parse('62.00'));

    final flaggedOnly = _period(
      state,
      _april(),
      sourceIDs: {'77777777-7777-7777-7777-777777777777'},
    );
    expect(flaggedOnly.spent, Decimal.parse('40.00'));
    expect(flaggedOnly.moved, Decimal.parse('40.00'));
  });

  test('dailyGuideUsesWholeDollarHalfUpRounding', () {
    final state = _state()..addBudget(null, Decimal.parse('315'));

    expect(_todayRead(state).dailyGuide, Decimal.parse('11'));
  });

  test('dailyGuideIsNullWithoutABudget', () {
    expect(_todayRead(_state()).dailyGuide, isNull);
  });

  test('guards skip archived and out of window entries in every scope', () {
    final account = Account(
      id: checkingID,
      name: 'Checking',
      type: AccountType.checking,
    );
    final active = Entry(
      id: 'a1000000-0000-0000-0000-000000000001',
      amount: Decimal.parse('-5.00'),
      name: 'active',
      sourceID: checkingID,
      date: DateTime.utc(2027, 4, 2),
    );
    final archived = Entry(
      id: 'a1000000-0000-0000-0000-000000000002',
      amount: Decimal.parse('-7.00'),
      name: 'archived',
      sourceID: checkingID,
      date: DateTime.utc(2027, 4, 3),
      lifecycle: LifecycleState.archived,
    );
    final outside = Entry(
      id: 'a1000000-0000-0000-0000-000000000003',
      amount: Decimal.parse('-11.00'),
      name: 'outside',
      sourceID: checkingID,
      date: DateTime.utc(2027, 6, 3),
    );
    final state = LedgerState(
      moneySources: {checkingID: AccountSource(account)},
      entries: {
        for (final entry in [active, archived, outside]) entry.id: entry,
      },
    );

    final scoped = _period(state, _april(), sourceIDs: {checkingID});

    expect(scoped.spent, Decimal.parse('5.00'));
  });

  test(
    'a transfer touching an unknown source is not moved without a scope',
    () {
      final account = Account(
        id: checkingID,
        name: 'Checking',
        type: AccountType.checking,
      );
      final transfer = Entry(
        id: 'a2000000-0000-0000-0000-000000000001',
        amount: Decimal.parse('30.00'),
        name: 'out',
        sourceID: checkingID,
        destinationID: '99999999-9999-9999-9999-999999999999',
        date: DateTime.utc(2027, 4, 2),
      );
      final state = LedgerState(
        moneySources: {checkingID: AccountSource(account)},
        entries: {transfer.id: transfer},
      );

      expect(_period(state, _april()).moved, Decimal.zero);
    },
  );

  test('today summary ignores category budgets when finding the cap', () {
    final state = _state()..addBudget(foodID, Decimal.parse('50'));

    expect(_todayRead(state).monthlyCap, isNull);
  });
}
