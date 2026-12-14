import 'package:domain/domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/providers.dart';
import 'package:spendwise/ledger/analysis/analysis_query.dart';
import 'package:spendwise/ledger/analysis/analysis_query_result.dart';
import 'package:spendwise/ledger/analysis/queries/biggest_entries_query.dart';
import 'package:spendwise/ledger/analysis/queries/by_account_query.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ledger/analysis_cache.dart';
import 'package:spendwise/ledger/analysis_queries.dart';
import 'package:spendwise/ledger/ledger.dart';
import 'package:spendwise/ui/common/base/section_state.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_model.dart';
import 'package:spendwise/ui/transactions/history_month_tiles_view_state.dart';

const _walletID = '11111111-1111-1111-1111-111111111111';
const _checkingID = '22222222-2222-2222-2222-222222222222';
const _savingsID = '33333333-3333-3333-3333-333333333333';
const _foodID = '44444444-4444-4444-4444-444444444444';
const _salaryID = '55555555-5555-5555-5555-555555555555';
const _mixedCaseEntryID = 'ABCDEF01-aaaa-4bbb-8ccc-0123456789ab';
const _otherEntryIDs = [
  'bbbbbbbb-0000-4000-8000-000000000001',
  'bbbbbbbb-0000-4000-8000-000000000002',
  'bbbbbbbb-0000-4000-8000-000000000003',
  'bbbbbbbb-0000-4000-8000-000000000004',
];

final _april = DateRange(DateTime.utc(2027, 4, 1), DateTime.utc(2027, 5, 1));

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
  String name = '',
  int day = 3,
}) {
  return Entry(
    id: id,
    amount: Decimal.parse(amount),
    name: name,
    sourceID: sourceID,
    categoryID: categoryID,
    date: DateTime.utc(2027, 4, day),
  );
}

Ledger _ledger(List<Entry> entries) {
  final ledger = Ledger();
  ledger.commands.addAccount(
    Account(id: _walletID, name: 'Wallet', type: AccountType.cash),
  );
  ledger.commands.addAccount(
    Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
  );
  ledger.commands.addAccount(
    Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
  );
  ledger.commands.addCategory(_category(_foodID, 'Food', CategoryKind.expense));
  ledger.commands.addCategory(
    _category(_salaryID, 'Salary', CategoryKind.income),
  );
  entries.forEach(ledger.commands.addEntry);
  return ledger;
}

List<BiggestEntryRow> _biggestRows(Ledger ledger) {
  final entries = biggestEntries(ledger: ledger.state, window: _april);
  return biggestEntryRows(entries, ledger.state);
}

List<AccountActivityRow> _accountRows(Ledger ledger) {
  return accountActivityRows(byAccount(ledger: ledger.state, window: _april));
}

List<Entry> _fourExpenses() {
  final amounts = ['-10.00', '-40.00', '-20.00', '-5.00'];
  return [
    for (var index = 0; index < amounts.length; index++)
      _entry(
        id: _otherEntryIDs[index],
        amount: amounts[index],
        sourceID: _checkingID,
        categoryID: _foodID,
        name: 'Item $index',
      ),
  ];
}

final _may = DateRange(DateTime.utc(2027, 5, 1), DateTime.utc(2027, 6, 1));
final _aprilKey = HistoryMonthTilesKey.forMonth(DateTime.utc(2027, 4, 15));
final _mayKey = HistoryMonthTilesKey.forMonth(DateTime.utc(2027, 5, 15));
const _settleDelay = Duration(milliseconds: 1);

typedef _Shown = HistoryMonthTilesShown;

AnalysisQueryResult<T> _result<T>(
  T? value, {
  AnalysisQueryState state = AnalysisQueryState.ready,
  required int? revision,
}) {
  return AnalysisQueryResult(
    value: value,
    state: state,
    sourceRevision: revision,
  );
}

class _InjectedQueries extends AnalysisQueries {
  _InjectedQueries({required super.ledger, this.biggest, this.accounts})
    : super(
        cache: AnalysisCache(runner: syncComputeRunner),
        today: DateTime.utc(2027, 6, 1),
      );

  final AnalysisQueryResult<List<BiggestEntry>>? biggest;
  final AnalysisQueryResult<ByAccount>? accounts;
  var retryCount = 0;

  @override
  AnalysisQueryResult<T> read<T>(AnalysisQuery<T> query) {
    final injected = switch (query) {
      BiggestEntriesQuery() => biggest,
      ByAccountQuery() => accounts,
      _ => null,
    };
    return injected as AnalysisQueryResult<T>? ?? super.read(query);
  }

  @override
  Future<void> retry() async => retryCount++;
}

ProviderContainer _container(Ledger ledger, {_InjectedQueries? queries}) {
  final overrides = [
    ledgerProvider.overrideWithValue(ledger),
    clockProvider.overrideWithValue(() => DateTime.utc(2027, 6, 1)),
    analysisComputeRunnerProvider.overrideWithValue(syncComputeRunner),
    if (queries != null) analysisQueriesProvider.overrideWith((ref) => queries),
  ];
  final container = ProviderContainer(overrides: overrides);
  addTearDown(container.dispose);
  return container;
}

HistoryMonthTilesViewState _stateOf(
  ProviderContainer container,
  HistoryMonthTilesKey key,
) {
  final provider = historyMonthTilesViewModelProvider(key);
  container.listen(provider, (_, _) {});
  return container.read(provider).requireValue;
}

_Shown _shownOf(ProviderContainer container, HistoryMonthTilesKey key) {
  return _stateOf(container, key).body as _Shown;
}

List<BiggestEntryRow> _readyBiggest(_Shown shown) {
  return (shown.biggest as SectionReady<List<BiggestEntryRow>>).value;
}

_InjectedQueries _injected(
  Ledger ledger, {
  AnalysisQueryResult<List<BiggestEntry>>? biggest,
  AnalysisQueryResult<ByAccount>? accounts,
}) {
  return _InjectedQueries(ledger: ledger, biggest: biggest, accounts: accounts);
}

ByAccount _accountsFor(Ledger ledger, DateRange window) {
  return byAccount(ledger: ledger.state, window: window);
}

ByAccount _accountsInWindow(ByAccount source, DateRange window) {
  return ByAccount(
    window: window,
    totalSpent: source.totalSpent,
    totalIncome: source.totalIncome,
    accounts: source.accounts,
  );
}

void main() {
  group('historyMonthTilesViewModelProvider', () {
    test('monthKeyReadsThatMonthsEntriesAndAnotherKeyReadsAnother', () {
      final ledger = _ledger([
        ..._fourExpenses(),
        Entry(
          id: 'bbbbbbbb-0000-4000-8000-000000000009',
          amount: Decimal.parse('-99.00'),
          name: 'May item',
          sourceID: _checkingID,
          categoryID: _foodID,
          date: DateTime.utc(2027, 5, 2),
        ),
      ]);
      final container = _container(ledger);

      final april = _readyBiggest(_shownOf(container, _aprilKey));
      final may = _readyBiggest(_shownOf(container, _mayKey));

      expect(april.map((row) => row.title), ['Item 1', 'Item 2', 'Item 0']);
      expect(may.map((row) => row.title), ['May item']);
    });

    test('byAccountTileCarriesTheMappedRows', () {
      final ledger = _ledger(_fourExpenses());
      final container = _container(ledger);

      final shown = _shownOf(container, _aprilKey);

      expect(
        shown.byAccount,
        SectionReady<List<AccountActivityRow>>(_accountRows(ledger)),
      );
    });

    test('addingALargerExpenseUpdatesTheRows', () async {
      final ledger = _ledger(_fourExpenses());
      final container = _container(ledger);
      expect(
        _readyBiggest(_shownOf(container, _aprilKey)).first.amount,
        Decimal.parse('40.00'),
      );

      ledger.commands.addEntry(
        _entry(
          id: _mixedCaseEntryID,
          amount: '-75.00',
          sourceID: _checkingID,
          categoryID: _foodID,
          name: 'Rent',
        ),
      );
      await Future<void>.delayed(_settleDelay);

      final rows = _readyBiggest(_shownOf(container, _aprilKey));
      expect(rows.first.title, 'Rent');
      expect(rows.first.amount, Decimal.parse('75.00'));
    });

    test('incomeOnlyMonthIsHidden', () {
      final ledger = _ledger([
        _entry(
          id: _otherEntryIDs[0],
          amount: '100.00',
          sourceID: _checkingID,
          categoryID: _salaryID,
        ),
      ]);
      final container = _container(ledger);

      expect(
        _stateOf(container, _aprilKey).body,
        isA<HistoryMonthTilesHidden>(),
      );
    });

    test('emptyMonthIsHidden', () {
      final container = _container(_ledger(const []));

      expect(
        _stateOf(container, _aprilKey).body,
        isA<HistoryMonthTilesHidden>(),
      );
    });

    test('failedByAccountBesideReadyBiggestIsFailedAndReady', () {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(
        ledger,
        accounts: _result<ByAccount>(
          null,
          state: AnalysisQueryState.failed,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.byAccount, isA<SectionFailed<List<AccountActivityRow>>>());
      expect(shown.biggest, isA<SectionReady<List<BiggestEntryRow>>>());
    });

    test('failedBiggestBesideNonzeroCurrentByAccountIsFailedAndReady', () {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(
        ledger,
        biggest: _result<List<BiggestEntry>>(
          null,
          state: AnalysisQueryState.failed,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.biggest, isA<SectionFailed<List<BiggestEntryRow>>>());
      expect(shown.byAccount, isA<SectionReady<List<AccountActivityRow>>>());
    });

    test('failedResultWithRetainedOldRevisionValueIsFailed', () {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(
        ledger,
        biggest: _result(
          biggestEntries(ledger: ledger.state, window: _april),
          state: AnalysisQueryState.failed,
          revision: -1,
        ),
      );
      final container = _container(ledger, queries: queries);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.biggest, isA<SectionFailed<List<BiggestEntryRow>>>());
    });

    test('staleRevisionIsPending', () {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(
        ledger,
        biggest: _result(
          biggestEntries(ledger: ledger.state, window: _april),
          revision: ledger.revision - 1,
        ),
        accounts: _result(
          _accountsFor(ledger, _april),
          state: AnalysisQueryState.loading,
          revision: ledger.revision,
        ),
      );
      final container = _container(ledger, queries: queries);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.biggest, isA<SectionLoading<List<BiggestEntryRow>>>());
      expect(shown.byAccount, isA<SectionLoading<List<AccountActivityRow>>>());
    });

    test('byAccountForAnotherWindowIsFailed', () {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(
        ledger,
        accounts: _result(
          _accountsInWindow(_accountsFor(ledger, _april), _may),
          revision: ledger.revision,
        ),
      );
      final container = _container(ledger, queries: queries);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.byAccount, isA<SectionFailed<List<AccountActivityRow>>>());
    });

    test('failedBiggestBesideZeroSpendingByAccountIsHidden', () {
      final ledger = _ledger(const []);
      final queries = _injected(
        ledger,
        biggest: _result<List<BiggestEntry>>(
          null,
          state: AnalysisQueryState.failed,
          revision: null,
        ),
      );
      final container = _container(ledger, queries: queries);

      expect(
        _stateOf(container, _aprilKey).body,
        isA<HistoryMonthTilesHidden>(),
      );
    });

    test('missingQueriesGivesBothTilesPending', () {
      final container = ProviderContainer(
        overrides: [ledgerProvider.overrideWithValue(null)],
      );
      addTearDown(container.dispose);

      final shown = _shownOf(container, _aprilKey);

      expect(shown.biggest, isA<SectionLoading<List<BiggestEntryRow>>>());
      expect(shown.byAccount, isA<SectionLoading<List<AccountActivityRow>>>());
    });

    test('retryDelegatesWhileMountedAndIsInertAfterDisposal', () async {
      final ledger = _ledger(_fourExpenses());
      final queries = _injected(ledger);
      final container = _container(ledger, queries: queries);
      final provider = historyMonthTilesViewModelProvider(_aprilKey);
      final subscription = container.listen(provider, (_, _) {});
      final viewModel = container.read(provider.notifier);

      viewModel.retry();
      expect(queries.retryCount, 1);
      subscription.close();
      await Future<void>.delayed(_settleDelay);
      viewModel.retry();

      expect(queries.retryCount, 1);
    });
  });

  group('biggestEntryRows', () {
    test('keepsLargestFirstAndCapsAtThree', () {
      final rows = _biggestRows(_ledger(_fourExpenses()));

      expect(rows.map((row) => row.amount), [
        Decimal.parse('40.00'),
        Decimal.parse('20.00'),
        Decimal.parse('10.00'),
      ]);
      expect(rows.map((row) => row.title), ['Item 1', 'Item 2', 'Item 0']);
    });

    test('captionJoinsCategoryAndAccount', () {
      final ledger = _ledger([
        _entry(
          id: _otherEntryIDs[0],
          amount: '-12.00',
          sourceID: _checkingID,
          categoryID: _foodID,
          name: 'Lunch',
        ),
      ]);

      final row = _biggestRows(ledger).single;

      expect(row.title, 'Lunch');
      expect(row.caption, 'Food / Checking');
    });

    test('emptyNameFallsBackToCategoryTitleAndAccountOnlyCaption', () {
      final ledger = _ledger([
        _entry(
          id: _otherEntryIDs[0],
          amount: '-12.00',
          sourceID: _checkingID,
          categoryID: _foodID,
        ),
      ]);

      final row = _biggestRows(ledger).single;

      expect(row.title, 'Food');
      expect(row.caption, 'Checking');
    });

    test('carriesNormalizedEntryIdAndDate', () {
      final ledger = _ledger([
        _entry(
          id: _mixedCaseEntryID,
          amount: '-12.00',
          sourceID: _checkingID,
          categoryID: _foodID,
          day: 9,
        ),
      ]);

      final row = _biggestRows(ledger).single;

      expect(row.entryId, _mixedCaseEntryID.toLowerCase());
      expect(row.date, DateTime.utc(2027, 4, 9));
    });

    test('returnsAnUnmodifiableList', () {
      final rows = _biggestRows(_ledger(_fourExpenses()));

      expect(rows.removeLast, throwsUnsupportedError);
    });
  });

  group('accountActivityRows', () {
    List<Entry> activity() => [
      _entry(
        id: _otherEntryIDs[0],
        amount: '-30.00',
        sourceID: _checkingID,
        categoryID: _foodID,
      ),
      _entry(
        id: _otherEntryIDs[1],
        amount: '-10.00',
        sourceID: _savingsID,
        categoryID: _foodID,
      ),
      _entry(
        id: _otherEntryIDs[2],
        amount: '100.00',
        sourceID: _checkingID,
        categoryID: _salaryID,
      ),
    ];

    test('keepsReadOrderWithSpentIncomeAndShares', () {
      final rows = _accountRows(_ledger(activity()));

      expect(rows.map((row) => row.name), ['Wallet', 'Checking', 'Savings']);
      expect(rows[1].spent, Decimal.parse('30.00'));
      expect(rows[1].income, Decimal.parse('100.00'));
      expect(rows[1].sharePercent, Decimal.parse('75'));
      expect(rows[2].spent, Decimal.parse('10.00'));
      expect(rows[2].income, Decimal.zero);
      expect(rows[2].sharePercent, Decimal.parse('25'));
    });

    test('keepsActiveAccountWithNoActivityAsZeros', () {
      final rows = _accountRows(_ledger(activity()));

      final wallet = rows.firstWhere((row) => row.accountID == _walletID);

      expect(wallet.spent, Decimal.zero);
      expect(wallet.income, Decimal.zero);
      expect(wallet.sharePercent, Decimal.zero);
    });

    test('nullShareBecomesZero', () {
      final rows = _accountRows(_ledger(const []));

      expect(rows, hasLength(3));
      expect(rows.every((row) => row.sharePercent == Decimal.zero), isTrue);
    });

    test('returnsAnUnmodifiableList', () {
      final rows = _accountRows(_ledger(activity()));

      expect(rows.removeLast, throwsUnsupportedError);
    });
  });
}
