import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis/summaries/by_account.dart';
import 'package:spendwise/ledger/analysis/summaries/period_summary.dart';

import '../support/entry_ids.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _cardID = '33333333-3333-3333-3333-333333333333';
const _cashID = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _pocketID = '44444444-4444-4444-4444-444444444444';
const _hiddenCategoryID = '55555555-5555-5555-5555-555555555555';
const _orphanPocketID = '66666666-6666-6666-6666-666666666666';
const _seedChecking = 'DBS Checking';
const _seedSavings = 'OCBC Savings';
const _seedCard = 'Amex Card';

final _today = DateTime.utc(2026, 10, 3);
final _inWindow = DateTime.utc(2026, 10, 10);
final _window = DateRange(DateTime.utc(2026, 10, 1), DateTime.utc(2026, 11, 1));

Decimal _d(String value) => Decimal.parse(value);

class _Book {
  _Book() {
    state.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(
        id: _savingsID,
        name: 'Savings',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    state.addCategory(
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
    state.addPocket(pocket, _savingsID);
  }

  String spend(
    String amount, {
    String from = _checkingID,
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

  void earn(String amount, {String to = _checkingID, DateTime? date}) {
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
  expect(row.spent, _d(spent));
  expect(row.income, _d(income));
}

String _idNamed(LedgerState state, String name) =>
    state.moneySources.values.firstWhere((s) => s.name == name).id;

void main() {
  test('activeAccountWithNoActivityIsListedAtZero', () {
    final result = _Book().read();

    _expectRow(_row(result, _checkingID), spent: '0', income: '0');
    _expectRow(_row(result, _savingsID), spent: '0', income: '0');
    expect(result.totalSpent, Decimal.zero);
    expect(result.totalIncome, Decimal.zero);
  });

  test('windowIsNormalizedToStartOfDay', () {
    final result = _Book().read(
      window: DateRange(DateTime.utc(2026, 10, 1, 13), DateTime.utc(2026, 11)),
    );

    expect(result.window, _window);
  });

  test('archivedAccountWithActivityIsListedAndWithoutIsOmitted', () {
    final book = _Book();
    book.addAccount(_cashID, 'Cash', AccountType.cash);
    book.addAccount(_cardID, 'Card', AccountType.card);
    book.spend('12.00', from: _cashID);
    book.state.deleteAccount(_cashID);
    book.state.deleteAccount(_cardID);

    final result = book.read();

    expect(_rowIDs(result), contains(_cashID));
    expect(_rowIDs(result), isNot(contains(_cardID)));
    _expectRow(_row(result, _cashID), spent: '12.00', income: '0');
  });

  test('archivedAccountWithActivityOutsideTheWindowIsOmitted', () {
    final book = _Book();
    book.addAccount(_cashID, 'Cash', AccountType.cash);
    book.spend('12.00', from: _cashID, date: DateTime.utc(2026, 9, 10));
    book.state.deleteAccount(_cashID);

    expect(_rowIDs(book.read()), isNot(contains(_cashID)));
  });

  test('referenceOnlyAccountWithActivityIsListed', () {
    final book = _Book();
    book.addAccount(_cashID, 'Cash', AccountType.cash);
    book.spend('12.00', from: _cashID);
    book.state.deleteAccount(_cashID);
    book.state.purgeAccount(_cashID);
    final account = book.state.moneySources[_cashID]?.asAccount;

    final result = book.read();

    expect(account?.lifecycle, LifecycleState.referenceOnly);
    _expectRow(_row(result, _cashID), spent: '12.00', income: '0');
  });

  test('pocketActivityRollsIntoItsOwningAccount', () {
    final book = _Book();
    book.addFlaggedPocket();
    book.spend('7.00', from: _pocketID);
    book.earn('20.00', to: _pocketID);

    final result = book.read();

    _expectRow(_row(result, _savingsID), spent: '7.00', income: '20.00');
    expect(_rowIDs(result), isNot(contains(_pocketID)));
  });

  test('plainTransferIsInNeitherColumn', () {
    final book = _Book();
    book.addAccount(_cashID, 'Cash', AccountType.cash);
    book.transfer('50.00', from: _checkingID, to: _cashID);

    final result = book.read();

    _expectRow(_row(result, _checkingID), spent: '0', income: '0');
    _expectRow(_row(result, _cashID), spent: '0', income: '0');
  });

  test('transferIntoFlaggedHolderIsSpendingOnTheSourceAccount', () {
    final book = _Book();
    book.transfer('50.00', from: _checkingID, to: _savingsID);

    final result = book.read();

    _expectRow(_row(result, _checkingID), spent: '50.00', income: '0');
    _expectRow(_row(result, _savingsID), spent: '0', income: '0');
  });

  test('transferOutOfFlaggedHolderIsIncomeOnTheDestinationAccount', () {
    final book = _Book();
    book.transfer('80.00', from: _savingsID, to: _checkingID);

    final result = book.read();

    _expectRow(_row(result, _checkingID), spent: '0', income: '80.00');
    _expectRow(_row(result, _savingsID), spent: '0', income: '0');
  });

  test('flaggedPocketTransfersChargeTheSourceAndCreditTheDestination', () {
    final book = _Book();
    book.addFlaggedPocket();
    book.transfer('30.00', from: _checkingID, to: _pocketID);
    book.transfer('10.00', from: _pocketID, to: _checkingID);

    final result = book.read();

    _expectRow(_row(result, _checkingID), spent: '30.00', income: '10.00');
    _expectRow(_row(result, _savingsID), spent: '0', income: '0');
  });

  test('excludedAndNonAnalysisEntriesAreAbsent', () {
    final book = _Book();
    book.spend('5.00', categoryID: _hiddenCategoryID);
    book.spend('6.00', includeInAnalysis: false);

    final result = book.read();

    expect(result.totalSpent, Decimal.zero);
  });

  test('binnedAndOutOfWindowEntriesAreAbsent', () {
    final book = _Book();
    final binned = book.spend('5.00');
    book.state.deleteEntry(binned);
    book.spend('6.00', date: DateTime.utc(2026, 9, 30));
    book.spend('7.00', date: DateTime.utc(2026, 11, 1));

    expect(book.read().totalSpent, Decimal.zero);
  });

  test('entryOnTheWindowStartDayCounts', () {
    final book = _Book();
    book.spend('5.00', date: _window.start);

    expect(book.read().totalSpent, _d('5.00'));
  });

  test('futureDatedEntryInsideTheWindowCounts', () {
    final book = _Book();
    book.spend('6.00', date: DateTime.utc(2999, 3, 31));
    final far = DateRange(DateTime.utc(2999, 3), DateTime.utc(2999, 4));

    expect(book.read(window: far).totalSpent, _d('6.00'));
  });

  test('totalsMatchThePeriodSummary', () {
    final book = _Book();
    book.addFlaggedPocket();
    book.spend('12.34');
    book.spend('7.00', from: _pocketID);
    book.earn('100.00');
    book.transfer('30.00', from: _checkingID, to: _pocketID);
    book.transfer('10.00', from: _savingsID, to: _checkingID);
    book.transfer('9.00', from: _checkingID, to: _checkingID);

    final result = book.read();
    final summary = periodSummary(
      ledger: book.state,
      items: Accounting.analysisItems(book.state),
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
    final book = _Book();
    book.spend('25.00');
    book.spend('75.00', from: _savingsID);

    final result = book.read();

    expect(_row(result, _checkingID).spendingSharePercent, _d('25.0'));
    expect(_row(result, _savingsID).spendingSharePercent, _d('75.0'));
  });

  test('remainderTieGoesToTheLowerAccountID', () {
    final book = _Book();
    book.addAccount(_cashID, 'Cash', AccountType.cash);
    book.spend('1.00');
    book.spend('1.00', from: _savingsID);
    book.spend('1.00', from: _cashID);

    final result = book.read();
    final shares = [
      for (final row in result.accounts) row.spendingSharePercent,
    ];

    expect(
      shares.fold(Decimal.zero, (sum, share) => sum + (share ?? Decimal.zero)),
      _d('100.0'),
    );
    expect(_row(result, _checkingID).spendingSharePercent, _d('33.4'));
    expect(_row(result, _savingsID).spendingSharePercent, _d('33.3'));
    expect(_row(result, _cashID).spendingSharePercent, _d('33.3'));
  });

  test('zeroSpendingGivesNullShares', () {
    final book = _Book();
    book.earn('10.00');

    final result = book.read();

    expect(result.accounts.map((row) => row.spendingSharePercent), [
      null,
      null,
    ]);
  });

  test('zeroSpendRowsGetAZeroShareWhenOthersSpend', () {
    final book = _Book();
    book.spend('10.00');

    final result = book.read();

    expect(_row(result, _savingsID).spendingSharePercent, _d('0.0'));
    expect(_row(result, _checkingID).spendingSharePercent, _d('100.0'));
  });

  test('rowsAreOrderedByTypeCodeThenNameThenID', () {
    final book = _Book();
    const sameNameLowID = '00000000-0000-0000-0000-000000000001';
    book.addAccount(_cashID, 'Zeta', AccountType.cash);
    book.addAccount(sameNameLowID, 'Checking', AccountType.checking);
    book.addAccount(_cardID, 'Card', AccountType.card);

    expect(_rowIDs(book.read()), [
      _cashID,
      sameNameLowID,
      _checkingID,
      _savingsID,
      _cardID,
    ]);
  });

  test('reversedWindowThrows', () {
    final reversed = DateRange(DateTime.utc(2026, 11), DateTime.utc(2026, 10));

    expect(() => _Book().read(window: reversed), throwsA(isA<ArgumentError>()));
  });

  test('holderWithoutAnOwningAccountThrows', () {
    final orphan = SubPocket(id: _orphanPocketID, name: 'Orphan');
    final entry = Entry(
      amount: _d('-5.00'),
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
      throwsA(isA<StateError>()),
    );
  });

  test('resultsCompareByValueAndAreUnmodifiable', () {
    final book = _Book();
    book.spend('10.00');

    final first = book.read();
    final second = book.read();

    expect(first, second);
    expect(first.hashCode, second.hashCode);
    expect(first.accounts.first, second.accounts.first);
    expect(first.accounts.first.hashCode, second.accounts.first.hashCode);
    expect(() => first.accounts.clear(), throwsUnsupportedError);
    expect(first, isNot(_Book().read()));
    expect(first.accounts.first, isNot(_Book().read().accounts.first));
  });

  test('octoberSeedMatchesTheTicketFigures', () {
    final state = LedgerState();
    buildSeed(state, today: _today);

    final result = byAccount(ledger: state, window: _window);

    final checking = _row(result, _idNamed(state, _seedChecking));
    final savings = _row(result, _idNamed(state, _seedSavings));
    final card = _row(result, _idNamed(state, _seedCard));
    _expectRow(checking, spent: '31.00', income: '3200.00');
    expect(checking.spendingSharePercent, _d('18.5'));
    _expectRow(savings, spent: '0.00', income: '0.00');
    expect(savings.spendingSharePercent, _d('0.0'));
    _expectRow(card, spent: '136.40', income: '0.00');
    expect(card.spendingSharePercent, _d('81.5'));
    expect(result.totalSpent, _d('167.40'));
  });
}
