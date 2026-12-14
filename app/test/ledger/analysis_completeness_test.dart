import 'dart:async';

import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/insights/completeness.dart';
import 'package:analysis/queries/first_record_month_query.dart';
import 'package:analysis/queries/month_completeness_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/week_completeness_query.dart';
import 'package:analysis/queries/weeks_query.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

import 'analysis_test_support.dart';

const _accountID = '11111111-1111-1111-1111-111111111111';
const _foodID = '33333333-3333-3333-3333-333333333333';

class _ManualRunner {
  final List<Completer<List<AnalysisItem>>> pending = [];

  int calls = 0;

  Future<List<AnalysisItem>> call(LedgerView state) {
    calls++;
    final completer = Completer<List<AnalysisItem>>();
    pending.add(completer);
    return completer.future;
  }
}

({
  Ledger ledger,
  AnalysisCache cache,
  AnalysisQueries queries,
  _ManualRunner runner,
})
_setup({DateTime? today}) {
  final ledger = Ledger();
  ledger.commands.addAccount(
    Account(id: _accountID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
    TransactionCategory(
      id: _foodID,
      name: 'Food',
      kind: CategoryKind.expense,
      colorHex: '#000000',
      includeInAnalysis: true,
      parentID: null,
      symbol: 'tag',
    ),
  );
  final runner = _ManualRunner();
  final cache = AnalysisCache(runner: runner.call);
  final queries = AnalysisQueries(
    ledger: ledger,
    cache: cache,
    today: today ?? DateTime.utc(2027, 5, 15),
  );
  addTearDown(() async {
    queries.dispose();
    cache.dispose();
  });
  return (ledger: ledger, cache: cache, queries: queries, runner: runner);
}

void _addExpense(
  Ledger ledger,
  String id,
  String amount, {
  required DateTime date,
  bool includeInAnalysis = true,
}) {
  ledger.commands.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'lunch',
      sourceID: _accountID,
      categoryID: _foodID,
      date: date,
      includeInAnalysis: includeInAnalysis,
    ),
  );
}

void main() {
  setUp(silenceDebugPrint);

  test('ledgerOnlyReadsAreReadyWhileCacheIsPending', () async {
    final setup = _setup();
    final queries = setup.queries;

    final first = queries.read(const FirstRecordMonthQuery());
    expect(first.state, AnalysisQueryState.ready);
    expect(first.value, isNull);
    expect(first.sourceRevision, isNotNull);

    final month = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)),
    );
    expect(month.state, AnalysisQueryState.ready);
    expect(month.value?.state, PeriodCompleteness.preRecord);
    expect(month.value?.firstRecordMonth, isNull);

    final week = queries.read(
      WeekCompletenessQuery(containingDay: DateTime.utc(2027, 4, 7)),
    );
    expect(week.state, AnalysisQueryState.ready);
    expect(week.value?.state, PeriodCompleteness.preRecord);
  });

  test('equivalentMonthInputsShareOneMemoEntry', () async {
    final setup = _setup();
    final queries = setup.queries;
    final runner = setup.runner;

    runner.pending.last.complete(const []);
    await pumpEventQueue();

    final first = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)),
    );
    final second = queries.read(
      MonthCompletenessQuery(month: DateTime(2027, 4, 15, 10, 30)),
    );
    expect(identical(second, first), isTrue);

    final otherMonth = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 5, 1)),
    );
    expect(identical(otherMonth, first), isFalse);

    final firstWeek = queries.read(
      WeekCompletenessQuery(containingDay: DateTime.utc(2027, 5, 5)),
    );
    expect(
      identical(
        queries.read(
          WeekCompletenessQuery(containingDay: DateTime(2027, 5, 6, 23, 45)),
        ),
        firstWeek,
      ),
      isTrue,
    );
  });

  test('dayRolloverRecomputesCompletenessWithoutRunnerWork', () async {
    final setup = _setup(today: DateTime.utc(2027, 4, 30));
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;
    var notifications = 0;
    queries.addListener(() => notifications++);

    runner.pending.last.complete(const []);
    await pumpEventQueue();
    expect(notifications, 1);

    _addExpense(
      ledger,
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      '-13.50',
      date: DateTime.utc(2027, 4, 5),
    );

    expect(
      queries
          .read(MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)))
          .value
          ?.state,
      PeriodCompleteness.incomplete,
    );

    queries.setToday(DateTime.utc(2027, 5, 1));
    expect(runner.calls, 2);
    expect(notifications, 3);

    expect(
      queries
          .read(MonthCompletenessQuery(month: DateTime.utc(2027, 4, 1)))
          .value
          ?.state,
      PeriodCompleteness.complete,
    );

    queries.setToday(DateTime(2027, 5, 1, 18, 45));
    expect(notifications, 3);
  });

  test('completenessStaysReadyWhileMixedReadsFail', () async {
    final setup = _setup();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;

    runner.pending.last.complete(const []);
    await pumpEventQueue();

    _addExpense(
      ledger,
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      '-13.50',
      date: DateTime.utc(2027, 1, 4),
    );
    runner.pending.last.completeError(StateError('boom'));
    await pumpEventQueue();

    final period = queries.read(
      PeriodQuery(
        window: DateRange(DateTime.utc(2027, 1, 1), DateTime.utc(2027, 2, 1)),
      ),
    );
    expect(period.state, AnalysisQueryState.failed);

    final month = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
    );
    expect(month.state, AnalysisQueryState.ready);
    expect(month.sourceRevision, ledger.revision);
    expect(month.value?.state, PeriodCompleteness.complete);
  });

  test('deletingEarliestEntryDuringPendingRefreshSplitsCompletenessFromTotalsUntilAcceptance', () async {
    final setup = _setup();
    final ledger = setup.ledger;
    final queries = setup.queries;
    final runner = setup.runner;

    runner.pending.last.complete(const []);
    await pumpEventQueue();

    _addExpense(
      ledger,
      'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      '-13.50',
      date: DateTime.utc(2027, 1, 4),
    );
    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await pumpEventQueue();
    _addExpense(
      ledger,
      'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
      '-7.00',
      date: DateTime.utc(2027, 4, 1),
    );
    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await pumpEventQueue();

    final january = DateRange(
      DateTime.utc(2027, 1, 1),
      DateTime.utc(2027, 2, 1),
    );
    final revision = ledger.revision;
    final period = queries.read(PeriodQuery(window: january));
    final weeks = queries.read(WeeksQuery(window: january));
    final month = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
    );
    final week = queries.read(
      WeekCompletenessQuery(containingDay: DateTime.utc(2027, 1, 4)),
    );
    for (final read in [period, weeks, month, week]) {
      expect(read.state, AnalysisQueryState.ready);
      expect(read.sourceRevision, revision);
    }
    expect(period.value?.spent, Decimal.parse('13.50'));
    expect(month.value?.state, PeriodCompleteness.complete);
    expect(month.value?.window, january);
    expect(
      week.value?.window,
      DateRange(DateTime.utc(2027, 1, 4), DateTime.utc(2027, 1, 11)),
    );
    expect(week.value?.state, PeriodCompleteness.complete);
    expect(
      queries.read(const FirstRecordMonthQuery()).value,
      DateTime.utc(2027, 1, 1),
    );

    ledger.commands.deleteEntry('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa');

    final freshMonth = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
    );
    expect(freshMonth.state, AnalysisQueryState.ready);
    expect(freshMonth.sourceRevision, ledger.revision);
    expect(freshMonth.value?.state, PeriodCompleteness.preRecord);
    expect(freshMonth.value?.firstRecordMonth, DateTime.utc(2027, 4, 1));
    final freshWeek = queries.read(
      WeekCompletenessQuery(containingDay: DateTime.utc(2027, 1, 4)),
    );
    expect(freshWeek.state, AnalysisQueryState.ready);
    expect(freshWeek.sourceRevision, ledger.revision);
    expect(freshWeek.value?.state, PeriodCompleteness.preRecord);

    final retainedPeriod = queries.read(PeriodQuery(window: january));
    expect(retainedPeriod.state, AnalysisQueryState.loading);
    expect(retainedPeriod.sourceRevision, revision);
    expect(retainedPeriod.value?.spent, Decimal.parse('13.50'));
    final retainedWeeks = queries.read(WeeksQuery(window: january));
    expect(retainedWeeks.state, AnalysisQueryState.loading);
    expect(retainedWeeks.sourceRevision, revision);

    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await pumpEventQueue();

    final acceptedPeriod = queries.read(PeriodQuery(window: january));
    final acceptedMonth = queries.read(
      MonthCompletenessQuery(month: DateTime.utc(2027, 1, 15)),
    );
    final acceptedWeeks = queries.read(WeeksQuery(window: january));
    expect(acceptedPeriod.sourceRevision, ledger.revision);
    expect(acceptedMonth.sourceRevision, ledger.revision);
    expect(acceptedWeeks.sourceRevision, ledger.revision);
    expect(acceptedPeriod.value?.spent, Decimal.zero);
    expect(acceptedMonth.value?.state, PeriodCompleteness.preRecord);
    expect(
      acceptedWeeks.value!.fold(
        Decimal.zero,
        (sum, total) => sum + total.spent,
      ),
      Decimal.zero,
    );
  });
}
