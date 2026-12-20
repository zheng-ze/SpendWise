import 'package:analysis/analysis_failure.dart';
import 'package:analysis/summaries/biggest_entries.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';
import 'package:test_support/test_support.dart';

const _flaggedID = '55555555-5555-5555-5555-555555555555';
const _diningID = '77777777-7777-7777-7777-777777777777';

final _window = DateRange(DateTime.utc(2027, 3), DateTime.utc(2027, 4));
final _day = DateTime.utc(2027, 3, 10);

class _Book {
  _Book() {
    state.addAccount(
      Account(id: checkingID, name: 'Checking', type: AccountType.checking),
    );
    state.addAccount(
      Account(id: savingsID, name: 'Savings', type: AccountType.savings),
    );
    state.addAccount(
      Account(
        id: _flaggedID,
        name: 'Flagged',
        type: AccountType.savings,
        incomingTransfersAsExpenses: true,
      ),
    );
    state.addCategory(testCategory(id: foodID, name: 'Food'));
    state.addCategory(
      testCategory(id: _diningID, name: 'Dining', parentID: foodID),
    );
    state.addCategory(
      testCategory(id: payID, name: 'Pay', kind: CategoryKind.income),
    );
    state.addCategory(
      testCategory(id: hiddenID, name: 'Hidden', includeInAnalysis: false),
    );
  }

  final LedgerState state = LedgerState();

  int _count = 0;

  Entry spend(
    String amount,
    DateTime date, {
    String? categoryID = foodID,
    String sourceID = checkingID,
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
    return _add(amount, date, categoryID: payID);
  }

  Entry transfer(String amount, DateTime date, String destinationID) {
    return _add(amount, date, destinationID: destinationID);
  }

  Entry _add(
    String amount,
    DateTime date, {
    String? categoryID,
    String? destinationID,
    String sourceID = checkingID,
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

List<Decimal> _amounts(List<BiggestEntry> result) => [
  for (final item in result) item.amount,
];

List<Decimal> _decimals(List<String> values) => [
  for (final value in values) Decimal.parse(value),
];

List<String> _ids(List<BiggestEntry> result) => [
  for (final item in result) item.record.entry.id,
];

DateTime _fiveAm(DateTime day) => DateTime.utc(day.year, day.month, day.day, 5);

void main() {
  test('returnsTheThreeLargestExpensesLargestFirst', () {
    final book = _Book();
    book.spend('10', _day);
    book.spend('40', _day);
    book.spend('25', _day);
    book.spend('30', _day);

    expect(_amounts(book.read()), _decimals(['40', '30', '25']));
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

    expect(_amounts(book.read()), _decimals(['9', '7']));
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
    book.transfer('800', _day, savingsID);
    book.spend('5', _day);

    expect(_amounts(book.read()), _decimals(['5']));
  });

  test('excludedCategoryAndOutOfAnalysisEntriesAreAbsent', () {
    final book = _Book();
    book.spend('900', _day, categoryID: hiddenID);
    book.spend('800', _day, includeInAnalysis: false);
    book.spend('5', _day);

    expect(_amounts(book.read()), _decimals(['5']));
  });

  test('binnedEntriesAreAbsent', () {
    final book = _Book();
    final binned = book.spend('900', _day);
    book.spend('5', _day);
    book.state.archiveEntry(binned.id);

    expect(_amounts(book.read()), _decimals(['5']));
  });

  test('uncategorizedExpenseCounts', () {
    final book = _Book();
    book.spend('15', _day, categoryID: null);

    final result = book.read();

    expect(_amounts(result), _decimals(['15']));
    expect(result.single.record.category, isNull);
  });

  test('transferIntoAnExpenseFlaggedHolderCountsAtItsAmount', () {
    final book = _Book();
    book.transfer('300', _day, _flaggedID);
    book.spend('5', _day);

    expect(_amounts(book.read()), _decimals(['300', '5']));
  });

  test('windowStartIsInAndEndIsOut', () {
    final book = _Book();
    book.spend('11', _window.start);
    book.spend('22', _window.end);
    book.spend('33', subtractDays(_window.start, 1));

    expect(_amounts(book.read()), _decimals(['11']));
  });

  test('futureDatedEntryInsideTheWindowCounts', () {
    final book = _Book();
    book.spend('50', DateTime.utc(2999, 3, 31));

    final far = DateRange(DateTime.utc(2999, 3), DateTime.utc(2999, 4));

    expect(_amounts(book.read(far)), _decimals(['50']));
  });

  test('windowIsNormalizedToStartOfDay', () {
    final book = _Book();
    book.spend('11', _window.start);
    final shifted = DateRange(_fiveAm(_window.start), _fiveAm(_window.end));

    expect(_amounts(book.read(shifted)), _decimals(['11']));
  });

  test('recordCarriesLeafParentAndSourceName', () {
    final book = _Book();
    book.spend('12', _day, categoryID: _diningID);

    final record = book.read().single.record;

    expect(record.category?.id, _diningID);
    expect(record.parentCategory?.id, foodID);
    expect(record.sourceName, 'Checking');
  });

  test('reversedWindowThrows', () {
    final reversed = DateRange(_window.end, _window.start);

    expect(() => _Book().read(reversed), throwsA(isA<InvalidAnalysisInput>()));
  });

  test('equalBiggestEntriesCompareEqual', () {
    final book = _Book();
    book.spend('12', _day);

    expect(book.read().single, book.read().single);
    expect(book.read().single.hashCode, book.read().single.hashCode);
    expect(book.read().single, isNot(equals(_otherEntry())));
  });
}

const _lowID = 'a0000000-0000-0000-0000-000000000001';
const _highID = 'b0000000-0000-0000-0000-000000000001';

BiggestEntry _otherEntry() {
  final book = _Book();
  book.spend('13', _day);
  return book.read().single;
}
