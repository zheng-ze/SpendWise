import 'package:analysis/queries/calendar_days_query.dart';
import 'package:analysis/queries/card_statement_query.dart';
import 'package:analysis/queries/period_query.dart';
import 'package:analysis/queries/recent_query.dart';
import 'package:analysis/queries/register_days_query.dart';
import 'package:analysis/queries/search_query.dart';
import 'package:analysis/queries/upcoming_query.dart';
import 'package:analysis/queries/weeks_query.dart';
import 'package:analysis/search.dart';
import 'package:analysis/summaries/upcoming.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

import 'support/evaluate.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _cardID = '55555555-5555-5555-5555-555555555555';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _payID = '44444444-4444-4444-4444-444444444444';
const _hiddenID = '66666666-6666-6666-6666-666666666666';
const _diningID = '77777777-7777-7777-7777-777777777777';
const _ramenID = '88888888-8888-8888-8888-888888888888';
const _flaggedID = '99999999-9999-9999-9999-999999999999';
const _planOneID = '11111111-aaaa-1111-aaaa-111111111111';
const _planTwoID = '22222222-bbbb-2222-bbbb-222222222222';
const _planThreeID = '33333333-cccc-3333-cccc-333333333333';

final _today = DateTime.utc(2027, 4, 7);

DateRange _april() =>
    DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1));

TransactionCategory _category(
  String id,
  String name, {
  CategoryKind kind = CategoryKind.expense,
  bool includeInAnalysis = true,
  String? parentID,
}) {
  return TransactionCategory(
    id: id,
    name: name,
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: includeInAnalysis,
    parentID: parentID,
    symbol: 'tag',
  );
}

LedgerState _baseState() {
  return LedgerState()
    ..addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    )
    ..addAccount(
      Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
    )
    ..addCategory(_category(_foodID, 'Food'))
    ..addCategory(_category(_payID, 'Pay', kind: CategoryKind.income));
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

void _pay(LedgerState state, String id, String amount, DateTime date) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: 'pay',
      sourceID: _checkingID,
      categoryID: _payID,
      date: date,
    ),
  );
}

void _transfer(
  LedgerState state,
  String id,
  String amount,
  DateTime date, {
  String destinationID = _savingsID,
  String name = 'save',
}) {
  state.addEntry(
    Entry(
      id: id,
      amount: Decimal.parse(amount),
      name: name,
      sourceID: _checkingID,
      destinationID: destinationID,
      date: date,
    ),
  );
}

void _periodEntries(LedgerState state) {
  const p = 'a0000000-0000-0000-0000-';
  _expense(state, '${p}000000000001', '-25.25', DateTime.utc(2027, 4, 1));
  _expense(state, '${p}000000000002', '-9.75', DateTime.utc(2027, 4, 4));
  _expense(state, '${p}000000000003', '-7.00', DateTime.utc(2027, 4, 5));
  _expense(state, '${p}000000000004', '-13.50', DateTime.utc(2027, 4, 7));
  _pay(state, '${p}000000000005', '70.00', DateTime.utc(2027, 4, 7));
  _transfer(state, '${p}000000000006', '22.00', DateTime.utc(2027, 4, 7));
  _expense(state, '${p}000000000007', '-3.00', DateTime.utc(2027, 4, 10));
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

void _addCard(LedgerState state, {int? statementDay = 10}) {
  state.addAccount(
    Account(
      id: _cardID,
      name: 'Card',
      type: AccountType.card,
      statementDay: statementDay,
    ),
  );
}

LedgerState _withArchivedExpense(LedgerState base, String id) {
  final archived = Entry(
    id: id,
    amount: Decimal.parse('-99.00'),
    name: 'archived',
    sourceID: _checkingID,
    categoryID: _foodID,
    date: DateTime.utc(2027, 4, 7),
  ).settingLifecycle(LifecycleState.archived);
  return LedgerState(
    moneySources: base.moneySources,
    entries: {...base.entries, id: archived},
    categories: base.categories,
  );
}

void main() {
  test('registerTotalsMatchPeriodFixtureAndHistoryEqualsSelectedDay', () {
    final state = _baseState();
    _periodEntries(state);

    final days = evaluate(
      RegisterDaysQuery(window: _april()),
      state,
      today: _today,
    );
    expect(days.map((day) => day.date), [
      DateTime.utc(2027, 4, 10),
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 5),
      DateTime.utc(2027, 4, 4),
      DateTime.utc(2027, 4, 1),
    ]);

    final seventh = days.firstWhere(
      (day) => day.date == DateTime.utc(2027, 4, 7),
    );
    expect(seventh.income, Decimal.parse('70.00'));
    expect(seventh.expense, Decimal.parse('13.50'));
    expect(seventh.net, Decimal.parse('56.50'));
    expect(seventh.moved, Decimal.parse('22.00'));

    final selected = evaluate(
      RegisterDaysQuery(
        window: DateRange(DateTime.utc(2027, 4, 7), DateTime.utc(2027, 4, 8)),
      ),
      state,
      today: _today,
    );
    expect(selected, hasLength(1));
    expect(selected.single.entries, seventh.entries);
    expect(selected.single.net, seventh.net);

    final empty = evaluate(
      RegisterDaysQuery(
        window: DateRange(DateTime.utc(2027, 4, 2), DateTime.utc(2027, 4, 3)),
      ),
      state,
      today: _today,
    );
    expect(empty, isEmpty);

    final future = evaluate(
      RegisterDaysQuery(
        window: DateRange(DateTime.utc(2027, 4, 10), DateTime.utc(2027, 4, 11)),
      ),
      state,
      today: _today,
    );
    expect(future, hasLength(1));
    expect(future.single.expense, Decimal.parse('3.00'));

    final scoped = evaluate(
      RegisterDaysQuery(window: _april(), sourceIDs: {_savingsID}),
      state,
      today: _today,
    );
    expect(scoped.map((day) => day.date), [DateTime.utc(2027, 4, 7)]);
    expect(scoped.single.moved, Decimal.parse('22.00'));
    expect(scoped.single.expense, Decimal.zero);
  });

  test('registerPreservesDaySectionsAccounting', () {
    final state = _baseState();
    const p = 'b0000000-0000-0000-0000-';
    _expense(state, '${p}000000000001', '-5.00', DateTime.utc(2027, 4, 2));
    _expense(
      state,
      '${p}000000000002',
      '-10.00',
      DateTime.utc(2027, 4, 2),
      includeInAnalysis: false,
    );
    state.addCategory(_category(_hiddenID, 'Hidden', includeInAnalysis: false));
    _expense(
      state,
      '${p}000000000003',
      '-6.00',
      DateTime.utc(2027, 4, 3),
      categoryID: _hiddenID,
    );
    state.addEntry(
      Entry(
        id: '${p}000000000004',
        amount: Decimal.parse('100.00'),
        name: 'Opening balance',
        sourceID: _checkingID,
        date: DateTime.utc(2027, 4, 3),
        includeInAnalysis: false,
        systemKind: SystemEntryKind.openingBalance,
      ),
    );
    state.addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    _transfer(
      state,
      '${p}000000000005',
      '40.00',
      DateTime.utc(2027, 4, 4),
      destinationID: _flaggedID,
      name: 'set aside',
    );

    final days = evaluate(
      RegisterDaysQuery(window: _april()),
      state,
      today: _today,
    );
    DateTime day(int d) => DateTime.utc(2027, 4, d);
    final second = days.firstWhere((item) => item.date == day(2));
    expect(second.entries, hasLength(2));
    expect(second.expense, Decimal.parse('5.00'));

    final third = days.firstWhere((item) => item.date == day(3));
    expect(third.entries, hasLength(2));
    expect(third.expense, Decimal.parse('6.00'));
    expect(third.income, Decimal.zero);

    final fourth = days.firstWhere((item) => item.date == day(4));
    expect(fourth.expense, Decimal.parse('40.00'));
    expect(fourth.moved, Decimal.parse('40.00'));

    final period = evaluate(
      PeriodQuery(window: _april()),
      state,
      today: _today,
    );
    expect(period.spent, Decimal.parse('45.00'));

    final transfers = evaluate(
      RegisterDaysQuery(window: _april(), kind: EntryKind.transfer),
      state,
      today: _today,
    );
    expect(transfers, hasLength(1));
    expect(transfers.single.date, DateTime.utc(2027, 4, 4));
  });

  test('recentOrdersNewestFirstAndAppliesLimit', () {
    final state = _baseState();
    const p = 'c0000000-0000-0000-0000-';
    _expense(state, '${p}000000000001', '-25.25', DateTime.utc(2027, 4, 1));
    _expense(state, '${p}000000000002', '-7.00', DateTime.utc(2027, 4, 5));
    _expense(
      state,
      '${p}000000000003',
      '-13.50',
      DateTime.utc(2027, 4, 7),
      name: 'first',
    );
    _expense(
      state,
      '${p}000000000004',
      '-2.00',
      DateTime.utc(2027, 4, 7),
      name: 'second',
    );
    _pay(state, '${p}000000000005', '70.00', DateTime.utc(2027, 4, 7));
    _expense(
      state,
      '${p}000000000006',
      '-3.00',
      DateTime.utc(2027, 4, 8),
      name: 'tomorrow',
    );

    final recent = evaluate(RecentQuery(), state, today: _today);
    expect(recent.map((record) => record.entry.name), [
      'pay',
      'second',
      'first',
      'expense',
    ]);

    final pair = evaluate(RecentQuery(limit: 2), state, today: _today);
    expect(pair.map((record) => record.entry.name), ['pay', 'second']);

    final all = evaluate(RecentQuery(limit: 10), state, today: _today);
    expect(all, hasLength(5));
    expect(all.any((record) => record.entry.name == 'tomorrow'), isFalse);

    expect(evaluate(RecentQuery(limit: 0), state, today: _today), isEmpty);

    expect(
      () => evaluate(RecentQuery(limit: -1), state, today: _today),
      throwsArgumentError,
    );
    expect(evaluate(RecentQuery(), state, today: _today), hasLength(4));
  });

  test('recentKeepsSameDayOrderAfterArchiveAndRestore', () {
    final state = _baseState();
    for (final n in [1, 2]) {
      _expense(
        state,
        'c0000000-0000-0000-0000-00000000000$n',
        '-1.00',
        DateTime.utc(2027, 4, 7),
        name: 'same-day',
      );
    }
    List<String> ids() => evaluate(
      RecentQuery(),
      state,
      today: _today,
    ).map((record) => record.entry.id).toList();
    final before = ids();

    state.archiveEntry('c0000000-0000-0000-0000-000000000001');
    state.restoreEntry('c0000000-0000-0000-0000-000000000001');

    expect(ids(), before);
  });

  test('searchMatchesNamesAcrossScopes', () {
    final state = _baseState()
      ..addCategory(_category(_diningID, 'Dining'))
      ..addCategory(_category(_ramenID, 'Ramen', parentID: _diningID));
    const p = 'd0000000-0000-0000-0000-';
    _expense(
      state,
      '${p}000000000001',
      '-18.00',
      DateTime.utc(2027, 4, 7),
      categoryID: _ramenID,
      name: 'Ramen night',
    );
    _expense(
      state,
      '${p}000000000002',
      '-30.00',
      DateTime.utc(2027, 4, 6),
      name: 'Groceries',
    );
    state.addEntry(
      Entry(
        id: '${p}000000000003',
        amount: Decimal.parse('2000.00'),
        name: 'Paycheck',
        sourceID: _checkingID,
        categoryID: _payID,
        date: DateTime.utc(2027, 4, 7),
      ),
    );
    _transfer(
      state,
      '${p}000000000004',
      '100.00',
      DateTime.utc(2027, 4, 5),
      name: 'rent buffer',
    );
    _expense(
      state,
      '${p}000000000005',
      '-15.00',
      DateTime.utc(2027, 3, 20),
      categoryID: _ramenID,
      name: 'Old ramen',
    );
    List<SearchMonth> search(SearchQuery query) =>
        evaluate(query, state, today: _today);

    final ramen = search(SearchQuery(query: 'ramen'));
    expect(ramen, hasLength(2));
    expect(ramen[0].month, const YearMonth(2027, 4));
    expect(ramen[1].month, const YearMonth(2027, 3));
    expect(ramen[0].expense, Decimal.parse('18.00'));

    expect(SearchQuery(query: '  RAMEN '), SearchQuery(query: 'ramen'));

    final parent = search(SearchQuery(query: 'dining'));
    expect(
      parent.expand((month) => month.matches).map((r) => r.entry.name),
      containsAll(['Ramen night', 'Old ramen']),
    );

    final source = search(SearchQuery(query: 'checking'));
    expect(source.expand((month) => month.matches), hasLength(5));

    final destination = search(SearchQuery(query: 'savings'));
    expect(destination.single.matches.single.entry.name, 'rent buffer');

    final blank = search(SearchQuery(query: '   '));
    expect(blank.expand((month) => month.matches), hasLength(5));

    final ranged = search(SearchQuery(query: 'ramen', window: _april()));
    expect(ranged, hasLength(1));
    expect(ranged.single.month, const YearMonth(2027, 4));

    final transfers = search(
      SearchQuery(query: '  ', kind: EntryKind.transfer),
    );
    expect(transfers.single.matches.single.entry.name, 'rent buffer');

    final none = search(SearchQuery(query: 'ramen', sourceIDs: {_savingsID}));
    expect(none, isEmpty);
  });

  test('upcomingMergesKindsWithTieOrderAndCursorRules', () {
    final state = _baseState();
    _addCard(state);
    const p = 'e0000000-0000-0000-0000-';
    _expense(
      state,
      '${p}000000000001',
      '-20.00',
      DateTime.utc(2027, 4, 10),
      name: 'concert',
    );
    _expense(
      state,
      '${p}000000000002',
      '-13.50',
      DateTime.utc(2027, 4, 7),
      name: 'today entry',
    );
    _addPlan(
      state,
      id: _planOneID,
      anchor: DateTime.utc(2027, 4, 12),
      lastResolvedDate: DateTime.utc(2027, 4, 12),
      name: 'cursor at anchor',
    );
    _addPlan(
      state,
      id: _planTwoID,
      anchor: DateTime.utc(2027, 4, 9),
      lastResolvedDate: DateTime.utc(2027, 4, 2),
      name: 'cursor before anchor',
    );
    _addPlan(
      state,
      id: '44444444-dddd-4444-dddd-444444444444',
      anchor: DateTime.utc(2027, 4, 10),
      lastResolvedDate: DateTime.utc(2027, 4, 3),
      name: 'tie plan',
    );
    _expense(
      state,
      OccurrenceID.make(_planTwoID, DateTime.utc(2027, 4, 16)),
      '-19.98',
      DateTime.utc(2027, 4, 16),
      name: 'recorded occurrence',
    );
    _addPlan(
      state,
      id: _planThreeID,
      anchor: DateTime.utc(2027, 3, 20),
      lastResolvedDate: DateTime.utc(2027, 3, 20),
      frequency: RecurrenceFrequency.monthly,
      name: 'monthly',
    );
    _expense(
      state,
      '${p}000000000003',
      '-1.00',
      DateTime.utc(2027, 4, 20),
      name: 'edge',
    );

    final window = DateRange(
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 20),
    );
    final items = evaluate(UpcomingQuery(window: window), state, today: _today);

    bool hasEntry(List<UpcomingItem> list, String name) => list.any(
      (item) => item is UpcomingEntry && item.record.entry.name == name,
    );
    List<DateTime> planDates(List<UpcomingItem> list, String planID) => list
        .whereType<UpcomingPlan>()
        .where((plan) => plan.occurrence.planID == planID)
        .map((plan) => plan.occurrence.date)
        .toList();

    expect(hasEntry(items, 'today entry'), isFalse);
    final plans = items.whereType<UpcomingPlan>().toList();
    expect(
      plans.any((plan) => plan.occurrence.date == DateTime.utc(2027, 4, 12)),
      isFalse,
    );
    expect(planDates(items, _planTwoID), [DateTime.utc(2027, 4, 9)]);
    expect(planDates(items, _planOneID), [DateTime.utc(2027, 4, 19)]);
    expect(hasEntry(items, 'recorded occurrence'), isTrue);
    expect(
      items.any(
        (item) =>
            item is UpcomingPlan &&
            item.occurrence.date == DateTime.utc(2027, 4, 20),
      ),
      isFalse,
    );
    expect(hasEntry(items, 'edge'), isFalse);

    final widenedWindow = DateRange(
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 21),
    );
    final widened = evaluate(
      UpcomingQuery(window: widenedWindow),
      state,
      today: _today,
    );
    expect(planDates(widened, _planThreeID), [DateTime.utc(2027, 4, 20)]);
    expect(hasEntry(widened, 'edge'), isTrue);

    final tenth = items
        .where((item) => item.date == DateTime.utc(2027, 4, 10))
        .toList();
    expect(tenth.map((item) => item.runtimeType), [
      UpcomingStatement,
      UpcomingPlan,
      UpcomingEntry,
    ]);

    final scoped = evaluate(
      UpcomingQuery(window: window, sourceIDs: {_savingsID}),
      state,
      today: _today,
    );
    expect(scoped, isEmpty);
  });

  test('upcomingStatementUsesClosingCycleOnCutDay', () {
    final state = _baseState();
    _addCard(state);
    const p = 'f0000000-0000-0000-0000-';
    state.addEntry(
      Entry(
        id: '${p}000000000001',
        amount: Decimal.parse('-50.00'),
        name: 'card charge',
        sourceID: _cardID,
        categoryID: _foodID,
        date: DateTime.utc(2027, 4, 5),
      ),
    );
    _transfer(
      state,
      '${p}000000000002',
      '20.00',
      DateTime.utc(2027, 4, 6),
      destinationID: _cardID,
      name: 'repayment',
    );
    state.addEntry(
      Entry(
        id: '${p}000000000003',
        amount: Decimal.parse('-5.00'),
        name: 'cut-day charge',
        sourceID: _cardID,
        categoryID: _foodID,
        date: DateTime.utc(2027, 4, 10),
      ),
    );
    const archivedID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    state.addAccount(
      Account(
        id: archivedID,
        name: 'Archived',
        type: AccountType.card,
        statementDay: 10,
      ),
    );
    state.deleteAccount(archivedID);
    state.addAccount(
      Account(
        id: 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
        name: 'No cut',
        type: AccountType.card,
      ),
    );

    List<UpcomingStatement> statements(UpcomingQuery query, DateTime today) =>
        evaluate(
          query,
          state,
          today: today,
        ).whereType<UpcomingStatement>().toList();

    final upcoming = statements(UpcomingQuery(), _today);
    expect(upcoming, hasLength(1));
    expect(upcoming.single.date, DateTime.utc(2027, 4, 10));
    expect(upcoming.single.cycleAmount, Decimal.parse('50.00'));

    final closing = statements(UpcomingQuery(), DateTime.utc(2027, 4, 10));
    expect(closing, hasLength(1));
    expect(closing.single.date, DateTime.utc(2027, 4, 10));
    expect(closing.single.cycleAmount, Decimal.parse('50.00'));

    final cardScoped = statements(UpcomingQuery(sourceIDs: {_cardID}), _today);
    expect(cardScoped, hasLength(1));
    expect(cardScoped.single.date, DateTime.utc(2027, 4, 10));
    expect(cardScoped.single.cycleAmount, Decimal.parse('50.00'));
    expect(statements(UpcomingQuery(sourceIDs: <String>{}), _today), isEmpty);
    expect(
      statements(UpcomingQuery(sourceIDs: {_checkingID}), _today),
      isEmpty,
    );
  });

  test('registerSkipsEntriesThatAreNotActive', () {
    final state = _baseState();
    _expense(state, 'a0000000-0000-0000-0000-000000000001', '-5', _today);
    final ledger = _withArchivedExpense(
      state,
      'a0000000-0000-0000-0000-000000000002',
    );

    final days = evaluate(
      RegisterDaysQuery(window: _april()),
      ledger,
      today: _today,
    );

    expect(days.single.entries.single.entry.amount, Decimal.parse('-5'));
  });

  test('weeksScopedReadSkipsEntriesThatAreNotActive', () {
    final state = _baseState();
    _expense(state, 'a0000000-0000-0000-0000-000000000001', '-5', _today);
    final ledger = _withArchivedExpense(
      state,
      'a0000000-0000-0000-0000-000000000002',
    );

    final weeks = evaluate(
      WeeksQuery(window: _april(), sourceIDs: {_checkingID}),
      ledger,
      today: _today,
    );

    expect(weeks.fold(0, (sum, week) => sum + week.expenseItemCount), 1);
    expect(
      weeks.fold(Decimal.zero, (sum, week) => sum + week.spent),
      Decimal.parse('5'),
    );
  });

  test('calendarSkipsInactiveOutOfScopeAndOutOfRangeEntries', () {
    final state = _baseState();
    _expense(state, 'a0000000-0000-0000-0000-000000000001', '-5', _today);
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000003',
      '-6',
      DateTime.utc(2027, 4, 8),
      sourceID: _savingsID,
    );
    _expense(
      state,
      'a0000000-0000-0000-0000-000000000004',
      '-7',
      DateTime.utc(2027, 3, 8),
    );
    final ledger = _withArchivedExpense(
      state,
      'a0000000-0000-0000-0000-000000000002',
    );

    final calendar = evaluate(
      CalendarDaysQuery(window: _april(), sourceIDs: {_checkingID}),
      ledger,
      today: _today,
    );

    expect(calendar.single.date, _today);
    expect(calendar.single.entries.single.entry.amount, Decimal.parse('-5'));
  });

  test('upcomingOmitsStatementsCuttingOutsideTheWindow', () {
    final state = _baseState();
    _addCard(state);

    final items = evaluate(
      UpcomingQuery(
        window: DateRange(DateTime.utc(2027, 4, 11), DateTime.utc(2027, 5, 10)),
      ),
      state,
      today: _today,
    );

    expect(items.whereType<UpcomingStatement>(), isEmpty);
  });

  test('weeksTotalAcrossMonthBoundaryWithCounts', () {
    final state = _baseState();
    const p = 'a0000000-0000-0000-0000-';
    _expense(state, '${p}000000000001', '-4.50', DateTime.utc(2027, 3, 31));
    _expense(state, '${p}000000000002', '-25.25', DateTime.utc(2027, 4, 1));
    _expense(state, '${p}000000000003', '-9.75', DateTime.utc(2027, 4, 4));
    _expense(state, '${p}000000000004', '-7.00', DateTime.utc(2027, 4, 5));
    _expense(state, '${p}000000000005', '-13.50', DateTime.utc(2027, 4, 7));
    _expense(state, '${p}000000000006', '-3.00', DateTime.utc(2027, 4, 10));
    _expense(state, '${p}000000000007', '-6.00', DateTime.utc(2027, 4, 15));
    _expense(state, '${p}000000000008', '-8.00', DateTime.utc(2027, 5, 1));

    final weeks = evaluate(WeeksQuery(window: _april()), state, today: _today);
    expect(weeks.map((week) => week.range), [
      DateRange(DateTime.utc(2027, 3, 29), DateTime.utc(2027, 4, 5)),
      DateRange(DateTime.utc(2027, 4, 5), DateTime.utc(2027, 4, 12)),
      DateRange(DateTime.utc(2027, 4, 12), DateTime.utc(2027, 4, 19)),
      DateRange(DateTime.utc(2027, 4, 19), DateTime.utc(2027, 4, 26)),
      DateRange(DateTime.utc(2027, 4, 26), DateTime.utc(2027, 5, 3)),
    ]);

    final first = weeks[0];
    expect(first.spent, Decimal.parse('39.50'));
    expect(first.expenseItemCount, 3);
    expect(
      first.effectiveWindow,
      DateRange(DateTime.utc(2027, 3, 29), DateTime.utc(2027, 4, 5)),
    );

    final second = weeks[1];
    expect(second.spent, Decimal.parse('23.50'));
    expect(second.expenseItemCount, 3);
    expect(
      second.effectiveWindow,
      DateRange(DateTime.utc(2027, 4, 5), DateTime.utc(2027, 4, 12)),
    );

    final future = weeks[2];
    expect(future.spent, Decimal.parse('6.00'));
    expect(future.expenseItemCount, 1);
    expect(
      future.effectiveWindow,
      DateRange(DateTime.utc(2027, 4, 12), DateTime.utc(2027, 4, 19)),
    );

    final closing = weeks[4];
    expect(closing.spent, Decimal.parse('8.00'));
    expect(closing.expenseItemCount, 1);
    expect(
      closing.effectiveWindow,
      DateRange(DateTime.utc(2027, 4, 26), DateTime.utc(2027, 5, 3)),
    );

    final period = evaluate(
      PeriodQuery(window: _april()),
      state,
      today: _today,
    );
    expect(period.spent, Decimal.parse('64.50'));

    final scoped = evaluate(
      WeeksQuery(window: _april(), sourceIDs: {_savingsID}),
      state,
      today: _today,
    );
    expect(scoped[0].spent, Decimal.zero);
    expect(scoped[0].expenseItemCount, 0);

    final none = evaluate(
      WeeksQuery(window: _april(), sourceIDs: {}),
      state,
      today: _today,
    );
    expect(none.every((week) => week.spent == Decimal.zero), isTrue);

    final yearWeeks = evaluate(
      WeeksQuery(
        window: DateRange(
          DateTime.utc(2026, 12, 28),
          DateTime.utc(2027, 1, 11),
        ),
      ),
      state,
      today: _today,
    );
    expect(yearWeeks.map((week) => week.range), [
      DateRange(DateTime.utc(2026, 12, 28), DateTime.utc(2027, 1, 4)),
      DateRange(DateTime.utc(2027, 1, 4), DateTime.utc(2027, 1, 11)),
    ]);
  });

  test('boundaryWeeksMatchAcrossAdjacentMonthReads', () {
    final state = _baseState();
    const p = 'b0000000-0000-0000-0000-';
    _expense(state, '${p}000000000001', '-4.50', DateTime.utc(2027, 3, 31));
    _expense(state, '${p}000000000002', '-5.00', DateTime.utc(2027, 4, 2));
    _expense(state, '${p}000000000003', '-11.00', DateTime.utc(2027, 4, 28));
    _expense(state, '${p}000000000004', '-8.00', DateTime.utc(2027, 5, 1));

    final april = evaluate(WeeksQuery(window: _april()), state, today: _today);
    final opening = april.firstWhere(
      (week) => week.range.start == DateTime.utc(2027, 3, 29),
    );
    expect(opening.spent, Decimal.parse('9.50'));
    expect(opening.expenseItemCount, 2);
    final closing = april.firstWhere(
      (week) => week.range.start == DateTime.utc(2027, 4, 26),
    );
    expect(closing.spent, Decimal.parse('19.00'));
    expect(closing.expenseItemCount, 2);

    final march = evaluate(
      WeeksQuery(
        window: DateRange(DateTime.utc(2027, 3, 1), DateTime.utc(2027, 4, 1)),
      ),
      state,
      today: _today,
    );
    final marchClosing = march.last;
    expect(marchClosing.range, opening.range);
    expect(marchClosing.effectiveWindow, opening.effectiveWindow);
    expect(marchClosing.spent, opening.spent);
    expect(marchClosing.expenseItemCount, opening.expenseItemCount);

    final may = evaluate(
      WeeksQuery(
        window: DateRange(DateTime.utc(2027, 5, 1), DateTime.utc(2027, 6, 1)),
      ),
      state,
      today: _today,
    );
    final mayOpening = may.first;
    expect(mayOpening.range, closing.range);
    expect(mayOpening.effectiveWindow, closing.effectiveWindow);
    expect(mayOpening.spent, closing.spent);
    expect(mayOpening.expenseItemCount, closing.expenseItemCount);
  });

  test('calendarMarksRecordedAndPlannedDays', () {
    final state = _baseState();
    const p = 'a0000000-0000-0000-0000-';
    _expense(state, '${p}000000000001', '-25.25', DateTime.utc(2027, 4, 1));
    _expense(
      state,
      '${p}000000000002',
      '-13.50',
      DateTime.utc(2027, 4, 7),
      name: 'first',
    );
    _expense(
      state,
      '${p}000000000003',
      '-2.00',
      DateTime.utc(2027, 4, 7),
      name: 'second',
    );
    _expense(
      state,
      '${p}000000000004',
      '-3.00',
      DateTime.utc(2027, 4, 10),
      name: 'future',
    );
    _addPlan(
      state,
      id: _planOneID,
      anchor: DateTime.utc(2027, 4, 7),
      lastResolvedDate: DateTime.utc(2027, 4, 1),
      name: 'weekly',
    );
    _addPlan(
      state,
      id: _planTwoID,
      anchor: DateTime.utc(2027, 4, 7),
      lastResolvedDate: DateTime.utc(2027, 4, 1),
      name: 'second weekly',
    );
    _addPlan(
      state,
      id: _planThreeID,
      anchor: DateTime.utc(2027, 3, 1),
      lastResolvedDate: DateTime.utc(2027, 3, 1),
      endDate: DateTime.utc(2027, 4, 2),
      name: 'ended',
    );
    _expense(
      state,
      OccurrenceID.make(_planOneID, DateTime.utc(2027, 4, 14)),
      '-19.98',
      DateTime.utc(2027, 4, 14),
      name: 'recorded occurrence',
    );

    final calendar = evaluate(
      CalendarDaysQuery(window: _april()),
      state,
      today: _today,
    );
    expect(calendar.map((day) => day.date), [
      DateTime.utc(2027, 4, 1),
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 10),
      DateTime.utc(2027, 4, 14),
      DateTime.utc(2027, 4, 21),
      DateTime.utc(2027, 4, 28),
    ]);

    final seventh = calendar.firstWhere(
      (day) => day.date == DateTime.utc(2027, 4, 7),
    );
    expect(seventh.entries, hasLength(2));
    expect(seventh.entries.first.entry.name, 'second');
    expect(seventh.plans, hasLength(2));
    expect(seventh.plans.map((plan) => plan.planID), [_planOneID, _planTwoID]);

    final tenth = calendar.firstWhere(
      (day) => day.date == DateTime.utc(2027, 4, 10),
    );
    expect(tenth.entries.single.entry.name, 'future');

    final fourteenth = calendar.firstWhere(
      (day) => day.date == DateTime.utc(2027, 4, 14),
    );
    expect(fourteenth.entries.single.entry.name, 'recorded occurrence');
    expect(
      fourteenth.plans.where((plan) => plan.planID == _planOneID),
      isEmpty,
    );

    expect(
      calendar
          .expand((day) => day.plans)
          .any((plan) => plan.planID == _planThreeID),
      isFalse,
    );
  });

  test('resultsAreImmutableAndResolveMetadata', () {
    final state = _baseState();
    _periodEntries(state);

    final days = evaluate(
      RegisterDaysQuery(window: _april()),
      state,
      today: _today,
    );
    expect(
      () => days.first.entries.add(days.first.entries.single),
      throwsUnsupportedError,
    );
    final record = days.first.entries.single;
    expect(record.category?.name, 'Food');
    expect(record.sourceName, 'Checking');

    final recent = evaluate(RecentQuery(), state, today: _today);
    expect(() => recent.add(recent.first), throwsUnsupportedError);

    final search = evaluate(SearchQuery(query: 'pay'), state, today: _today);
    expect(search.single.matches.single.destinationName, isNull);

    final weeks = evaluate(WeeksQuery(window: _april()), state, today: _today);
    expect(weeks.clear, throwsUnsupportedError);

    final calendar = evaluate(
      CalendarDaysQuery(window: _april()),
      state,
      today: _today,
    );
    expect(calendar.clear, throwsUnsupportedError);
  });

  test('equivalentQueriesNormalizeToEqualScopesAndWindows', () {
    final first = RegisterDaysQuery(window: _april());
    expect(
      RegisterDaysQuery(
        window: DateRange(
          DateTime.utc(2027, 4, 1, 9),
          DateTime.utc(2027, 5, 1),
        ),
      ),
      first,
    );

    final scoped = RegisterDaysQuery(
      window: _april(),
      sourceIDs: {_checkingID},
    );
    expect(
      RegisterDaysQuery(
        window: _april(),
        sourceIDs: {_checkingID.toUpperCase(), _checkingID},
      ),
      scoped,
    );
    expect(
      RegisterDaysQuery(window: _april(), kind: EntryKind.expense),
      isNot(first),
    );

    final scope = {_checkingID, _savingsID};
    final weeks = WeeksQuery(window: _april(), sourceIDs: scope);
    scope
      ..remove(_savingsID)
      ..add(_flaggedID);
    expect(
      WeeksQuery(window: _april(), sourceIDs: {_checkingID, _savingsID}),
      weeks,
    );

    expect(RecentQuery(limit: 2), RecentQuery(limit: 2));
    expect(RecentQuery(limit: 3), isNot(RecentQuery(limit: 2)));

    final calendar = CalendarDaysQuery(window: _april());
    expect(CalendarDaysQuery(window: _april()), calendar);
    expect(
      CalendarDaysQuery(window: _april(), sourceIDs: {_checkingID}),
      isNot(calendar),
    );

    final upcoming = UpcomingQuery(window: _april());
    expect(UpcomingQuery(window: _april()), upcoming);
    expect(UpcomingQuery(sourceIDs: {_checkingID}), isNot(UpcomingQuery()));
    expect(UpcomingQuery(), isNot(upcoming));

    final card = CardStatementQuery(accountID: _checkingID);
    expect(CardStatementQuery(accountID: _checkingID.toUpperCase()), card);
    expect(CardStatementQuery(accountID: _savingsID), isNot(card));
  });

  test('defaultUpcomingWindowSpansFortyTwoDaysFromToday', () {
    final state = _baseState();
    _periodEntries(state);
    final window = DateRange(_today, _today.add(const Duration(days: 42)));

    expect(
      evaluate(UpcomingQuery(), state, today: _today),
      evaluate(UpcomingQuery(window: window), state, today: _today),
    );
  });

  test('queriesOverReversedWindowsThrow', () {
    final state = _baseState();
    _periodEntries(state);
    final reversed = DateRange(
      DateTime.utc(2027, 5, 1),
      DateTime.utc(2027, 4, 1),
    );

    expect(
      () => evaluate(RegisterDaysQuery(window: reversed), state, today: _today),
      throwsA(anything),
    );
    expect(
      () => evaluate(
        SearchQuery(query: 'ramen', window: reversed),
        state,
        today: _today,
      ),
      throwsA(anything),
    );
  });

  test('negativeTransferPlanProjectsAsResolved', () {
    final state = _baseState();
    const planID = '99999999-aaaa-4444-aaaa-aaaaaaaaaaaa';
    final occurrence = DateTime.utc(2027, 4, 9);
    state.addPlan(
      RecurringPlan(
        id: planID,
        template: EntryTemplate(
          amount: Decimal.parse('-10'),
          name: 'sweep',
          sourceID: _checkingID,
          destinationID: _savingsID,
        ),
        frequency: RecurrenceFrequency.weekly,
        anchor: occurrence,
        lastResolvedDate: DateTime.utc(2027, 4, 2),
      ),
    );

    final window = DateRange(
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 20),
    );
    final upcoming =
        evaluate(
          UpcomingQuery(window: window),
          state,
          today: _today,
        ).whereType<UpcomingPlan>().singleWhere(
          (item) =>
              item.occurrence.planID == planID &&
              item.occurrence.date == occurrence,
        );
    final projected = upcoming.occurrence.projected.entry;
    expect(projected.sourceID, _savingsID);
    expect(projected.destinationID, _checkingID);
    expect(projected.amount, Decimal.parse('10'));

    final calendar = evaluate(
      CalendarDaysQuery(window: _april()),
      state,
      today: _today,
    );
    final day = calendar.firstWhere((item) => item.date == occurrence);
    final planned = day.plans.singleWhere((item) => item.planID == planID);
    expect(planned.projected.entry, projected);

    state.resolvePlans(DateTime.utc(2027, 4, 10));
    final materialized = state.entries[OccurrenceID.make(planID, occurrence)]!;
    expect(materialized.sourceID, projected.sourceID);
    expect(materialized.destinationID, projected.destinationID);
    expect(materialized.amount, projected.amount);
    expect(materialized, projected);
  });

  test('unresolvablePlansAreAbsentFromUpcomingAndCalendar', () {
    final state = _baseState();
    const pocketID = '33333333-3333-3333-3333-333333333333';
    final occurrence = DateTime.utc(2027, 4, 9);
    state.addPocket(SubPocket(id: pocketID, name: 'Bills'), _checkingID);
    for (final (id, sourceID) in [
      (_planOneID, _checkingID),
      (_planThreeID, pocketID),
    ]) {
      _addPlan(
        state,
        id: id,
        anchor: occurrence,
        lastResolvedDate: DateTime.utc(2027, 4, 2),
        amount: '-5',
        sourceID: sourceID,
      );
    }
    state.addPlan(
      RecurringPlan(
        id: _planTwoID,
        template: EntryTemplate(
          amount: Decimal.zero,
          name: 'zero',
          sourceID: _checkingID,
        ),
        frequency: RecurrenceFrequency.weekly,
        anchor: occurrence,
        lastResolvedDate: DateTime.utc(2027, 4, 2),
      ),
    );
    state.deletePocket(pocketID);

    final window = DateRange(
      DateTime.utc(2027, 4, 7),
      DateTime.utc(2027, 4, 20),
    );
    final upcomingIDs = evaluate(
      UpcomingQuery(window: window),
      state,
      today: _today,
    ).whereType<UpcomingPlan>().map((item) => item.occurrence.planID).toSet();
    expect(upcomingIDs, {_planOneID});

    final calendar = evaluate(
      CalendarDaysQuery(window: _april()),
      state,
      today: _today,
    );
    final day = calendar.firstWhere((item) => item.date == occurrence);
    expect(day.plans.map((item) => item.planID), [_planOneID]);
  });

  test('ineligibleCardIsNull', () {
    final state = _baseState();
    _periodEntries(state);
    _addCard(state, statementDay: null);

    expect(
      evaluate(
        CardStatementQuery(accountID: _checkingID),
        state,
        today: _today,
      ),
      isNull,
    );
    expect(
      evaluate(
        CardStatementQuery(accountID: '00000000-0000-0000-0000-000000000000'),
        state,
        today: _today,
      ),
      isNull,
    );
    expect(
      evaluate(CardStatementQuery(accountID: _cardID), state, today: _today),
      isNull,
    );
  });
}
