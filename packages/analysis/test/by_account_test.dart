import 'package:analysis/analysis_failure.dart';
import 'package:analysis/read_models/classification.dart';
import 'package:analysis/summaries/by_account.dart';
import 'package:analysis/summaries/period_summary.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

const _cardID = '33333333-3333-3333-3333-333333333333';
const _cashID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _pocketID = '44444444-4444-4444-4444-444444444444';
const _hiddenCategoryID = '55555555-5555-5555-5555-555555555555';
const _orphanPocketID = '66666666-6666-6666-6666-666666666666';

final _inWindow = DateTime.utc(2026, 10, 10);
final _window = DateRange(DateTime.utc(2026, 10), DateTime.utc(2026, 11));

class _Book {
  _Book() {
    state
      ..addAccount(
        Account(id: checkingID, name: 'Checking', type: AccountType.checking),
      )
      ..addAccount(
        Account(
          id: savingsID,
          name: 'Savings',
          type: AccountType.savings,
          incomingTransfersAsExpenses: true,
        ),
      )
      ..addCategory(
        TransactionCategory(
          id: _hiddenCategoryID,
          name: 'Hidden',
          kind: CategoryKind.expense,
          colorHex: '#000000',
          includeInAnalysis: false,
          parentID: null,
          symbol: 'tag',
        ),
      );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  void addAccount(String id, String name, AccountType type) {
    state.addAccount(Account(id: id, name: name, type: type));
  }

  void addFlaggedPocket() {
    final pocket = SubPocket(
      id: _pocketID,
      name: 'Goal',
      incomingTransfersAsExpenses: true,
    );
    state.addPocket(pocket, savingsID);
  }

  String spend(
    String amount, {
    String from = checkingID,
    DateTime? date,
    String? categoryID,
    bool includeInAnalysis = true,
  }) {
    return _add(
      '-$amount',
      from,
      date ?? _inWindow,
      categoryID: categoryID,
      includeInAnalysis: includeInAnalysis,
    );
  }

  void earn(String amount, {String to = checkingID, DateTime? date}) {
    _add(amount, to, date ?? _inWindow);
  }

  void transfer(String amount, {required String from, required String to}) {
    _add(amount, from, _inWindow, destinationID: to);
  }

  String _add(
    String amount,
    String sourceID,
    DateTime date, {
    String? categoryID,
    String? destinationID,
    bool includeInAnalysis = true,
  }) {
    _count++;
    final id = entryIDFor(_count);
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
    return id;
  }

  ByAccount read({DateRange? window}) {
    return byAccount(ledger: state, window: window ?? _window);
  }
}

AccountActivity _row(ByAccount result, String accountID) {
  return result.accounts.singleWhere((row) => row.account.id == accountID);
}

List<String> _rowIDs(ByAccount result) {
  return [for (final row in result.accounts) row.account.id];
}

void _expectRow(
  AccountActivity row, {
  required String spent,
  required String income,
}) {
  expect(row.spent, dec(spent));
  expect(row.income, dec(income));
}

void main() {
  test('activeAccountWithNoActivityIsListedAtZero', () {
    final result = _Book().read();

    _expectRow(_row(result, checkingID), spent: '0', income: '0');
    _expectRow(_row(result, savingsID), spent: '0', income: '0');
    expect(result.totalSpent, Decimal.zero);
    expect(result.totalIncome, Decimal.zero);
  });

  test('accountsOfTheSameTypeAreOrderedByName', () {
    final book = _Book()
      ..addAccount(_cashID, 'Wallet', AccountType.cash)
      ..addAccount(_cardID, 'Jar', AccountType.cash);

    final ids = _rowIDs(book.read());

    expect(ids.indexOf(_cardID), lessThan(ids.indexOf(_cashID)));
  });

  test('windowIsNormalizedToStartOfDay', () {
    final result = _Book().read(
      window: DateRange(DateTime.utc(2026, 10, 1, 13), DateTime.utc(2026, 11)),
    );

    expect(result.window, _window);
  });

  test('archivedAccountWithActivityIsListedAndWithoutIsOmitted', () {
    final book = _Book()
      ..addAccount(_cashID, 'Cash', AccountType.cash)
      ..addAccount(_cardID, 'Card', AccountType.card)
      ..spend('12.00', from: _cashID);
    book.state.deleteAccount(_cashID);
    book.state.deleteAccount(_cardID);

    final result = book.read();

    expect(_rowIDs(result), contains(_cashID));
    expect(_rowIDs(result), isNot(contains(_cardID)));
    _expectRow(_row(result, _cashID), spent: '12.00', income: '0');
  });

  test('archivedAccountWithActivityOutsideTheWindowIsOmitted', () {
    final book = _Book()
      ..addAccount(_cashID, 'Cash', AccountType.cash)
      ..spend('12.00', from: _cashID, date: DateTime.utc(2026, 9, 10));
    book.state.deleteAccount(_cashID);

    expect(_rowIDs(book.read()), isNot(contains(_cashID)));
  });

  test('referenceOnlyAccountWithActivityIsListed', () {
    final book = _Book()
      ..addAccount(_cashID, 'Cash', AccountType.cash)
      ..spend('12.00', from: _cashID);
    book.state.deleteAccount(_cashID);
    book.state.purgeAccount(_cashID);
    final account = book.state.moneySources[_cashID]?.asAccount;

    final result = book.read();

    expect(account?.lifecycle, LifecycleState.referenceOnly);
    _expectRow(_row(result, _cashID), spent: '12.00', income: '0');
  });

  test('pocketActivityRollsIntoItsOwningAccount', () {
    final book = _Book()
      ..addFlaggedPocket()
      ..spend('7.00', from: _pocketID)
      ..earn('20.00', to: _pocketID);

    final result = book.read();

    _expectRow(_row(result, savingsID), spent: '7.00', income: '20.00');
    expect(_rowIDs(result), isNot(contains(_pocketID)));
  });

  test('plainTransferIsInNeitherColumn', () {
    final book = _Book()
      ..addAccount(_cashID, 'Cash', AccountType.cash)
      ..transfer('50.00', from: checkingID, to: _cashID);

    final result = book.read();

    _expectRow(_row(result, checkingID), spent: '0', income: '0');
    _expectRow(_row(result, _cashID), spent: '0', income: '0');
  });

  test('transferIntoFlaggedHolderIsSpendingOnTheSourceAccount', () {
    final book = _Book()..transfer('50.00', from: checkingID, to: savingsID);

    final result = book.read();

    _expectRow(_row(result, checkingID), spent: '50.00', income: '0');
    _expectRow(_row(result, savingsID), spent: '0', income: '0');
  });

  test('transferOutOfFlaggedHolderIsIncomeOnTheDestinationAccount', () {
    final book = _Book()..transfer('80.00', from: savingsID, to: checkingID);

    final result = book.read();

    _expectRow(_row(result, checkingID), spent: '0', income: '80.00');
    _expectRow(_row(result, savingsID), spent: '0', income: '0');
  });

  test('flaggedPocketTransfersChargeTheSourceAndCreditTheDestination', () {
    final book = _Book()
      ..addFlaggedPocket()
      ..transfer('30.00', from: checkingID, to: _pocketID)
      ..transfer('10.00', from: _pocketID, to: checkingID);

    final result = book.read();

    _expectRow(_row(result, checkingID), spent: '30.00', income: '10.00');
    _expectRow(_row(result, savingsID), spent: '0', income: '0');
  });

  test('excludedAndNonAnalysisEntriesAreAbsent', () {
    final book = _Book()
      ..spend('5.00', categoryID: _hiddenCategoryID)
      ..spend('6.00', includeInAnalysis: false);

    final result = book.read();

    expect(result.totalSpent, Decimal.zero);
  });

  test('binnedAndOutOfWindowEntriesAreAbsent', () {
    final book = _Book();
    final binned = book.spend('5.00');
    book.state.deleteEntry(binned);
    book
      ..spend('6.00', date: DateTime.utc(2026, 9, 30))
      ..spend('7.00', date: DateTime.utc(2026, 11));

    expect(book.read().totalSpent, Decimal.zero);
  });

  test('entryOnTheWindowStartDayCounts', () {
    final book = _Book()..spend('5.00', date: _window.start);

    expect(book.read().totalSpent, dec('5.00'));
  });

  test('futureDatedEntryInsideTheWindowCounts', () {
    final book = _Book()..spend('6.00', date: DateTime.utc(2999, 3, 31));
    final far = DateRange(DateTime.utc(2999, 3), DateTime.utc(2999, 4));

    expect(book.read(window: far).totalSpent, dec('6.00'));
  });

  test('totalsMatchThePeriodSummary', () {
    final book = _Book()
      ..addFlaggedPocket()
      ..spend('12.34')
      ..spend('7.00', from: _pocketID)
      ..earn('100.00')
      ..transfer('30.00', from: checkingID, to: _pocketID)
      ..transfer('10.00', from: savingsID, to: checkingID)
      ..transfer('9.00', from: checkingID, to: checkingID);

    final result = book.read();
    final summary = periodSummary(
      ledger: book.state,
      items: analysisItems(book.state),
      window: _window,
    );

    expect(result.totalSpent, summary.spent);
    expect(result.totalIncome, summary.income);
    expect(
      result.accounts.fold(Decimal.zero, (sum, row) => sum + row.spent),
      summary.spent,
    );
    expect(
      result.accounts.fold(Decimal.zero, (sum, row) => sum + row.income),
      summary.income,
    );
  });

  test('sharesSumToOneHundredAndFollowSpending', () {
    final book = _Book()
      ..spend('25.00')
      ..spend('75.00', from: savingsID);

    final result = book.read();

    expect(_row(result, checkingID).spendingSharePercent, dec('25.0'));
    expect(_row(result, savingsID).spendingSharePercent, dec('75.0'));
  });

  test('remainderTieGoesToTheLowerAccountID', () {
    final book = _Book()
      ..addAccount(_cashID, 'Cash', AccountType.cash)
      ..spend('1.00')
      ..spend('1.00', from: savingsID)
      ..spend('1.00', from: _cashID);

    final result = book.read();
    final shares = [
      for (final row in result.accounts) row.spendingSharePercent,
    ];

    expect(
      shares.fold(Decimal.zero, (sum, share) => sum + (share ?? Decimal.zero)),
      dec('100.0'),
    );
    expect(_row(result, checkingID).spendingSharePercent, dec('33.4'));
    expect(_row(result, savingsID).spendingSharePercent, dec('33.3'));
    expect(_row(result, _cashID).spendingSharePercent, dec('33.3'));
  });

  test('zeroSpendingGivesNullShares', () {
    final book = _Book()..earn('10.00');

    final result = book.read();

    expect(result.accounts.map((row) => row.spendingSharePercent), [
      null,
      null,
    ]);
  });

  test('zeroSpendRowsGetAZeroShareWhenOthersSpend', () {
    final book = _Book()..spend('10.00');

    final result = book.read();

    expect(_row(result, savingsID).spendingSharePercent, dec('0.0'));
    expect(_row(result, checkingID).spendingSharePercent, dec('100.0'));
  });

  test('rowsAreOrderedByTypeCodeThenNameThenID', () {
    final book = _Book();
    const sameNameLowID = '00000000-0000-0000-0000-000000000001';
    book
      ..addAccount(_cashID, 'Zeta', AccountType.cash)
      ..addAccount(sameNameLowID, 'Checking', AccountType.checking)
      ..addAccount(_cardID, 'Card', AccountType.card);

    expect(_rowIDs(book.read()), [
      _cashID,
      sameNameLowID,
      checkingID,
      savingsID,
      _cardID,
    ]);
  });

  test('reversedWindowThrows', () {
    final reversed = DateRange(DateTime.utc(2026, 11), DateTime.utc(2026, 10));

    expect(
      () => _Book().read(window: reversed),
      throwsA(isA<InvalidAnalysisInput>()),
    );
  });

  test('holderWithoutAnOwningAccountThrows', () {
    final orphan = SubPocket(id: _orphanPocketID, name: 'Orphan');
    final entry = Entry(
      amount: dec('-5.00'),
      name: 'entry',
      sourceID: _orphanPocketID,
      date: _inWindow,
    );
    final state = LedgerState(
      moneySources: {_orphanPocketID: PocketSource(orphan)},
      entries: {entry.id: entry},
    );

    expect(
      () => byAccount(ledger: state, window: _window),
      throwsA(isA<InconsistentLedger>()),
    );
  });

  test('resultsCompareByValueAndAreUnmodifiable', () {
    final book = _Book()..spend('10.00');

    final first = book.read();
    final second = book.read();

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.accounts.first, second.accounts.first);
    expect(first.accounts.first.hashCode, second.accounts.first.hashCode);
    expect(first.accounts.clear, throwsUnsupportedError);
    expect(first, isNot(_Book().read()));
    expect(first.accounts.first, isNot(_Book().read().accounts.first));
  });
}
