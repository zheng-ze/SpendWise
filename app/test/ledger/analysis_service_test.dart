import 'dart:async';

import 'package:analysis/analysis_query_result.dart';
import 'package:analysis/queries/calendar_days_query.dart';
import 'package:analysis/queries/card_statement_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:analysis/queries/search_query.dart';
import 'package:analysis/queries/upcoming_query.dart';
import 'package:analysis/queries/weeks_query.dart';
import 'package:analysis/summaries/upcoming.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';

final _today = DateTime.utc(2027, 4, 7);

DateRange _april() =>
    DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1));

LedgerState _baseState() {
  final state = LedgerState();
  state.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  state.addAccount(
    Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
  );
  state.addCategory(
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
  state.addCategory(
    TransactionCategory(
      id: _payID,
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
  String sourceID = _checkingID,
  bool includeInAnalysis = true,
  String name = 'expense',
}) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: name,
      sourceID: sourceID,
      categoryID: categoryID ?? _foodID,
      date: date,
      includeInAnalysis: includeInAnalysis,
    ),
  );
}

void _periodEntries(LedgerState state) {
  _expense(
    state,
    'a0000000-0000-0000-0000-000000000001',
    '-25.25',
    DateTime.utc(2027, 4, 1),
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
  state.addEntry(
    Entry(
      id: 'a0000000-0000-0000-0000-000000000005',
      amount: Decimal.parse('70.00'),
      name: 'pay',
      sourceID: _checkingID,
      categoryID: _payID,
      date: DateTime.utc(2027, 4, 7),
    ),
  );
  state.addEntry(
    Entry(
      id: 'a0000000-0000-0000-0000-000000000006',
      amount: Decimal.parse('22.00'),
      name: 'save',
      sourceID: _checkingID,
      destinationID: _savingsID,
      date: DateTime.utc(2027, 4, 7),
    ),
  );
  _expense(
    state,
    'a0000000-0000-0000-0000-000000000007',
    '-3.00',
    DateTime.utc(2027, 4, 10),
  );
}

void _addPlan(
  LedgerState state, {
  required String id,
  required DateTime anchor,
  required DateTime lastResolvedDate,
  DateTime? endDate,
  RecurrenceFrequency frequency = RecurrenceFrequency.weekly,
  String sourceID = _checkingID,
  String amount = '-19.98',
  String name = 'plan',
}) {
  state.addPlan(
    RecurringPlan(
      id: id,
      template: EntryTemplate(
        amount: Decimal.parse(amount),
        name: name,
        categoryID: _foodID,
        sourceID: sourceID,
      ),
      frequency: frequency,
      anchor: anchor,
      endDate: endDate,
      lastResolvedDate: lastResolvedDate,
    ),
  );
}

({Ledger ledger, AnalysisCache cache, AnalysisQueries queries}) _ready(
  LedgerState state, {
  DateTime? today,
}) {
  final ledger = Ledger(state: state);
  final cache = AnalysisCache(runner: syncComputeRunner);
  final queries = AnalysisQueries(
    ledger: ledger,
    cache: cache,
    today: today ?? _today,
  );
  addTearDown(() async {
    queries.dispose();
    cache.dispose();
  });
  return (ledger: ledger, cache: cache, queries: queries);
}

Future<void> _accept(AnalysisCache cache, Ledger ledger) async {
  for (var i = 0; i < 50 && cache.itemsSourceRevision != ledger.revision; i++) {
    await pumpEventQueue();
  }
}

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

void main() {
  test('equivalentReadsReuseAcrossNormalizedScopes', () async {
    final state = _baseState();
    _periodEntries(state);
    final setup = _ready(state);
    await _accept(setup.cache, setup.ledger);
    final queries = setup.queries;

    final first = queries.read(RegisterDaysQuery(window: _april()));
    expect(
      identical(
        queries.read(
          RegisterDaysQuery(
            window: DateRange(
              DateTime.utc(2027, 4, 1),
              DateTime.utc(2027, 5, 1),
            ),
          ),
        ),
        first,
      ),
      isTrue,
    );

    final scoped = queries.read(
      RegisterDaysQuery(window: _april(), sourceIDs: {_checkingID}),
    );
    expect(
      identical(
        queries.read(
          RegisterDaysQuery(
            window: _april(),
            sourceIDs: {_checkingID.toUpperCase(), _checkingID},
          ),
        ),
        scoped,
      ),
      isTrue,
    );
    expect(
      identical(
        queries.read(
          RegisterDaysQuery(window: _april(), kind: EntryKind.expense),
        ),
        queries.read(RegisterDaysQuery(window: _april())),
      ),
      isFalse,
    );

    final scope = {_checkingID, _savingsID};
    final weeksFirst = queries.read(
      WeeksQuery(window: _april(), sourceIDs: scope),
    );
    scope.remove(_savingsID);
    scope.add('99999999-9999-9999-9999-999999999999');
    expect(
      identical(
        queries.read(
          WeeksQuery(window: _april(), sourceIDs: {_checkingID, _savingsID}),
        ),
        weeksFirst,
      ),
      isTrue,
    );

    final recentFirst = queries.read(RecentQuery(limit: 2));
    expect(identical(queries.read(RecentQuery(limit: 2)), recentFirst), isTrue);
    expect(
      identical(queries.read(RecentQuery(limit: 3)), recentFirst),
      isFalse,
    );

    final cardFirst = queries.read(CardStatementQuery(accountID: _checkingID));
    expect(
      identical(
        queries.read(CardStatementQuery(accountID: _checkingID.toUpperCase())),
        cardFirst,
      ),
      isTrue,
    );
    expect(
      identical(
        queries.read(CardStatementQuery(accountID: _savingsID)),
        cardFirst,
      ),
      isFalse,
    );

    final window = DateRange(_today, _today.add(const Duration(days: 42)));
    expect(
      queries.read(UpcomingQuery()).value,
      queries.read(UpcomingQuery(window: window)).value,
    );
  });

  test('ledgerOnlyReadsComputeWhileMixedReadsStayPending', () async {
    final ledger = Ledger();
    ledger.commands.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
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
      today: _today,
    );
    addTearDown(() async {
      queries.dispose();
      cache.dispose();
    });

    runner.pending.last.complete(const []);
    await pumpEventQueue();
    final settled = queries.read(PeriodQuery(window: _april()));
    expect(settled.state, AnalysisQueryState.ready);

    ledger.commands.addEntry(
      Entry(
        id: 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',
        amount: Decimal.parse('-13.50'),
        name: 'lunch',
        sourceID: _checkingID,
        categoryID: _foodID,
        date: _today,
      ),
    );

    final pendingPeriod = queries.read(PeriodQuery(window: _april()));
    expect(pendingPeriod.state, AnalysisQueryState.loading);
    expect(pendingPeriod.value, settled.value);

    final pendingWeeks = queries.read(WeeksQuery(window: _april()));
    expect(pendingWeeks.state, AnalysisQueryState.loading);
    expect(pendingWeeks.value, isNull);

    final register = queries.read(RegisterDaysQuery(window: _april()));
    expect(register.state, AnalysisQueryState.ready);
    expect(register.sourceRevision, ledger.revision);
    expect(register.value, hasLength(1));
    expect(register.value!.single.expense, Decimal.parse('13.50'));

    expect(queries.read(RecentQuery()).state, AnalysisQueryState.ready);
    expect(queries.read(RecentQuery()).value, hasLength(1));

    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await pumpEventQueue();

    final updated = queries.read(PeriodQuery(window: _april()));
    expect(updated.state, AnalysisQueryState.ready);
    expect(updated.value?.spent, Decimal.parse('13.50'));
  });

  test('todayRolloverMovesDefaultReadsWithoutRunnerCall', () async {
    final state = _baseState();
    _expense(
      state,
      'f0000000-0000-0000-0000-000000000001',
      '-13.50',
      DateTime.utc(2027, 4, 7),
    );
    _expense(
      state,
      'f0000000-0000-0000-0000-000000000002',
      '-5.00',
      DateTime.utc(2027, 4, 9),
    );
    _addPlan(
      state,
      id: '11111111-aaaa-1111-aaaa-111111111111',
      anchor: DateTime.utc(2027, 4, 7),
      lastResolvedDate: DateTime.utc(2027, 3, 31),
      name: 'weekly',
    );
    final ledger = Ledger(state: state);
    final runner = _ManualRunner();
    final cache = AnalysisCache(runner: runner.call);
    final queries = AnalysisQueries(
      ledger: ledger,
      cache: cache,
      today: _today,
    );
    addTearDown(() async {
      queries.dispose();
      cache.dispose();
    });
    var notifications = 0;
    queries.addListener(() => notifications++);

    runner.pending.last.complete(Accounting.analysisItems(ledger.state));
    await pumpEventQueue();
    expect(notifications, 1);

    final before = queries.read(UpcomingQuery());
    expect(
      before.value!.any(
        (item) =>
            item is UpcomingPlan &&
            item.occurrence.date == DateTime.utc(2027, 4, 7),
      ),
      isTrue,
    );
    final calendarBefore = queries.read(CalendarDaysQuery(window: _april()));
    expect(
      calendarBefore.value!.any(
        (day) => day.date == DateTime.utc(2027, 4, 7) && day.plans.isNotEmpty,
      ),
      isTrue,
    );
    final weeksBefore = queries.read(WeeksQuery(window: _april()));
    final focusBefore = weeksBefore.value!.firstWhere(
      (week) => week.range.start == DateTime.utc(2027, 4, 5),
    );
    expect(
      focusBefore.effectiveWindow,
      DateRange(DateTime.utc(2027, 4, 5), DateTime.utc(2027, 4, 12)),
    );
    expect(focusBefore.spent, Decimal.parse('18.50'));
    expect(focusBefore.expenseItemCount, 2);

    queries.setToday(DateTime.utc(2027, 4, 8));
    expect(runner.calls, 1);
    expect(notifications, 2);

    final after = queries.read(UpcomingQuery());
    expect(after.state, AnalysisQueryState.ready);
    expect(
      after.value!.any(
        (item) =>
            item is UpcomingEntry &&
            item.record.entry.date == DateTime.utc(2027, 4, 7),
      ),
      isFalse,
    );
    expect(
      after.value!.any(
        (item) =>
            item is UpcomingPlan &&
            item.occurrence.date == DateTime.utc(2027, 4, 7),
      ),
      isFalse,
    );

    final calendarAfter = queries.read(CalendarDaysQuery(window: _april()));
    expect(
      calendarAfter.value!.any(
        (day) => day.date == DateTime.utc(2027, 4, 7) && day.plans.isNotEmpty,
      ),
      isFalse,
    );

    final weeksAfter = queries.read(WeeksQuery(window: _april()));
    final focusAfter = weeksAfter.value!.firstWhere(
      (week) => week.range.start == DateTime.utc(2027, 4, 5),
    );
    expect(
      focusAfter.effectiveWindow,
      DateRange(DateTime.utc(2027, 4, 5), DateTime.utc(2027, 4, 12)),
    );
    expect(focusAfter.spent, focusBefore.spent);
    expect(focusAfter.expenseItemCount, focusBefore.expenseItemCount);

    final register = queries.read(RegisterDaysQuery(window: _april()));
    expect(
      identical(register, queries.read(RegisterDaysQuery(window: _april()))),
      isTrue,
    );
  });

  test('queryFailuresAreIsolatedAndRetryRecovers', () async {
    final state = _baseState();
    _periodEntries(state);
    final setup = _ready(state);
    await _accept(setup.cache, setup.ledger);
    final queries = setup.queries;

    final reversed = DateRange(
      DateTime.utc(2027, 5, 1),
      DateTime.utc(2027, 4, 1),
    );
    final failed = queries.read(RegisterDaysQuery(window: reversed));
    expect(failed.state, AnalysisQueryState.failed);
    expect(failed.value, isNull);

    expect(
      queries.read(PeriodQuery(window: _april())).state,
      AnalysisQueryState.ready,
    );
    expect(queries.read(RecentQuery()).state, AnalysisQueryState.ready);
    expect(
      queries.read(WeeksQuery(window: _april())).state,
      AnalysisQueryState.ready,
    );

    expect(
      queries.read(RecentQuery(limit: -1)).state,
      AnalysisQueryState.failed,
    );

    await queries.retry();
    expect(
      queries.read(RegisterDaysQuery(window: reversed)).state,
      AnalysisQueryState.failed,
    );

    final recovered = queries.read(RegisterDaysQuery(window: _april()));
    expect(recovered.state, AnalysisQueryState.ready);
    expect(recovered.value, hasLength(5));

    final failedSearch = queries.read(
      SearchQuery(query: 'ramen', window: reversed),
    );
    expect(failedSearch.state, AnalysisQueryState.failed);
    expect(
      queries.read(SearchQuery(query: 'ramen')).state,
      AnalysisQueryState.ready,
    );
  });
}
