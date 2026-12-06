import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/boot/seed_data.dart';
import 'package:spendwise/ledger/analysis/summaries/biggest_entries.dart';

import '../support/entry_ids.dart';
import '../support/ledger_fixtures.dart';

const _checkingID = '11111111-1111-1111-1111-111111111111';
const _savingsID = '22222222-2222-2222-2222-222222222222';
const _flaggedID = '55555555-5555-5555-5555-555555555555';
const _foodID = '33333333-3333-3333-3333-333333333333';
const _diningID = '77777777-7777-7777-7777-777777777777';
const _payID = '44444444-4444-4444-4444-444444444444';
const _hiddenID = '66666666-6666-6666-6666-666666666666';

final _window = DateRange(DateTime.utc(2027, 3), DateTime.utc(2027, 4));
final _day = DateTime.utc(2027, 3, 10);
final _seedToday = DateTime.utc(2026, 10, 3);
final _octoberWindow = DateRange(
  DateTime.utc(2026, 10),
  DateTime.utc(2026, 11),
);

class _Book {
  _Book() {
    state.addAccount(
      Account(id: _checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(id: _savingsID, name: 'Savings', type: AccountType.savings),
    );
    state.addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    state.addCategory(testCategory(id: _foodID, name: 'Food'));
    state.addCategory(
      testCategory(id: _diningID, name: 'Dining', parentID: _foodID),
    );
    state.addCategory(
      testCategory(id: _payID, name: 'Pay', kind: CategoryKind.income),
    );
    state.addCategory(
      testCategory(id: _hiddenID, name: 'Hidden', includeInAnalysis: false),
    );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  Entry spend(
    String amount,
    DateTime date, {
    String? categoryID = _foodID,
    String sourceID = _checkingID,
    bool includeInAnalysis = true,
    String? id,
  }) {
    return _add(
      '-$amount',
      date,
      categoryID: categoryID,
      sourceID: sourceID,
      includeInAnalysis: includeInAnalysis,
      id: id,
    );
  }

  Entry income(String amount, DateTime date) {
    return _add(amount, date, categoryID: _payID);
  }

  Entry transfer(String amount, DateTime date, String destinationID) {
    return _add(amount, date, destinationID: destinationID);
  }

  Entry _add(
    String amount,
    DateTime date, {
    String? categoryID,
    String? destinationID,
    String sourceID = _checkingID,
    bool includeInAnalysis = true,
    String? id,
  }) {
    _count++;
    final entry = Entry(
      id: id ?? entryIDFor(_count),
      amount: Decimal.parse(amount),
      name: 'entry $_count',
      sourceID: sourceID,
      destinationID: destinationID,
      categoryID: categoryID,
      date: date,
      includeInAnalysis: includeInAnalysis,
    );
    state.addEntry(entry);
    return entry;
  }

  List<BiggestEntry> read([DateRange? window]) {
    return biggestEntries(ledger: state, window: window ?? _window);
  }
}

List<String> _amounts(List<BiggestEntry> result) => [
  for (final item in result) item.amount.toString(),
];

List<String> _ids(List<BiggestEntry> result) => [
  for (final item in result) item.record.entry.id,
];

void main() {
  test('returnsTheThreeLargestExpensesLargestFirst', () {
    final book = _Book();
    book.spend('10', _day);
    book.spend('40', _day);
    book.spend('25', _day);
    book.spend('30', _day);

    expect(_amounts(book.read()), ['40', '30', '25']);
  });

  test('equalAmountsOrderNewestDateFirstThenIDDescending', () {
    final book = _Book();
    final older = book.spend('20', DateTime.utc(2027, 3, 5));
    final newerLow = book.spend('20', DateTime.utc(2027, 3, 9), id: _lowID);
    final newerHigh = book.spend('20', DateTime.utc(2027, 3, 9), id: _highID);
    book.spend('5', _day);

    expect(_ids(book.read()), [newerHigh.id, newerLow.id, older.id]);
  });

  test('fewerThanThreeExpensesReturnsJustThose', () {
    final book = _Book();
    book.spend('7', _day);
    book.spend('9', _day);

    expect(_amounts(book.read()), ['9', '7']);
  });

  test('noExpensesReturnsAnEmptyList', () {
    expect(_Book().read(), isEmpty);
  });

  test('resultListIsUnmodifiable', () {
    final book = _Book();
    book.spend('7', _day);

    expect(() => book.read().clear(), throwsUnsupportedError);
  });

  test('incomeAndPlainTransfersAreAbsent', () {
    final book = _Book();
    book.income('900', _day);
    book.transfer('800', _day, _savingsID);
    book.spend('5', _day);

    expect(_amounts(book.read()), ['5']);
  });

  test('excludedCategoryAndOutOfAnalysisEntriesAreAbsent', () {
    final book = _Book();
    book.spend('900', _day, categoryID: _hiddenID);
    book.spend('800', _day, includeInAnalysis: false);
    book.spend('5', _day);

    expect(_amounts(book.read()), ['5']);
  });

  test('binnedEntriesAreAbsent', () {
    final book = _Book();
    final binned = book.spend('900', _day);
    book.spend('5', _day);
    book.state.archiveEntry(binned.id);

    expect(_amounts(book.read()), ['5']);
  });

  test('uncategorizedExpenseCounts', () {
    final book = _Book();
    book.spend('15', _day, categoryID: null);

    final result = book.read();

    expect(_amounts(result), ['15']);
    expect(result.single.record.category, isNull);
  });

  test('transferIntoAnExpenseFlaggedHolderCountsAtItsAmount', () {
    final book = _Book();
    book.transfer('300', _day, _flaggedID);
    book.spend('5', _day);

    expect(_amounts(book.read()), ['300', '5']);
  });

  test('windowStartIsInAndEndIsOut', () {
    final book = _Book();
    book.spend('11', _window.start);
    book.spend('22', _window.end);
    book.spend('33', _window.start.subtract(const Duration(days: 1)));

    expect(_amounts(book.read()), ['11']);
  });

  test('futureDatedEntryInsideTheWindowCounts', () {
    final book = _Book();
    book.spend('50', DateTime.utc(2999, 3, 31));

    final far = DateRange(DateTime.utc(2999, 3), DateTime.utc(2999, 4));

    expect(_amounts(book.read(far)), ['50']);
  });

  test('windowIsNormalizedToStartOfDay', () {
    final book = _Book();
    book.spend('11', _window.start);
    final shifted = DateRange(
      _window.start.add(const Duration(hours: 5)),
      _window.end.add(const Duration(hours: 5)),
    );

    expect(_amounts(book.read(shifted)), ['11']);
  });

  test('recordCarriesLeafParentAndSourceName', () {
    final book = _Book();
    book.spend('12', _day, categoryID: _diningID);

    final record = book.read().single.record;

    expect(record.category?.id, _diningID);
    expect(record.parentCategory?.id, _foodID);
    expect(record.sourceName, 'Checking');
  });

  test('reversedWindowThrows', () {
    final reversed = DateRange(_window.end, _window.start);

    expect(() => _Book().read(reversed), throwsArgumentError);
  });

  test('equalBiggestEntriesCompareEqual', () {
    final book = _Book();
    book.spend('12', _day);

    expect(book.read().single, book.read().single);
    expect(book.read().single.hashCode, book.read().single.hashCode);
    expect(book.read().single, isNot(equals(_otherEntry())));
  });

  test('seedOctoberBiggestEntriesMatchTheTicketFrame', () {
    final state = LedgerState();
    buildSeed(state, today: _seedToday);

    final result = biggestEntries(ledger: state, window: _octoberWindow);

    expect(
      [for (final item in result) item.record.entry.name],
      ['Lunch at Maxwell', 'FairPrice groceries', 'Dinner with friends'],
    );
    expect(_amounts(result), ['55', '42.5', '28.9']);
    expect(
      [for (final item in result) item.record.entry.date],
      [
        DateTime.utc(2026, 10, 1),
        DateTime.utc(2026, 10, 3),
        DateTime.utc(2026, 10, 2),
      ],
    );
    expect(
      [for (final item in result) item.record.category?.name],
      ['Dining', 'Supermarket', 'Dining'],
    );
    expect(
      [for (final item in result) item.record.sourceName],
      ['Amex Card', 'Amex Card', 'Amex Card'],
    );
  });
}

const _lowID = 'a0000000-0000-0000-0000-000000000001';
const _highID = 'b0000000-0000-0000-0000-000000000001';

BiggestEntry _otherEntry() {
  final book = _Book();
  book.spend('13', _day);
  return book.read().single;
}
