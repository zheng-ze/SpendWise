import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/search_query.dart';
import 'package:spendwise/ledger/analysis/search.dart';
import 'package:spendwise/ledger/analysis/summaries/register.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/format/money_format.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_model.dart';
import 'package:spendwise/ui/transactions/search/history_search_view_state.dart';

const _walletID = '11111111-1111-1111-1111-111111111111';
const _checkingID = '22222222-2222-2222-2222-222222222222';
const _foodID = '44444444-4444-4444-4444-444444444444';
const _salaryID = '55555555-5555-5555-5555-555555555555';
const _beansID = 'ABCDEF01-aaaa-4bbb-8ccc-0123456789ab';
const _lunchID = 'bbbbbbbb-0000-4000-8000-000000000002';
const _payID = 'bbbbbbbb-0000-4000-8000-000000000003';
const _unnamedID = 'bbbbbbbb-0000-4000-8000-000000000004';
const _transferID = 'bbbbbbbb-0000-4000-8000-000000000005';
const _today = '2027-06-01';
const _settleDelay = Duration(milliseconds: 1);
const _marchLabel = 'Mar 2027';
const _aprilLabel = 'Apr 2027';

TransactionCategory _category(String id, String name, CategoryKind kind) {
  return TransactionCategory(
    id: id,
    name: name,
    kind: kind,
    colorHex: '#000000',
    includeInAnalysis: true,
    parentID: null,
    symbol: 'tag',
  );
}

Entry _entry({
  required String id,
  required String amount,
  required String sourceID,
  required String categoryID,
  required int month,
  required int day,
  String name = '',
}) {
  return Entry(
    id: id,
    amount: Decimal.parse(amount),
    name: name,
    sourceID: sourceID,
    categoryID: categoryID,
    date: DateTime.utc(2027, month, day),
  );
}

Ledger _ledger() {
  final ledger = Ledger();
  ledger.commands.addAccount(
    Account(id: _walletID, name: 'Wallet', type: AccountType.cash),
  );
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addCategory(
    _category(_foodID, 'Groceries', CategoryKind.expense),
  );
  ledger.commands.addCategory(
    _category(_salaryID, 'Salary', CategoryKind.income),
  );
  final entries = [
    _entry(
      id: _beansID,
      amount: '-8.00',
      sourceID: _checkingID,
      categoryID: _foodID,
      month: 3,
      day: 5,
      name: 'Coffee beans',
    ),
    _entry(
      id: _lunchID,
      amount: '-12.00',
      sourceID: _walletID,
      categoryID: _foodID,
      month: 4,
      day: 10,
      name: 'Lunch',
    ),
    _entry(
      id: _payID,
      amount: '100.00',
      sourceID: _checkingID,
      categoryID: _salaryID,
      month: 4,
      day: 12,
      name: 'Pay',
    ),
    _entry(
      id: _unnamedID,
      amount: '-3.00',
      sourceID: _checkingID,
      categoryID: _foodID,
      month: 4,
      day: 20,
    ),
  ];
  entries.forEach(ledger.commands.addEntry);
  return ledger;
}

class _InjectedQueries extends AnalysisQueries {
  _InjectedQueries({required super.ledger, this.injected})
    : super(
        cache: AnalysisCache(runner: syncComputeRunner),
        today: DateTime.parse(_today),
      );

  AnalysisQueryResult<List<SearchMonth>>? injected;
  var retryCount = 0;
  var lastQuery = '';

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final fixed = query is SearchQuery ? injected : null;
    if (query case SearchQuery(query: final text)) lastQuery = text;
    return fixed as AnalysisQueryResult<T>? ?? super.read(query);
  }

  @override
  Future<void> retry() async {
    retryCount++;
    injected = null;
    notifyListeners();
  }
}

ProviderContainer _container(Ledger ledger, {_InjectedQueries? queries}) {
  final overrides = [
    ledgerProvider.overrideWithValue(ledger),
    clockProvider.overrideWithValue(() => DateTime.parse(_today)),
    analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
    if (queries != null) analysisQueriesProvider.overrideWith((ref) => queries),
  ];
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  return container;
}

SectionState<List<HistorySearchMonthGroup>> _stateOf(
  ProviderContainer container,
  String query,
) {
  final provider = historySearchViewModelProvider(query);
  container.listen(provider, (_, _) {});
  return container.read(provider).requireValue;
}

List<HistorySearchMonthGroup> _groupsOf(
  ProviderContainer container,
  String query,
) {
  return (_stateOf(
    container,
    query,
  ) as SectionReady<List<HistorySearchMonthGroup>>).value;
}

AnalysisQueryResult<List<SearchMonth>> _result(
  List<SearchMonth>? value, {
  AnalysisQueryState state = AnalysisQueryState.ready,
  required int? revision,
}) {
  return AnalysisQueryResult(
    value: value,
    state: state,
    sourceRevision: revision,
  );
}

void main() {
  group('historySearchViewModelProvider', () {
    test('matchesByEntryName', () {
      final container = _container(_ledger());

      final groups = _groupsOf(container, 'coffee');

      expect(groups.map((group) => group.monthLabel), [_marchLabel]);
      expect(groups.single.rows.single.entryId, _beansID.toLowerCase());
    });

    test('matchesByCategoryNameAcrossMonthsIgnoringCase', () {
      final container = _container(_ledger());

      final groups = _groupsOf(container, 'GROCER');

      expect(groups.map((group) => group.monthLabel), [
        _aprilLabel,
        _marchLabel,
      ]);
    });

    test('matchesByAccountName', () {
      final container = _container(_ledger());

      final groups = _groupsOf(container, 'wallet');

      expect(groups.single.monthLabel, _aprilLabel);
      expect(groups.single.rows.single.entryId, _lunchID);
    });

    test('groupsNewestFirstAndRowsNewestFirstWithinAGroup', () {
      final container = _container(_ledger());

      final groups = _groupsOf(container, '');

      expect(groups.map((group) => group.monthLabel), [
        _aprilLabel,
        _marchLabel,
      ]);
      expect(groups.first.rows.map((row) => row.entryId), [
        _unnamedID,
        _payID,
        _lunchID,
      ]);
    });

    test('groupTotalsEqualTheMatchesRegisterTotals', () {
      final ledger = _ledger();
      final container = _container(ledger);
      final complete = ledger.state.moneySources.keys.toSet();

      final groups = _groupsOf(container, '');

      for (final group in groups) {
        final month = searchEntries(ledger: ledger.state, query: '').firstWhere(
          (candidate) => candidate.matches.length == group.rows.length,
        );
        final totals = registerTotals(ledger.state, [
          for (final record in month.matches) record.entry,
        ], complete: complete);
        expect(group.income, totals.income);
        expect(group.expense, totals.expense);
        expect(group.net, totals.net);
      }
      expect(groups.first.income, Decimal.parse('100.00'));
      expect(groups.last.income, Decimal.zero);
    });

    test('rowsCarryTitleCaptionAndAmountLikeTheRegisterRow', () {
      final container = _container(_ledger());

      final april = _groupsOf(container, '').first;
      final unnamed = april.rows.first;
      final lunch = april.rows.last;

      expect(unnamed.title, 'Groceries');
      expect(unnamed.caption, 'Checking');
      expect(lunch.title, 'Lunch');
      expect(lunch.caption, 'Groceries / Wallet');
      expect(lunch.amount, Decimal.parse('-12.00'));
    });

    test('rowsCarryTheAmountKindOfTheEntry', () {
      final ledger = _ledger();
      ledger.commands.addEntry(
        Entry(
          id: _transferID,
          amount: Decimal.parse('-50.00'),
          name: 'Shuffle',
          sourceID: _checkingID,
          destinationID: _walletID,
          date: DateTime.utc(2027, 4, 15),
        ),
      );
      final container = _container(ledger);

      final rows = {
        for (final row in _groupsOf(container, '').first.rows) row.entryId: row,
      };

      expect(rows[_transferID]?.amountKind, AmountKind.transfer);
      expect(rows[_transferID]?.amount, Decimal.parse('50.00'));
      expect(rows[_lunchID]?.amountKind, AmountKind.expense);
      expect(rows[_payID]?.amountKind, AmountKind.income);
    });

    test('trimsTheQueryBeforeReading', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(ledger: ledger);
      final container = _container(ledger, queries: queries);

      _stateOf(container, '  coffee  ');

      expect(queries.lastQuery, 'coffee');
    });

    test('noMatchGivesAnEmptyReadyList', () {
      final container = _container(_ledger());

      final state = _stateOf(container, 'nothing matches this');

      expect(state, isA<SectionReady<List<HistorySearchMonthGroup>>>());
      expect(
        (state as SectionReady<List<HistorySearchMonthGroup>>).value,
        isEmpty,
      );
    });

    test('readyGroupsAreUnmodifiable', () {
      final container = _container(_ledger());

      final groups = _groupsOf(container, '');

      expect(groups.removeLast, throwsUnsupportedError);
      expect(groups.first.rows.removeLast, throwsUnsupportedError);
    });

    test('failureIsFailedAndRetryRecovers', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(
          null,
          state: AnalysisQueryState.failed,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);
      final provider = historySearchViewModelProvider('coffee');
      container.listen(provider, (_, _) {});
      expect(
        container.read(provider).requireValue,
        isA<SectionFailed<List<HistorySearchMonthGroup>>>(),
      );

      container.read(provider.notifier).retry();

      expect(queries.retryCount, 1);
      expect(
        container.read(provider).requireValue,
        isA<SectionReady<List<HistorySearchMonthGroup>>>(),
      );
    });

    test('staleRevisionIsPending', () {
      final ledger = _ledger();
      final stale = searchEntries(ledger: ledger.state, query: '');
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(stale, revision: ledger.revision - 1),
      );
      final container = _container(ledger, queries: queries);

      expect(
        _stateOf(container, ''),
        isA<SectionLoading<List<HistorySearchMonthGroup>>>(),
      );
    });

    test('loadingResultIsPending', () {
      final ledger = _ledger();
      final queries = _InjectedQueries(
        ledger: ledger,
        injected: _result(
          null,
          state: AnalysisQueryState.loading,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);

      expect(
        _stateOf(container, ''),
        isA<SectionLoading<List<HistorySearchMonthGroup>>>(),
      );
    });

    test('missingQueriesIsPending', () {
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      expect(
        _stateOf(container, ''),
        isA<SectionLoading<List<HistorySearchMonthGroup>>>(),
      );
    });

    test('retryIsInertAfterDisposal', () async {
      final ledger = _ledger();
      final queries = _InjectedQueries(ledger: ledger);
      final container = _container(ledger, queries: queries);
      final provider = historySearchViewModelProvider('');
      final subscription = container.listen(provider, (_, _) {});
      final viewModel = container.read(provider.notifier);
      subscription.close();
      await Future<void>.delayed(_settleDelay);

      viewModel.retry();

      expect(queries.retryCount, 0);
    });
  });

  group('HistorySearch value types', () {
    test('equalGroupsAreEqualAndHashEqually', () {
      HistorySearchMonthGroup group() => HistorySearchMonthGroup(
        monthLabel: _marchLabel,
        rows: [
          HistorySearchRow(
            entryId: _beansID,
            title: 'Coffee beans',
            caption: 'Groceries / Checking',
            amount: Decimal.parse('-8.00'),
            amountKind: AmountKind.expense,
          ),
        ],
        income: Decimal.zero,
        expense: Decimal.parse('8.00'),
        net: Decimal.parse('-8.00'),
      );

      expect(group(), group());
      expect(group().hashCode, group().hashCode);
    });
  });
}
